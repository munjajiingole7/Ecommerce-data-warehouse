# E-Commerce Data Warehouse — SQL Analytics Project

A complete data engineering project that transforms the **Brazilian E-Commerce Public Dataset (Olist)** into a star-schema data warehouse, with production-grade staging pipelines, analytical queries, reusable views, and performance optimization.

---

## Project Overview

This project simulates the work of a data engineer building an analytics platform for a marketplace similar to Amazon. Starting from raw CSV exports, it delivers a fully modeled dimensional warehouse that answers business questions across revenue, customers, sellers, products, delivery, and payments.

**Target audience:** Hiring managers, data engineering peers, and anyone evaluating SQL proficiency at a senior level.

---

## Dataset

**Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle.

| Raw Table                  | Description                          | Approx Rows |
|----------------------------|--------------------------------------|-------------|
| `customers`                | Customer profiles and locations      | ~99k        |
| `orders`                   | Order headers with timestamps        | ~99k        |
| `order_items`              | Line items (product, seller, price)  | ~113k       |
| `products`                 | Product attributes and categories    | ~33k        |
| `sellers`                  | Seller profiles and locations        | ~3k         |
| `payments`                 | Payment methods and installments     | ~104k       |
| `reviews`                  | Review scores and comments           | ~100k       |
| `geolocation`              | ZIP code coordinates                 | ~1M         |
| `category_translation`     | Portuguese → English category names  | ~71         |

*Row counts are approximate based on the public dataset.*

---

## Architecture

```
┌─────────────┐     ┌────────────┐     ┌────────────────┐     ┌───────────────┐
│  CSV Files  │────▶│  Raw Layer │────▶│  Staging ETL   │────▶│  Star Schema  │
│  (Kaggle)   │     │ raw_*      │     │  stg_* scripts │     │ dim_* / fct_* │
└─────────────┘     └────────────┘     └────────────────┘     └───────┬───────┘
                                                                      │
                                                              ┌───────▼───────┐
                                                              │  Views (vw_*) │
                                                              │  Analytics    │
                                                              └───────────────┘
```

### Layer Details

| Layer       | Purpose                                                              |
|-------------|----------------------------------------------------------------------|
| **Raw**     | 1:1 mirror of CSVs. No transformation. Landing zone.                 |
| **Staging** | Deduplication, NULL handling, type casting, key resolution.          |
| **Dimensional** | Star schema: 4 dimension tables + 4 fact tables.               |
| **Views**   | Pre-built analytical summaries for BI tool consumption.              |

---

## Star Schema Design

**Fact Tables:**
- `fct_orders` — one row per order; delivery metrics, status
- `fct_order_items` — one row per line item; price, freight, seller
- `fct_payments` — one row per payment method/installment
- `fct_reviews` — one row per review; score, response time

**Dimension Tables:**
- `dim_customers` — deduplicated customer profiles
- `dim_sellers` — seller profiles
- `dim_products` — product attributes with English category names
- `dim_dates` — calendar dimension (2016–2018)

Full schema diagram: [`docs/data_model.md`](docs/data_model.md)

---

## SQL Concepts Demonstrated

| Concept              | Where Used                                      |
|----------------------|-------------------------------------------------|
| INNER / LEFT JOIN    | Every analytics query                           |
| Multi-table JOINs    | Revenue, seller, customer queries (4–5 tables)  |
| GROUP BY + HAVING    | Filtering aggregated results (min order counts) |
| CTEs (WITH)          | Monthly revenue, RFM segmentation, cohorts      |
| Multi-level CTEs     | Seller ranking per category, CLV calculation    |
| ROW_NUMBER()         | Best-selling products ranking                   |
| RANK() / DENSE_RANK()| Revenue ranking, category ranking               |
| LAG() / LEAD()       | Month-over-month growth, delivery trends        |
| SUM() OVER()         | Cumulative revenue share, YTD totals            |
| AVG() OVER()         | Rolling 3-month delivery averages               |
| NTILE()              | RFM score buckets for customer segmentation     |
| PERCENTILE_CONT()    | Median delivery days, median order value         |
| CASE WHEN            | Customer segmentation, price buckets, flags      |
| COALESCE             | NULL handling throughout staging layer           |
| Conditional agg.     | Quarterly pivots, positive/negative review counts|
| Partial indexes      | Covering index on delivered orders only          |

---

## Key Business Insights Enabled

1. **Revenue:** Monthly trends, MoM growth rates, YTD accumulation, category revenue share, Pareto analysis of top sellers.
2. **Customers:** New vs repeat rates, RFM segmentation (Champions / Loyal / At Risk / Lost), cohort retention, approximate CLV.
3. **Sellers:** Performance ranking per category, late delivery rates, sellers with high volume but poor reviews.
4. **Products:** Best sellers by units and revenue, categories with high freight-to-price ratios, high-sales-low-review improvement candidates.
5. **Delivery:** State-level delivery speed, late delivery percentages, weekend vs weekday performance, rolling trend analysis.
6. **Payments:** Payment method distribution by volume and value, installment behavior on credit cards, multi-method order patterns.

---

## Project Structure

