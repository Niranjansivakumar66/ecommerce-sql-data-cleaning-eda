/* ============================================================
   E-COMMERCE ORDERS: SQL DATA CLEANING & EXPLORATORY DATA ANALYSIS
   ============================================================
   Author   : Vere Niranjan Siva Kumar
   Dataset  : ecommerce_orders (raw e-commerce transactions)
   Tools    : MySQL

   PROJECT OVERVIEW
   -----------------
   Raw e-commerce order data was messy and needed cleaning before
   analysis: duplicate rows, inconsistent text casing/whitespace,
   invalid ages, negative quantities, mixed date formats, and
   inconsistent payment mode labels.

   This script is organized into two parts:
     PART 1 - DATA CLEANING   : dedup, standardize, fix invalid data
     PART 2 - EXPLORATORY DATA ANALYSIS (EDA) : sales, revenue,
              customer behavior, and category performance insights

   Each query includes a comment explaining the business question
   it answers and the key insight found in the data.
   ============================================================ */


/* ============================================================
   PART 1: DATA CLEANING
   ============================================================ */

-- ------------------------------------------------------------
-- 1.1 Remove Duplicate Records
-- ------------------------------------------------------------
-- Approach: rebuild the table with a ROW_NUMBER() column
-- (Roll_id) partitioned by order_id, then remove any row
-- where Roll_id > 1 (i.e. repeat occurrences of the same order).

SELECT *
FROM ecommerce_orders2;

INSERT INTO ecommerce_orders2
SELECT *,
       ROW_NUMBER() OVER(PARTITION BY order_id) AS Roll_id
FROM ecommerce_orders1;

-- Identify duplicate rows
SELECT *
FROM ecommerce_orders2
WHERE Roll_id > 1;

-- Spot-check a specific order_id known to have duplicates
SELECT *
FROM ecommerce_orders2
WHERE order_id = 'ORD1305';

-- Found 13 duplicate records. Remove them.
DELETE
FROM ecommerce_orders2
WHERE Roll_id > 1;

-- Confirm duplicates are gone
SELECT *
FROM ecommerce_orders2
WHERE Roll_id > 1;


-- ------------------------------------------------------------
-- 1.2 Standardize Text Fields & Fix Invalid Values
-- ------------------------------------------------------------

-- customer_name had leading/trailing whitespace -> trim it
UPDATE ecommerce_orders2
SET customer_name = TRIM(customer_name);

-- Confirm no more leading-space names remain
SELECT *
FROM ecommerce_orders2
WHERE customer_name LIKE ' %';

-- age column had a few invalid negative values (data entry errors)
-- Row count was small, so these were removed rather than imputed
DELETE
FROM ecommerce_orders2
WHERE age = -5;

-- Confirm no negative ages remain
SELECT *
FROM ecommerce_orders2
WHERE age < 0;

-- city column had inconsistent casing/whitespace
-- (e.g. "Hyderabad", "hyderabad", "MUMBAI", "Delhi ")
SELECT DISTINCT city
FROM ecommerce_orders2;

UPDATE ecommerce_orders2
SET city = TRIM(city);

UPDATE ecommerce_orders2
SET city = LOWER(city);

-- payment_mode had inconsistent casing (e.g. "UPI" vs "upi")
UPDATE ecommerce_orders2
SET payment_mode = LOWER(payment_mode);

-- Standardize the "cod" abbreviation to a full readable label
UPDATE ecommerce_orders2
SET payment_mode = REPLACE(payment_mode, 'cod', 'cash on delivery');


-- ------------------------------------------------------------
-- 1.3 Fix Inconsistent Date Formats
-- ------------------------------------------------------------
-- order_date was stored as TEXT with 3 different formats:
--   YYYY-MM-DD, DD-MM-YYYY, DD/MM/YYYY, DD-Mon-YYYY
-- Solution: build a new DATE column using CASE + STR_TO_DATE
-- based on pattern matching, then replace the old column.

