# Data Model — Star Schema Design

## Overview

This project transforms the raw Olist Brazilian E-Commerce dataset into a dimensional
data warehouse using a **star schema**. The model separates measurable business events
(facts) from their descriptive context (dimensions), enabling fast analytical queries
with simple joins.

---

## Architecture Layers

```
Raw CSV Files
     │
     ▼
┌──────────────┐
│   STAGING    │  stg_* tables — cleaned, deduplicated, type-cast
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  DIMENSIONS  │  dim_* tables — descriptive attributes, surrogate keys
└──────┬───────┘
       │
       ▼
┌──────────────┐
│    FACTS     │  fct_* tables — measurable events at grain level
└──────┬───────┘
       │
       ▼
┌──────────────┐
│    VIEWS     │  vw_* views — pre-built analytics on top of the star schema
└──────────────┘
```

---

## Star Schema Diagram

```
                          ┌─────────────────┐
                          │  dim_customers   │
                          │─────────────────│
                          │ customer_sk (PK) │
                          │ customer_id      │
                          │ city             │
                          │ state            │
                          └────────┬────────┘
                                   │
┌──────────────────┐     ┌─────────┴──────────┐     ┌──────────────────┐
│   dim_products   │     │   fct_order_items   │     │   dim_sellers    │
│──────────────────│     │────────────────────│     │──────────────────│
│ product_sk (PK)  ├─────┤ order_item_sk (PK) ├─────┤ seller_sk (PK)   │
│ product_id       │     │ order_sk (FK)      │     │ seller_id        │
│ category_name    │     │ product_sk (FK)    │     │ city             │
│ category_english │     │ customer_sk (FK)   │     │ state            │
│ weight_g         │     │ seller_sk (FK)     │     └──────────────────┘
│ length_cm        │     │ date_sk (FK)       │
│ height_cm        │     │ price              │
│ width_cm         │     │ freight_value      │
└──────────────────┘     │ quantity           │
                         └─────────┬──────────┘
                                   │
              ┌────────────────────┼────────────────────┐
              │                    │                    │
    ┌─────────┴────────┐ ┌────────┴─────────┐ ┌───────┴────────┐
    │    dim_dates      │ │  fct_payments    │ │  fct_reviews   │
    │──────────────────│ │─────────────────│ │───────────────│
    │ date_sk (PK)     │ │ payment_sk (PK) │ │ review_sk (PK)│
    │ full_date        │ │ order_sk (FK)   │ │ order_sk (FK) │
    │ year             │ │ payment_type    │ │ review_score  │
    │ quarter          │ │ installments    │ │ created_at    │
    │ month            │ │ payment_value   │ │ answered_at   │
    │ month_name       │ │ payment_seq     │ └───────────────┘
    │ day_of_week      │ └─────────────────┘
    │ is_weekend       │
    └──────────────────┘

                    ┌────────────────────┐
                    │   fct_orders       │
                    │────────────────────│
                    │ order_sk (PK)      │
                    │ order_id           │
                    │ customer_sk (FK)   │
                    │ order_date_sk (FK) │
                    │ delivered_date_sk  │
                    │ estimated_date_sk  │
                    │ order_status       │
                    │ delivery_days      │
                    │ is_late            │
                    └────────────────────┘
```

---

## Grain Definitions

| Table             | Grain (one row = …)                            |
|-------------------|-------------------------------------------------|
| fct_order_items   | One product line-item within one order           |
| fct_orders        | One customer order                               |
| fct_payments      | One payment installment/method within one order  |
| fct_reviews       | One review submitted for one order               |

---

## Surrogate Key Strategy

Every dimension and fact table uses an integer **surrogate key** (`*_sk`) generated
with `SERIAL` / auto-increment. Natural business keys (e.g. `order_id`, `customer_id`)
are preserved for traceability but are never used as join keys in the star schema.

---

## Slowly Changing Dimensions

For this dataset (a static snapshot), SCD handling is not required. In a production
system, `dim_customers` and `dim_sellers` would use **SCD Type 2** with
`valid_from` / `valid_to` columns.
