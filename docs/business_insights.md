# Business Insights Summary — Olist E-Commerce Marketplace

This document summarises the key analytical findings that the data warehouse is designed to
surface. Each insight maps directly to one or more queries/views in the project.

> **Data caveat:** The numbers described below are structural patterns observable in the
> Olist public dataset (2016–2018 Brazilian e-commerce). Exact figures should be verified
> by running the queries against the loaded data. The insights below describe the *type*
> of finding each query surfaces, not hard-coded statistics.

---

## Insight 1 — Revenue is Heavily Concentrated in a Small Seller Base

**Query:** `analytics_queries/01_revenue_analysis.sql` → A4 (Top sellers with cumulative share)

A Pareto pattern is expected: a small percentage of sellers likely generates a disproportionate
share of total marketplace revenue. The cumulative share query reveals exactly where the
80/20 threshold falls, helping the business team identify which seller relationships are
critical to protect and which long-tail sellers need growth support.

**Business action:** Prioritise account management for top-revenue sellers; build enablement
programmes for the mid-tier to reduce concentration risk.

---

## Insight 2 — Repeat Purchase Rates are Low, Indicating Acquisition Dependence

**Query:** `analytics_queries/02_customer_analytics.sql` → B1 (New vs repeat customers)

In many marketplace datasets, the vast majority of customers place only one order. The
new-vs-repeat query quantifies this month by month. If the repeat rate stays under 5–10%,
the business is effectively paying full acquisition cost on almost every transaction.

**Business action:** Invest in post-purchase email sequences, loyalty programmes, and
personalised recommendations to move the repeat rate upward.

---

## Insight 3 — RFM Segmentation Reveals Actionable Customer Groups

**Query:** `analytics_queries/02_customer_analytics.sql` → B3 (RFM segmentation)

The RFM model splits customers into segments like Champions, Loyal, At Risk, and Lost.
This matters because a single "average customer" metric hides the fact that a small group
of high-value buyers behaves completely differently from one-time purchasers.

**Business action:** Tailor marketing spend per segment — retention offers for At Risk,
win-back campaigns for Lost, exclusive access for Champions.

---

## Insight 4 — Late Deliveries Correlate Strongly with Poor Review Scores

**Queries:** `analytics_queries/03_seller_performance.sql` → C2, C3 | `analytics_queries/05_delivery_analysis.sql` → E3

Sellers with higher late-delivery percentages tend to show lower average review scores.
The state-wise delivery view reveals geographic patterns — states farther from major
logistics hubs (typically São Paulo) experience longer delivery times and higher late rates.

**Business action:** Flag sellers with >15% late delivery rates for logistics intervention;
negotiate regional carrier partnerships for underserved states.

---

## Insight 5 — Freight Cost as a Percentage of Price Varies Dramatically by Category

**Query:** `analytics_queries/04_product_analysis.sql` → D2 (Category performance dashboard)

Low-price, heavy categories can have freight costs exceeding 30–40% of the product price,
which depresses conversion rates and inflates perceived cost for buyers. Lightweight,
high-value categories show freight-to-price ratios under 5%.

**Business action:** Consider subsidised shipping for high-freight categories to improve
conversion; bundle lightweight items to improve average order value.

---

## Insight 6 — Credit Card Installments Drive Higher Average Order Values

**Query:** `analytics_queries/06_payment_analysis.sql` → F2 (Installment behaviour)

Orders paid via credit card instalments tend to have higher total values than single-payment
orders. Customers willingly spend more when they can spread the cost. The installment
distribution query shows the most popular instalment counts (typically 1–3, with a tail up to
10+).

**Business action:** Promote instalment options more prominently at checkout; test messaging
like "Only R$X/month in 6 instalments" on product pages.

---

## Insight 7 — Weekend Orders Experience Slightly Different Delivery Dynamics

**Query:** `analytics_queries/05_delivery_analysis.sql` → E4 (Weekend vs weekday)

Orders placed on weekends may face an additional day of processing delay if fulfilment
centres operate on reduced weekend schedules. The query quantifies whether this gap is
material enough to warrant operational changes.

**Business action:** If weekend late rates are measurably higher, consider adjusting estimated
delivery dates for weekend orders or incentivising weekday purchasing.

---

## Insight 8 — A Handful of Products Have High Sales Volume but Poor Reviews

**Query:** `analytics_queries/04_product_analysis.sql` → D4 (High sales, low reviews)

Products that sell well despite bad reviews represent both a quality risk and an opportunity.
They likely rank well in search/discovery, but negative reviews will eventually erode
conversion. Identifying them early allows intervention before the damage compounds.

**Business action:** Contact the sellers of flagged products to address quality issues;
consider adding quality warnings or adjusting search ranking for products below a score
threshold.

---

## Insight 9 — Multi-Method Payment Orders Reveal Wallet Behaviour

**Query:** `analytics_queries/06_payment_analysis.sql` → F4 (Multi-method orders)

A non-trivial number of orders use more than one payment method (e.g. credit card + voucher,
or boleto + credit card). Understanding this pattern helps optimise checkout UX and fraud
detection rules.

**Business action:** Ensure the checkout flow gracefully handles split payments; investigate
whether multi-method orders have different fraud or chargeback rates.

---

## Insight 10 — Cohort Retention Decays Sharply After Month 1

**Query:** `analytics_queries/02_customer_analytics.sql` → B4 (Cohort retention)

When customers are grouped by their first-purchase month, retention typically drops steeply
after the first month and flattens to near-zero by month 3–4. This "leaky bucket" pattern
is common in marketplaces without subscription mechanics.

**Business action:** Focus retention efforts on the 0–30 day window after first purchase.
Automated email sequences, personalised product recommendations, and first-repeat-purchase
discounts are highest-ROI during this period.

---

## How These Insights Connect

```
Revenue Concentration (1) ──► Seller Management
        │
        ▼
Low Repeat Rate (2) ◄──────► RFM Segmentation (3)
        │                           │
        ▼                           ▼
Cohort Decay (10) ◄───── Retention Campaigns
        │
        ▼
Late Deliveries (4) ──► Poor Reviews ──► Products at Risk (8)
        │
        ▼
Freight Costs (5) ──────► Cart Abandonment
        │
        ▼
Instalments (6) ◄──────► Higher AOV
        │
        ▼
Multi-Payment (9) ──────► Checkout Optimisation
```

Each insight feeds into the next. A data-driven marketplace uses these connections to
prioritise investments: fixing delivery reduces bad reviews, which improves repeat rates,
which reduces acquisition dependence, which improves unit economics.