ALTER TABLE ecommerce_orders2
ADD COLUMN new_date DATE;

UPDATE ecommerce_orders2
SET new_date =
    CASE
        WHEN order_date LIKE '____-__-__'
            THEN STR_TO_DATE(order_date, '%Y-%m-%d')
        WHEN order_date LIKE '__-__-____'
            THEN STR_TO_DATE(order_date, '%d-%m-%Y')
        WHEN order_date LIKE '__/__/____'
            THEN STR_TO_DATE(order_date, '%d/%m/%Y')
        WHEN order_date LIKE '__-___-____'
            THEN STR_TO_DATE(order_date, '%d-%b-%Y')
    END;

-- Sanity check: make sure every original date was successfully parsed
SELECT new_date, order_date
FROM ecommerce_orders2
WHERE new_date IS NULL
  AND order_date IS NOT NULL;

-- All dates parsed successfully -> drop the old text column
-- and promote new_date to be the official order_date column
ALTER TABLE ecommerce_orders2
DROP COLUMN order_date;

ALTER TABLE ecommerce_orders2
RENAME COLUMN new_date TO order_date;

ALTER TABLE ecommerce_orders2
MODIFY COLUMN order_date DATE AFTER total_amount;


-- ------------------------------------------------------------
-- 1.4 Fix Invalid Quantity / Amount Values
-- ------------------------------------------------------------
-- quantity should never be negative. A small number of rows had
-- quantity < 0 -- likely a returns/refund process writing to the
-- same column. Since the row count was small and there was no
-- separate "returns" context, these rows were removed.

SELECT *
FROM ecommerce_orders2
WHERE quantity < 0;

SELECT *
FROM ecommerce_orders2
WHERE total_amount < 0;

DELETE
FROM ecommerce_orders2
WHERE quantity < 0;

-- Confirm clean-up
SELECT *
FROM ecommerce_orders2;


-- ------------------------------------------------------------
-- 1.5 Drop Unnecessary Helper Column
-- ------------------------------------------------------------
-- Roll_id was only needed to identify duplicates -- not needed
-- for analysis, so it is dropped once cleaning is complete.

ALTER TABLE ecommerce_orders2
DROP COLUMN Roll_id;

-- ------------------------------------------------------------
-- Data is now clean and ready for exploratory analysis.
-- ------------------------------------------------------------



/* ============================================================
   PART 2: EXPLORATORY DATA ANALYSIS (EDA)
   ============================================================ */

SELECT *
FROM ecommerce_orders2;


-- ------------------------------------------------------------
-- 2.1 Sales & Revenue Analysis
-- ------------------------------------------------------------

-- Q: What is the total revenue by category?
SELECT category, SUM(total_amount) AS amount
FROM ecommerce_orders2
GROUP BY category
ORDER BY amount DESC;
-- Insight: Groceries and Electronics generate the highest revenue.

-- Q: Which city generates the most and least revenue?
SELECT city, SUM(total_amount) AS amount
FROM ecommerce_orders2
GROUP BY city
ORDER BY amount DESC;
-- Insight: Hyderabad generates the highest revenue from orders.

-- Q: What is the monthly revenue trend?
SELECT
    DATE_FORMAT(order_date, '%Y-%m') AS month,
    SUM(total_amount) AS revenue
FROM ecommerce_orders2
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY revenue DESC;
-- Insight: Revenue peaks every year between March and July.

-- Q: What is the quarterly revenue trend?
SELECT
    YEAR(order_date) AS year,
    QUARTER(order_date) AS quarter,
    SUM(total_amount) AS revenue
FROM ecommerce_orders2
GROUP BY YEAR(order_date), QUARTER(order_date)
ORDER BY revenue DESC;
-- Insight: Q3 consistently shows the highest revenue.

-- Q: What is the average order value (AOV), overall and by category?
SELECT
    category,
    AVG(total_amount) AS category_average,
    (SELECT AVG(total_amount) FROM ecommerce_orders2) AS overall_average
