  # E-Commerce Orders: SQL Data Cleaning & Exploratory Data Analysis

A end-to-end SQL project where a messy, real-world-style e-commerce orders
dataset (500+ rows) is cleaned and explored entirely using **MySQL** — no
Python, no Excel. The goal: simulate the kind of data quality issues
analysts face daily, then extract real business insights from it.

## 📌 Problem

The raw dataset (`ecommerce_orders_raw.csv`) had multiple real-world data
quality issues:

| Issue | Example |
|---|---|
| Duplicate rows | Same `order_id` appearing multiple times |
| Inconsistent text casing/whitespace | `"Hyderabad"`, `"hyderabad"`, `"MUMBAI"`, `" Delhi "` |
| Invalid values | Negative ages (`-5`), negative order quantities |
| Mixed date formats | `2023-05-01`, `01/05/2023`, `01-May-2023` all in the same column |
| Inconsistent categorical labels | `"UPI"` vs `"upi"`, `"COD"` vs `"Cash on Delivery"` |
| Missing values | Nulls scattered across `city`, `age`, `unit_price`, `rating` |

## 🧹 What I Did — Data Cleaning

1. **Removed duplicates** using `ROW_NUMBER()` partitioned by `order_id`
2. **Standardized text fields** — trimmed whitespace, lowercased `city` and `payment_mode`
3. **Fixed invalid values** — removed rows with negative ages and negative quantities
4. **Unified date formats** — parsed 4 different date formats into a single `DATE` column using `CASE` + `STR_TO_DATE`
5. **Standardized categorical labels** — e.g. `cod` → `cash on delivery`
6. **Dropped helper/unnecessary columns** used only during the cleaning process

## 🔍 What I Did — Exploratory Data Analysis

Explored the cleaned data across three angles:

- **Sales & Revenue** — revenue by category/city, monthly & quarterly trends, average order value, average unit price by category
- **Customer Behavior** — age-group purchase patterns, payment mode preference by category, quantity vs. discount relationship
- **Category Performance** — revenue vs. sales volume leaders, average ratings by category, seasonal order spikes

## 📊 Key Insights

- **Groceries** leads in both total revenue *and* sales volume — and also gets the **best average rating**, alongside Sports.
- **Beauty** has the **worst average rating** of any category — worth investigating further (returns? product quality?).
- **Hyderabad** generates the highest revenue among all cities.
- Revenue peaks every year between **March–July**, and **Q3** consistently shows the highest order volume — a clear seasonal pattern.
- **UPI** is the most-used payment method overall, followed by credit card and cash on delivery.
- Customers aged **40+** place the most orders.
- No meaningful difference in average quantity per order across categories or discount tiers — discounting doesn't appear to drive bulk buying in this dataset.

## 🗂️ Repo Structure

```
├── ecommerce_orders_raw.csv        # Raw, uncleaned dataset
├── ecommerce_sql_project.sql       # Full SQL script (cleaning + EDA, commented)
└── README.md                       # This file
```

## ▶️ How to Run

1. Import `ecommerce_orders_raw.csv` into a MySQL table named `ecommerce_orders1`
2. Run `ecommerce_sql_project.sql` top to bottom — it creates the cleaned
   table `ecommerce_orders2`, applies all cleaning steps, then runs the EDA queries
3. Each query is commented with the business question it answers and the
   insight found

## 🛠️ Tools Used

- MySQL (window functions, CASE statements, date parsing, aggregate functions, CTEs)

## 📎 Dataset

Synthetic e-commerce order data (customer name, age, city, category, price,
quantity, order date, payment mode, rating, discount %) — intentionally
generated with realistic data quality issues for practice purposes.

---

*If you spot ways to extend this analysis (cohort analysis, RFM segmentation,
customer lifetime value, etc.) — feel free to fork and build on it.*