```
sql-project/
├── data/                         # Place Olist CSV files here
├── schema/
│   ├── 01_create_raw_tables.sql  # Raw landing tables
│   └── 02_create_dimensional_tables.sql  # Star schema (dims + facts)
├── staging_queries/
│   ├── 01_stg_customers.sql      # Clean → dim_customers
│   ├── 02_stg_sellers.sql        # Clean → dim_sellers
│   ├── 03_stg_products.sql       # Clean + translate → dim_products
│   ├── 04_stg_dates.sql          # Generate dim_dates
│   ├── 05_stg_orders.sql         # Clean → fct_orders
│   ├── 06_stg_order_items.sql    # Clean → fct_order_items
│   ├── 07_stg_payments.sql       # Clean → fct_payments
│   └── 08_stg_reviews.sql        # Clean → fct_reviews
├── analytics_queries/
│   ├── 01_revenue_analysis.sql
│   ├── 02_customer_analytics.sql
│   ├── 03_seller_performance.sql
│   ├── 04_product_analysis.sql
│   ├── 05_delivery_analysis.sql
│   └── 06_payment_analysis.sql
├── views/
│   ├── 01_create_views.sql       # 5 reusable analytical views
│   └── 02_executive_dashboard_views.sql  # 6 executive dashboard views
├── optimization/
│   ├── 01_indexes.sql            # Index strategy + creation
│   └── 02_query_optimization.sql # Before/after optimization examples
├── docs/
│   ├── data_model.md             # Star schema documentation
│   ├── query_optimization_report.md  # Before vs after analysis (5 cases)
│   ├── business_insights.md      # 10 key business insights
│   └── github_upload_guide.md    # Step-by-step GitHub upload instructions
└── README.md                     # ← You are here
```

---

## How to Run

### Prerequisites

- PostgreSQL 13+ (any recent version works)
- The Olist dataset CSVs downloaded from [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

### Step-by-Step

```bash
# 1. Create database
createdb olist_warehouse

# 2. Create raw tables
psql -d olist_warehouse -f schema/01_create_raw_tables.sql

# 3. Load CSVs (adjust paths to your download location)
psql -d olist_warehouse -c "\COPY raw_customers FROM 'data/olist_customers_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_sellers FROM 'data/olist_sellers_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_products FROM 'data/olist_products_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_category_translation FROM 'data/product_category_name_translation.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_orders FROM 'data/olist_orders_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_order_items FROM 'data/olist_order_items_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_order_payments FROM 'data/olist_order_payments_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_order_reviews FROM 'data/olist_order_reviews_dataset.csv' CSV HEADER;"
psql -d olist_warehouse -c "\COPY raw_geolocation FROM 'data/olist_geolocation_dataset.csv' CSV HEADER;"

# 4. Create dimensional tables
psql -d olist_warehouse -f schema/02_create_dimensional_tables.sql

# 5. Run staging scripts IN ORDER
for f in staging_queries/0*.sql; do psql -d olist_warehouse -f "$f"; done

# 6. Create indexes
psql -d olist_warehouse -f optimization/01_indexes.sql

# 7. Create views
psql -d olist_warehouse -f views/01_create_views.sql
psql -d olist_warehouse -f views/02_executive_dashboard_views.sql

# 8. Run analytics (any query file)
psql -d olist_warehouse -f analytics_queries/01_revenue_analysis.sql
```

---

## Technologies

- **Database:** PostgreSQL 13+
- **SQL Features:** CTEs, window functions, conditional aggregation, partial indexes
- **Design Pattern:** Kimball star schema (fact + dimension tables)

---

## Executive Dashboard Views

Six additional views purpose-built for C-suite dashboards:

| View                       | Dashboard Widget                       |
|----------------------------|----------------------------------------|
| `vw_exec_kpi_snapshot`     | KPI tiles (revenue, orders, avg score) |
| `vw_exec_monthly_trend`    | Line chart — monthly performance       |
| `vw_exec_category_mix`     | Treemap — revenue by category + Pareto |
| `vw_exec_geo_performance`  | Choropleth map — performance by state  |
| `vw_exec_seller_health`    | Sortable table — seller health scores  |
| `vw_exec_payment_breakdown`| Donut chart — payment method split     |

---

## Query Optimization Report

Five documented optimization cases with before/after comparison:

| Case | Technique                     | Estimated Speedup |
|------|-------------------------------|--------------------|
| 1    | Remove unnecessary joins      | 3–5×               |
| 2    | Replace correlated subquery   | 50–100×            |
| 3    | Partial covering index        | 2–3×               |
| 4    | Window function vs scalar sub | ~2×                |
| 5    | CTE pre-filter before join    | 1.5–2×             |

Full report: [`docs/query_optimization_report.md`](docs/query_optimization_report.md)

---

## Business Insights

Ten actionable findings the warehouse surfaces — see [`docs/business_insights.md`](docs/business_insights.md):

1. Revenue is concentrated in a small seller base (Pareto pattern)
2. Repeat purchase rates are low — acquisition-dependent growth
3. RFM segmentation reveals actionable customer groups
4. Late deliveries correlate with poor review scores
5. Freight-to-price ratio varies dramatically by category
6. Credit card instalments drive higher average order values
7. Weekend orders experience different delivery dynamics
8. Some high-sales products have poor reviews (quality risk)
9. Multi-method payment orders reveal wallet behaviour
10. Cohort retention decays sharply after Month 1

---

## How to Upload to GitHub

A complete step-by-step guide (Git installation → first push → authentication → future updates)
is included at [`docs/github_upload_guide.md`](docs/github_upload_guide.md).

---

## License

This project uses the publicly available Olist dataset. The dataset is provided under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) by Olist. SQL code in this repository is provided as-is for educational and portfolio purposes.
