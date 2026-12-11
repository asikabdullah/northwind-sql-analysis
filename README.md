# Northwind SQL Business Analysis

**Business question:** Which customers, products and months drive Northwind's revenue, and where should the company focus to grow sales and fix operations?

The analysis answers 10 business questions using **only SQL** (SQLite), run from a Python notebook with `pandas.read_sql`.

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/asikabdullah/northwind-sql-analysis/blob/main/northwind_sql_analysis.ipynb)

## Headline finding: late deliveries are a deadline problem

![Late-delivery rate by days allowed to ship](images/late_rate_by_window.png)

About **23% of shipped orders arrive late**. I tested three possible causes in order:

1. **Shippers?** No. All three shippers have the same late rate (22.9%–23.3%) and the same ~7.8-day shipping time.
2. **Employees?** No. All nine employees are between 21.5% and 24.4% late. With ~1,800 orders each, that spread is within normal random variation.
3. **Deadline length?** Yes. Orders given **under 7 days** are late **67.1%** of the time; orders given **29+ days** are **never** late. Shipping takes ~8 days whatever the deadline, so roughly **87% of late orders come from deadlines shorter than two weeks**.

**Recommendation:** stop accepting deadlines under ~14 days, or set up a faster process for urgent orders.

| Days allowed | Orders | % late |
|---|---|---|
| Under 7 days | 3,418 | 67.1% |
| 7–13 days | 3,352 | 29.6% |
| 14–20 days | 2,995 | 12.8% |
| 21–28 days | 3,026 | 2.8% |
| 29+ days | 3,470 | 0.0% |

## Other key findings

- **Revenue is flat over time.** About **448.4M** in total from July 2012 to October 2023. Full years (2014–2022) stay between ~38M and ~41M, with year-on-year changes within ±7%. The +105% jump in 2013 and the −16.8% drop in 2023 come from partial years.
- **Price drives product revenue.** Côte de Blaye, the most expensive product (263.50), earns ~53.3M, more than double any other category's top product.
- **No customer concentration.** The top 25% of customers bring only 28.7% of revenue (bottom 25%: 22.2%). All 93 customers are repeat buyers, averaging ~175 orders each.
- **Two routes to top sales.** Margaret Peacock (most orders: 1,908) and Steven Buchanan (highest average order value: ~28,485) are effectively tied at ~51.5M and ~51.4M. All nine employees are within ~6.6% of each other.

![Monthly revenue](images/monthly_revenue.png)

## Questions answered

| # | Question | SQL techniques |
|---|---|---|
| Q1 | Top 10 customers by revenue | JOINs, GROUP BY, aggregation |
| Q2 | Monthly revenue trend | `strftime` date grouping |
| Q3 | Top product in each category | CTEs, `RANK() OVER (PARTITION BY ...)` |
| Q4 | Yearly revenue, running total, year-on-year growth | `SUM() OVER`, `LAG()` |
| Q5 | Repeat vs. one-time customers | `CASE WHEN`, `LEFT JOIN ... IS NULL` |
| Q6 | Revenue share by customer quartile | `NTILE(4)`, subquery |
| Q7 | Revenue by employee | String concatenation, `RANK()` on aggregates |
| Q8 | Shipping speed and late orders by shipper | `julianday()` date math, conditional counts |
| Q9 | Late-delivery rate by employee | Conditional counts |
| Q10 | Late-delivery rate by deadline length | CTEs, `CASE` bucketing, `AVG()` on 0/1 flags |

## Data

- **Source:** [jpwhite3/northwind-SQLite3](https://github.com/jpwhite3/northwind-SQLite3), an SQLite version of Microsoft's Northwind sample database (MIT license).
- **Size:** 93 customers, 16,282 orders, 609,283 order lines, 77 products, 9 employees, 3 shippers.
- **Revenue per order line:** `UnitPrice * Quantity * (1 - Discount)`.
- **Important caveat:** this version is filled with **generated (synthetic) orders**, so most patterns are much flatter than real sales data, and findings show associations rather than proven causes.

**Data checks:** customer, employee and yearly revenue totals all add up to the same ~448.4M, and shipped (16,261) plus unshipped (21) orders match the 16,282 total.

## Repository structure

```
northwind-sql-analysis/
├── northwind_sql_analysis.ipynb   # full analysis with outputs
├── sql/queries.sql                # all SQL queries in one file
├── images/                        # charts used in this README
├── requirements.txt
└── README.md
```

## How to run

**In Colab:** click the badge above and choose *Runtime → Run all*. The notebook downloads the database automatically.

**Locally:**

```bash
git clone https://github.com/asikabdullah/northwind-sql-analysis.git
cd northwind-sql-analysis
pip install -r requirements.txt
jupyter notebook northwind_sql_analysis.ipynb
```

## Tools

Python, SQLite, pandas, matplotlib, Google Colab.

## Author

Abdullah Al Jubair: [GitHub](https://github.com/asikabdullah)
