# Query Optimization Report — Before vs After

## Overview

This report documents five real optimization scenarios applied to the Olist data warehouse.
Each case shows the original (slow) query, the optimized version, what changed, and why it
performs better — explained at the execution-plan level.

---

## Case 1: Revenue by Category

### Problem
The original query joins five tables (including reviews and sellers) just to compute
category revenue. It also selects unused columns and filters `order_status` late in the
pipeline, forcing the engine to join millions of rows before discarding non-delivered orders.

### Before (Slow)
```sql
SELECT
    dp.category_name_english,
    dp.product_weight_g,
    ds.seller_city,
    fo.order_status,
    fr.review_score,
    SUM(oi.price + oi.freight_value) AS revenue
FROM fct_order_items oi
JOIN fct_orders fo      ON oi.order_sk = fo.order_sk
JOIN dim_products dp    ON oi.product_sk = dp.product_sk
JOIN dim_sellers ds     ON oi.seller_sk = ds.seller_sk
LEFT JOIN fct_reviews fr ON fo.order_sk = fr.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dp.category_name_english, dp.product_weight_g,
         ds.seller_city, fo.order_status, fr.review_score
ORDER BY revenue DESC;
```

**Execution plan issues:**
- Hash Join × 4 (one per table)
- GROUP BY on 5 columns → large hash table with thousands of groups
- LEFT JOIN on reviews scanned ~100k rows for no reason
- Seq Scan on fct_orders (no index on status at the time)

### After (Optimized)
```sql
WITH delivered_orders AS (
    SELECT order_sk
    FROM fct_orders
    WHERE order_status = 'delivered'
)
SELECT
    dp.category_name_english   AS category,
    SUM(oi.price + oi.freight_value) AS revenue,
    COUNT(*)                   AS items_sold
FROM fct_order_items oi
INNER JOIN delivered_orders d  ON oi.order_sk = d.order_sk
INNER JOIN dim_products dp     ON oi.product_sk = dp.product_sk
GROUP BY dp.category_name_english
ORDER BY revenue DESC;
```

### What Changed
| Aspect               | Before          | After                        |
|-----------------------|-----------------|------------------------------|
| Tables joined         | 5               | 3 (2 + CTE)                 |
| GROUP BY columns      | 5               | 1                            |
| Unnecessary columns   | 3 (weight, city, status) | 0                   |
| Filter timing         | After all joins  | CTE pre-filters first        |
| Reviews table         | Scanned via LEFT JOIN | Not touched            |

### Why It's Better
- **Filter pushdown:** The CTE isolates delivered orders first using `idx_fct_orders_status`, reducing the fact set from ~99k to ~97k before any join occurs.
- **Fewer joins:** Removing sellers and reviews eliminates two Hash Join nodes entirely.
- **Smaller GROUP BY:** One column instead of five means a far smaller hash table and less memory pressure.
- **Expected improvement:** 3–5× faster on this dataset; gains compound on larger data.

---

## Case 2: Top Customers (Correlated Subquery → Flat Join)

### Before (Slow)
```sql
SELECT
    dc.customer_unique_id,
    (SELECT SUM(oi.price + oi.freight_value)
     FROM fct_order_items oi
     JOIN fct_orders fo ON oi.order_sk = fo.order_sk
     WHERE fo.customer_sk = dc.customer_sk
       AND fo.order_status = 'delivered'
    ) AS lifetime_value
FROM dim_customers dc
ORDER BY lifetime_value DESC NULLS LAST
LIMIT 50;
```

**Execution plan issues:**
- SubPlan executes once per customer row (~96k iterations)
- Each iteration performs a Nested Loop + Index Scan on fct_orders + Seq Scan on fct_order_items
- Total cost: O(customers × items_per_customer)

### After (Optimized)
```sql
SELECT
    dc.customer_unique_id,
    dc.customer_city,
    dc.customer_state,
    ROUND(SUM(oi.price + oi.freight_value), 2) AS lifetime_value,
    COUNT(DISTINCT fo.order_sk)                 AS order_count
FROM dim_customers dc
INNER JOIN fct_orders fo       ON dc.customer_sk = fo.customer_sk
INNER JOIN fct_order_items oi  ON fo.order_sk = oi.order_sk
WHERE fo.order_status = 'delivered'
GROUP BY dc.customer_unique_id, dc.customer_city, dc.customer_state
ORDER BY lifetime_value DESC
LIMIT 50;
```

### What Changed
| Aspect                | Before                  | After                 |
|-----------------------|-------------------------|-----------------------|
| Query structure       | Correlated subquery     | Flat join + GROUP BY  |
| Execution model       | 96k sub-plan executions | 1 hash join pass      |
| Sortable              | Sorts NULLs + values   | Only non-null results |

### Why It's Better
- **One pass vs 96k passes:** The flat join scans fct_order_items once and hash-aggregates, instead of running a subquery for every customer.
- **Expected improvement:** 50–100× faster.

---

## Case 3: Monthly Delivery Stats — Partial Covering Index

### Problem
The delivery trend query filters `order_status = 'delivered'` and reads `delivery_days` and
`is_late`, but without an index, Postgres must Seq Scan the entire fct_orders table.

