# Olist E-Commerce Analysis (SQL + Power BI)

An end-to-end analysis of ~100k orders from Olist, a Brazilian e-commerce marketplace (2016–2018). I wrote the SQL queries in SQLite to answer business questions, then built an interactive Power BI dashboard with my own data model and DAX measures.

![Dashboard overview](images/dashboard_overview.png)

## Business questions

1. How is revenue trending, and is the business still growing?
2. Does delivery speed affect customer ratings?
3. Where are late deliveries concentrated?
4. How many customers come back, and how much are they worth?

## Key findings

**1. Growth has stalled.**
Revenue grew fast through 2017 and peaked with Black Friday in November 2017 (+53% month over month). Since early 2018 it has plateaued at about R$1.0–1.2M per month.

**2. Slow delivery hurts ratings.**
1-star orders took 21.2 days to arrive on average, twice as long as 5-star orders (10.6 days). Late orders averaged about 2.5 stars versus 4.3 for on-time orders.

**3. Late deliveries are concentrated in the Northeast.**
The national late rate is 8.1%, but Alagoas (AL) reaches 23.9%, with a 24.5-day average delivery time. The top states for late deliveries are all in the Northeast, far from the seller base in the Southeast.

**4. Retention is the biggest opportunity.**
Only about 3% of customers ever made a second purchase, but those repeat customers spent about twice as much per person (R$315 vs R$162). Within 180 days of a first purchase, only 1.7–2.5% of each 2017 monthly cohort came back.

**Other observations**
- About 70% of reviews on orders that were never delivered were 1-star, so non-delivery is a separate driver of bad reviews.
- Canceled and unavailable orders averaged about R$219, well above the R$160 average order value.
- Data quality: a few orders show "delivered" status without a delivery date, and some orders stayed in "invoiced" status for over a year.

## Recommendations

- Prioritize logistics improvements for Northeast states.
- Treat delivery time as a core customer-satisfaction metric.
- Invest in retention (follow-ups, loyalty offers), since repeat customers are worth about twice as much.

## Tools

- **SQL (SQLite, DB Browser for SQLite):** joins, aggregation, CTEs, CASE WHEN, conditional aggregation, window functions (LAG, ROW_NUMBER, SUM OVER), date calculations
- **Power BI:** Power Query cleaning, star-schema data model, date table, DAX measures (CALCULATE, DIVIDE, DISTINCTCOUNT, AVERAGEX, DATEDIFF, DATEADD), Top N filters, conditional formatting, drill-through

## SQL analysis

All queries are in [`sql/olist_analysis.sql`](sql/olist_analysis.sql), grouped by level:

| Level | Questions | Techniques |
|---|---|---|
| 1. Single table | Order counts, order status, top states, payment methods | GROUP BY, WHERE, LIMIT, AVG |
| 2. Joins | Monthly revenue, top categories, delivery days vs rating | JOIN (2–3 tables), SUM, julianday |
| 3. CTE + CASE WHEN | New vs repeat customers, late vs on-time ratings | WITH, CASE WHEN, COUNT(DISTINCT) |
| 4. Window functions | MoM growth, top 3 products per category, running total, 180-day repeat rate by cohort | LAG, ROW_NUMBER + PARTITION BY, SUM() OVER, multi-step CTEs |

Decisions worth noting:
- "A customer" is `customer_unique_id`, not `customer_id`, because Olist issues a new `customer_id` for every order.
- Revenue excludes canceled and unavailable orders.
- Category revenue uses item price (`order_items.price`), not order-level payments, to avoid double counting orders with several items.
- Cohorts from the last six months of data were excluded from the 180-day repeat analysis, since those customers had not yet had 180 days to come back.

## Power BI dashboard

**Data model:** `orders` at the center, linked to `order_items`, `order_payments`, `order_reviews` and `customers`, plus a `products` → category translation chain and a dedicated date table.

![Data model](images/data_model.png)

**Pages**
- **Dashboard:** KPI cards (valid revenue, valid orders, average order value, late rate), monthly revenue trend, month-over-month growth, revenue by state, year and category slicers
- **Details:** top 10 categories by revenue, late rate by state (conditional formatting), average delivery days by review score
- **State Detail:** drill-through page for any state

![Details page](images/details.png)

Every headline number in Power BI was checked against the SQL results (for example, total revenue R$16,008,872 and late rate 8.11% match in both).

**Opening the report:** `powerbi/olist_dashboard.pbix` opens directly in Power BI Desktop with the data included. `powerbi/olist_dashboard.pbit` is a lightweight template with the same model, measures and pages but no data; open it and point it to the CSVs in `data/` when prompted.

## Data

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle, licensed CC BY-NC-SA 4.0. The seven tables used in this project are included in `data/` as CSVs, redistributed under the same license with credit to Olist.

## Repository structure

```
├── README.md
├── data/
│   ├── customers.csv
│   ├── order_items.csv
│   ├── order_payments.csv
│   ├── order_reviews.csv
│   ├── orders.csv
│   ├── product_category_name_translation.csv
│   └── products.csv
├── sql/
│   └── olist_analysis.sql
├── powerbi/
│   ├── olist_dashboard.pbix
│   └── olist_dashboard.pbit
└── images/
    ├── dashboard_overview.png
    ├── data_model.png
    └── details.png
```
