# E-commerce Sales Analysis with SQL

An end-to-end SQL project: cleaning, transforming and analysing 123,231 online-store orders in MySQL to find where the business makes money and where it leaks it.

## Problem statement

An online store has 123,231 orders but no clear view of what drives revenue and what wastes money. This project answers five business questions for business and growth leadership (e-commerce head, marketing, product and operations managers):

1. Is revenue growing, and when does it peak or dip?
2. Which states, categories and brands carry the business?
3. Who are the best customers, and how dependent is the business on them?
4. Do discounts and coupons increase sales?
5. Where do cancellations and returns hurt?

## Dataset

Three linked tables, orders from **Jun 2024 to Jun 2026**.

| Table | Rows | Key columns |
|---|---|---|
| `sales` | 123,231 | Order_ID, Customer_ID, Product_ID, dates, quantity, price, coupon, total, payment mode, status, rating, city, state |
| `customers` | 40,000 | Customer_ID, gender, age group, city, state, tier, total spent |
| `products` | 2,000 | Product_ID, name, category, brand, price, discount, stock |

Coverage: 10 states, 39 cities, 7 product categories.

### ER diagram

![ER diagram](images/er_diagram.png)

`customers` 1 : many `sales` many : 1 `products`. Primary keys on all three tables; foreign keys `sales.Customer_ID` and `sales.Product_ID`.

## Data cleaning log

Raw tables were left untouched. All cleaning was done on `sales_clean`.

| Issue found | Fix |
|---|---|
| BOM characters (`ï»¿`) in ID column names | Renamed columns |
| No duplicate IDs, no orphan keys | Verified, nothing removed |
| 98,421 orders with a blank coupon | Labelled `NO_COUPON` |
| 64,252 blank ratings and reviews | Kept as `NULL` (not 0), so averages are not pulled down |
| 55 coupons bigger than the item value; one order total of -2.07 | Capped discount at item value, recalculated `Total_Amount` |
| State `UP` beside full state names | Standardised to `UTTAR PRADESH` |
| Dates and times stored as text | Converted to `DATE` and `TIME` |
| `TEXT` ID columns, no keys | Converted to `VARCHAR(20)`, added primary and foreign keys |
| Order money columns | Verified `Order_Value = Quantity x Unit_Price` and `Total_Amount = Order_Value + Shipping - Discount`: 0 mismatches |

## Assumptions

- **Revenue** is `Total_Amount` (item value + shipping - coupon discount).
- Revenue and average order value **exclude Cancelled and Returned orders**. Cancellation and return rates use all orders.
- Every order has a delivery date, even Cancelled and Processing ones, so delivery time should only be read for Delivered orders.
- `Customer_Tier` appears to be based on total spend (Silver under 20,000, Gold 20,000 to 50,000, Platinum 50,000 and above). The dataset does not document this rule.

## Key numbers

| Metric | Value |
|---|---|
| Orders | 123,231 |
| Revenue (valid orders) | about 2.63 billion |
| Delivered / Cancelled / Returned | 80.0% / 5.0% / 4.9% of orders |

## Top insights

### 1. A fifth of customers bring over half of the revenue

Customers were ranked by spend and split into five equal groups of 7,506 (`NTILE(5)`).

| Customer group | Share of revenue |
|---|---|
| Top 20% | 55.9% |
| 20-40% | 25.0% |
| 40-60% | 12.8% |
| 60-80% | 5.3% |
| Bottom 20% | 1.1% |

The `Customer_Tier` column hides this: Platinum starts at 50,000 spent and holds 68% of customers.

**Action:** run a VIP retention program for the top 20% and split the broad Platinum tier.

![Insight 1](images/insight1.png)

### 2. Electronics is 73% of revenue, and growth is flat

- Electronics: 1.91 billion of 2.63 billion (72.7%). The five biggest brands (HP, Noise, boAt, Samsung, Apple) are all electronics.
- Grocery, Beauty and Books together are under 2%.
- Revenue in the last 12 months is only +0.1% vs the 12 months before; every month sits between 95M and 111M.

**Action:** cross-sell Home, Sports and Fashion to electronics buyers, and grow the four states with under 8.1% revenue share (Delhi, Tamil Nadu, Karnataka, West Bengal).

![Insight 2](images/insight2.png)

### 3. Coupons give away about 30.7M for almost no gain

| | With coupon | Without coupon |
|---|---|---|
| Orders | 24,810 | 98,421 |
| Avg order value | 24,126 | 23,919 (+0.9% with coupon) |
| Return rate | 4.97% | 4.92% |

- Units per order are 1.25 in every discount band, so deeper discounts do not raise basket size.
- SAVE10 accounts for about 97% of coupon cost (29.7M).
- The total includes discounts on orders later cancelled or returned, so treat it as an estimate.

**Action:** pause SAVE10 in one region for a month and compare revenue before cutting coupons everywhere.

![Insight 3](images/insight3.png)

## SQL skills used

Joins, `GROUP BY` / `HAVING`, CTEs, window functions (`LAG`, `RANK`, `NTILE`, `SUM() OVER()`), `CASE WHEN`, subqueries, type conversion, data validation, primary and foreign keys.

## Repository structure

```
.
├── sql/
│   └── ecommerce_analysis.sql    # cleaning, transformation and Q1-Q22 analysis queries
├── images/
│   ├── er_diagram.png
│   ├── insight1.png
│   ├── insight2.png
│   ├── insight3.png
│   └── dashboard.png
├── presentation/
│   └── E-commerce_SQL_Analysis.pptx
└── README.md
```

## How to run

1. Create a MySQL 8.0+ database and import the three CSV files as `sales`, `products` and `customers`.
2. Run `sql/ecommerce_analysis.sql` from top to bottom. Window functions need MySQL 8.0 or newer.
3. Run each query separately in MySQL Workbench (select it, then Ctrl+Enter).

The raw data is not included in this repository.

## Limitations and next steps

- No cost or profit data, so the analysis covers revenue only.
- Two years of data; relationships found are correlations, which is why the recommendations are tests.
- Next: add profit margins, study cancellation and return causes by payment mode and age group, track repeat purchases, and rebuild the dashboard in Power BI.

## Tools

MySQL, MySQL Workbench, Excel / PowerPoint.

## Author

**[Your name]** · [LinkedIn](https://www.linkedin.com/in/your-profile) · [GitHub](https://github.com/your-username)