FROM ecommerce_orders2
GROUP BY category;

-- Q: Which category has the highest and lowest average unit price?
SELECT category, AVG(unit_price) AS avg_unit_price
FROM ecommerce_orders2
GROUP BY category
ORDER BY avg_unit_price DESC;
-- Insight: Groceries has the highest average unit price.


-- ------------------------------------------------------------
-- 2.2 Customer Behavior Analysis
-- ------------------------------------------------------------

-- Q: Which age group buys the most?
WITH age_groups AS (
    SELECT
        *,
        CASE
            WHEN age BETWEEN 0 AND 18  THEN 'Child (0-18)'
            WHEN age BETWEEN 19 AND 24 THEN 'Young Student (19-24)'
            WHEN age BETWEEN 25 AND 40 THEN 'Employee (25-40)'
            WHEN age BETWEEN 41 AND 60 THEN 'Mid-Career (41-60)'
            WHEN age BETWEEN 61 AND 100 THEN 'Senior (61-100)'
        END AS age_bucket
    FROM ecommerce_orders2
)
SELECT
    age_bucket,
    COUNT(*) AS customer_count
FROM age_groups
GROUP BY age_bucket
ORDER BY customer_count DESC;
-- Insight: Customers aged 40+ place the most orders.

-- Q: Which payment mode is most popular, and does it vary by category?
SELECT category, payment_mode, COUNT(*) AS order_count
FROM ecommerce_orders2
GROUP BY category, payment_mode
ORDER BY order_count DESC;
-- Insight: UPI is the most popular payment mode overall;
-- usage varies by category, with UPI, credit card, and COD
-- being the top three across most categories.

-- Q: Does average quantity per order vary by category?
SELECT
    category,
    AVG(quantity) AS category_avg_quantity,
    (SELECT AVG(quantity) FROM ecommerce_orders2) AS overall_avg_quantity
FROM ecommerce_orders2
GROUP BY category
ORDER BY category_avg_quantity DESC;
-- Insight: No significant difference in average quantity across categories.

-- Q: Do higher discounts correlate with higher quantity purchased?
SELECT
    CASE
        WHEN discount_pct = 0 THEN 'No Discount'
        WHEN discount_pct BETWEEN 1 AND 10 THEN '1-10%'
        WHEN discount_pct BETWEEN 11 AND 20 THEN '11-20%'
        WHEN discount_pct BETWEEN 21 AND 30 THEN '21-30%'
        ELSE '30%+'
    END AS discount_bucket,
    AVG(quantity) AS avg_quantity,
    COUNT(*) AS number_of_orders
FROM ecommerce_orders2
WHERE quantity > 0
GROUP BY discount_bucket
ORDER BY avg_quantity DESC;


-- ------------------------------------------------------------
-- 2.3 Category Performance Analysis
-- ------------------------------------------------------------

-- Q: Which category has the highest revenue and sales volume?
SELECT
    category,
    SUM(total_amount) AS total_revenue,
    SUM(quantity) AS total_sales
FROM ecommerce_orders2
GROUP BY category
ORDER BY total_revenue DESC;
-- Insight: Groceries leads in both revenue and sales volume.

-- Q: Which category gets the best/worst average customer rating?
SELECT category, AVG(rating) AS avg_rating
FROM ecommerce_orders2
GROUP BY category
ORDER BY avg_rating DESC;
-- Insight: Sports and Groceries receive the best ratings;
-- Beauty receives the worst average rating.

-- Q: Are there seasonal spikes in order volume?
SELECT
    YEAR(order_date) AS order_year,
    QUARTER(order_date) AS quarter,
    COUNT(DISTINCT order_id) AS total_orders
FROM ecommerce_orders2
GROUP BY YEAR(order_date), QUARTER(order_date)
ORDER BY quarter DESC;
-- Insight: Q3 shows the highest seasonal spike in order volume.


/* ============================================================
   END OF SCRIPT
   ============================================================ */