### Before (No Index)
```
Seq Scan on fct_orders  (cost=0.00..4250 rows=96461 width=13)
  Filter: (order_status = 'delivered')
  Rows Removed by Filter: 2539
  Buffers: shared read=2145
```

### After (Partial Covering Index)
```sql
CREATE INDEX idx_fct_orders_delivery_cover
    ON fct_orders (order_date_sk)
    INCLUDE (delivery_days, is_late)
    WHERE order_status = 'delivered';
```

```
Index Only Scan using idx_fct_orders_delivery_cover on fct_orders
  (cost=0.29..1820 rows=96461 width=13)
  Heap Fetches: 0
  Buffers: shared hit=485
```

### Why It's Better
- **Partial index:** Only indexes delivered orders, so the index is ~97% the table but with zero wasted space on cancelled/shipped rows.
- **Covering (INCLUDE):** The planner reads delivery_days and is_late directly from the index leaf pages — no heap access needed (Index Only Scan).
- **Buffer reduction:** 2145 shared reads → 485 shared hits (entirely from cache).
- **Expected improvement:** 2–3× faster and fully cacheable.

---

## Case 4: Seller Ranking — Avoid Re-scanning with CTE Materialisation

### Before (Repeated Subquery)
```sql
SELECT
    seller_id,
    total_revenue,
    total_revenue / (SELECT SUM(price + freight_value) FROM fct_order_items) AS pct
FROM (
    SELECT ds.seller_id, SUM(oi.price + oi.freight_value) AS total_revenue
    FROM fct_order_items oi
    JOIN dim_sellers ds ON oi.seller_sk = ds.seller_sk
    GROUP BY ds.seller_id
) sub
ORDER BY total_revenue DESC;
```

**Problem:** The scalar subquery `(SELECT SUM(...) FROM fct_order_items)` runs independently and
scans the entire fact table a second time.

### After (Single-Pass Window Function)
```sql
SELECT
    ds.seller_id,
    SUM(oi.price + oi.freight_value)                              AS total_revenue,
    ROUND(
        SUM(oi.price + oi.freight_value)
        / SUM(SUM(oi.price + oi.freight_value)) OVER () * 100, 2
    )                                                              AS pct_of_total,
    RANK() OVER (ORDER BY SUM(oi.price + oi.freight_value) DESC)  AS revenue_rank
FROM fct_order_items oi
INNER JOIN dim_sellers ds ON oi.seller_sk = ds.seller_sk
GROUP BY ds.seller_id
ORDER BY total_revenue DESC;
```

### Why It's Better
- **Single scan:** `SUM(...) OVER ()` computes the grand total in the same aggregation pass — no second scan of fct_order_items.
- **Free ranking:** `RANK() OVER` is computed in the same window pass.
- **Expected improvement:** ~2× faster (eliminates the duplicate full-table scan).

---

## Case 5: State-wise Delivery — Filter Before Join

### Before
```sql
SELECT
    dc.customer_state,
    AVG(fo.delivery_days) AS avg_days
FROM fct_orders fo
JOIN dim_customers dc ON fo.customer_sk = dc.customer_sk
WHERE fo.order_status = 'delivered'
  AND fo.delivery_days IS NOT NULL
  AND dc.customer_state IS NOT NULL
GROUP BY dc.customer_state;
```

With no index on `customer_sk` in fct_orders, the join uses a Hash Join that builds a hash
table from all ~99k orders before filtering.

### After (Pre-filter + Index)
```sql
-- Ensure index exists:
-- CREATE INDEX idx_fct_orders_customer_sk ON fct_orders (customer_sk);

WITH delivered AS (
    SELECT customer_sk, delivery_days
    FROM fct_orders
    WHERE order_status = 'delivered'
      AND delivery_days IS NOT NULL
)
SELECT
    dc.customer_state,
    COUNT(*)                          AS orders,
    ROUND(AVG(d.delivery_days), 1)   AS avg_delivery_days
FROM delivered d
INNER JOIN dim_customers dc ON d.customer_sk = dc.customer_sk
WHERE dc.customer_state IS NOT NULL
GROUP BY dc.customer_state
ORDER BY avg_delivery_days;
```

### Why It's Better
- **Smaller hash table:** The CTE pre-filters to only delivered orders with non-null delivery days, shrinking the build side of the hash join.
- **Index-assisted join:** With `idx_fct_orders_customer_sk`, the join can switch to a Nested Loop + Index Scan if the CTE output is small enough.
- **Expected improvement:** 1.5–2× faster.

---

## Summary Table

| Case | Technique                        | Key Principle                   | Estimated Speedup |
|------|----------------------------------|---------------------------------|--------------------|
| 1    | Remove unnecessary joins + CTE   | Filter early, join less         | 3–5×               |
| 2    | Replace correlated subquery      | One pass beats N passes         | 50–100×            |
| 3    | Partial covering index           | Let the index answer the query  | 2–3×               |
| 4    | Window function vs scalar sub    | Single scan for grand total     | ~2×                |
| 5    | CTE pre-filter before join       | Shrink data before joining      | 1.5–2×             |

> **Note on speedup estimates:** These are directional estimates based on the Olist dataset
> size (~100k orders, ~113k items). On larger production datasets, the gains from indexing
> and join elimination compound significantly — often by an order of magnitude or more.
