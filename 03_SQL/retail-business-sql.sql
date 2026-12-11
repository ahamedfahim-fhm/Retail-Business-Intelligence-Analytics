USE retail_analytics;

/* ========================= 1. SALES ANALYSIS ========================= */

-- Q01. Revenue by product category
SELECT p.category, ROUND(SUM(oi.item_revenue), 2) AS total_revenue
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY p.category
ORDER BY total_revenue DESC;



-- Q02. Top 10 products by revenue
SELECT p.product_id, p.product_name,
       ROUND(SUM(oi.item_revenue), 2) AS total_revenue
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY p.product_id, p.product_name
ORDER BY total_revenue DESC
LIMIT 10;

-- Q03. Profit by product category
SELECT p.category, ROUND(SUM(oi.profit), 2) AS total_profit
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY p.category
ORDER BY total_profit DESC;

-- Q04. Top 10 products by quantity sold
SELECT p.product_id, p.product_name, p.category,
       SUM(oi.quantity) AS total_quantity_sold
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY p.product_id, p.product_name, p.category
ORDER BY total_quantity_sold DESC
LIMIT 10;

-- Q05. Average order value for delivered orders
SELECT COUNT(*) AS delivered_orders,
       ROUND(SUM(final_amount), 2) AS total_revenue,
       ROUND(AVG(final_amount), 2) AS average_order_value
FROM orders
WHERE order_status = 'Delivered';

-- Q06. Revenue by delivery state
SELECT delivery_state,
       COUNT(*) AS delivered_orders,
       ROUND(SUM(final_amount), 2) AS total_revenue,
       ROUND(AVG(final_amount), 2) AS average_order_value
FROM orders
WHERE order_status = 'Delivered'
GROUP BY delivery_state
ORDER BY total_revenue DESC;

-- Q07. Revenue by customer segment
SELECT c.customer_segment,
       COUNT(DISTINCT o.order_id) AS delivered_orders,
       ROUND(SUM(o.final_amount), 2) AS total_revenue,
       ROUND(AVG(o.final_amount), 2) AS average_order_value
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.customer_segment
ORDER BY total_revenue DESC;

-- Q08. Top 10 customers by delivered-order spending.
-- Uses orders.final_amount, avoiding payment-join duplication.
SELECT c.customer_id, c.city, c.state,
       COUNT(o.order_id) AS delivered_orders,
       ROUND(SUM(o.final_amount), 2) AS total_spending
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.customer_id, c.city, c.state
ORDER BY total_spending DESC
LIMIT 10;

/* ========================= 2. CUSTOMER ANALYSIS ========================= */

-- Q09. One-time versus repeat customers (Delivered orders only)
WITH customer_orders AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
customer_types AS (
    SELECT customer_id, total_orders,
           CASE WHEN total_orders = 1
                THEN 'One-time customer'
                ELSE 'Repeat customer'
           END AS customer_type
    FROM customer_orders
)
SELECT customer_type,
       COUNT(*) AS total_customers,
       SUM(total_orders) AS delivered_orders,
       ROUND(
           COUNT(*) * 100.0 /
           NULLIF((SELECT COUNT(*) FROM customer_types), 0), 2
       ) AS customer_percentage
FROM customer_types
GROUP BY customer_type
ORDER BY total_customers DESC;

-- Q10. Customer purchase frequency summary
WITH customer_orders AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT COUNT(*) AS customers_with_delivered_orders,
       ROUND(AVG(total_orders), 2) AS average_orders_per_customer,
       MIN(total_orders) AS minimum_orders,
       MAX(total_orders) AS maximum_orders
FROM customer_orders;

-- Q11. Distribution of customers by purchase frequency
WITH customer_orders AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS total_orders
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN total_orders = 1 THEN '1 order'
        WHEN total_orders BETWEEN 2 AND 3 THEN '2-3 orders'
        WHEN total_orders BETWEEN 4 AND 6 THEN '4-6 orders'
        WHEN total_orders BETWEEN 7 AND 10 THEN '7-10 orders'
        ELSE 'More than 10 orders'
    END AS purchase_frequency,
    COUNT(*) AS total_customers
FROM customer_orders
GROUP BY purchase_frequency
ORDER BY MIN(total_orders);

-- Q12. Customer-level historical revenue-based value (not predictive CLV)
SELECT c.customer_id, c.customer_segment,
       COUNT(DISTINCT o.order_id) AS delivered_orders,
       ROUND(SUM(o.final_amount), 2) AS historical_customer_value
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY c.customer_id, c.customer_segment
ORDER BY historical_customer_value DESC;

-- Q13. Summary of historical customer value
WITH customer_value AS (
    SELECT customer_id, SUM(final_amount) AS lifetime_value
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
)
SELECT COUNT(*) AS customers_with_delivered_orders,
       ROUND(SUM(lifetime_value), 2) AS total_customer_revenue,
       ROUND(AVG(lifetime_value), 2) AS average_historical_value,
       ROUND(MAX(lifetime_value), 2) AS highest_historical_value,
       ROUND(MIN(lifetime_value), 2) AS lowest_historical_value
FROM customer_value;

-- Q14. Monthly active customers (based on delivered orders)
SELECT DATE_FORMAT(STR_TO_DATE(order_date, '%Y-%m-%d'), '%Y-%m')
           AS order_month,
       COUNT(DISTINCT customer_id) AS monthly_active_customers
FROM orders
WHERE order_status = 'Delivered'
GROUP BY order_month
ORDER BY order_month;

/* ========================= 3. PRODUCT & PROMOTION ANALYSIS ========================= */

-- Q15. Top 10 products by profit margin
SELECT p.product_id, p.product_name, p.category,
       SUM(oi.quantity) AS quantity_sold,
       ROUND(SUM(oi.item_revenue), 2) AS total_revenue,
       ROUND(SUM(oi.item_cost), 2) AS total_cost,
       ROUND(SUM(oi.profit), 2) AS total_profit,
       ROUND(SUM(oi.profit) * 100.0 /
             NULLIF(SUM(oi.item_revenue), 0), 2) AS profit_margin_percentage
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.order_status = 'Delivered'
GROUP BY p.product_id, p.product_name, p.category
HAVING SUM(oi.item_revenue) > 0
ORDER BY profit_margin_percentage DESC
LIMIT 10;

-- Q16. Revenue and profit by order discount band (descriptive, not causal)
SELECT
    CASE
        WHEN o.discount_percentage = 0 THEN 'No discount'
        WHEN o.discount_percentage <= 10 THEN '1-10%'
        WHEN o.discount_percentage <= 20 THEN '11-20%'
        WHEN o.discount_percentage <= 30 THEN '21-30%'
        ELSE 'Above 30%'
    END AS discount_band,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.item_revenue), 2) AS total_revenue,
    ROUND(SUM(oi.profit), 2) AS total_profit,
    ROUND(SUM(oi.profit) * 100.0 /
          NULLIF(SUM(oi.item_revenue), 0), 2) AS profit_margin_percentage
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Delivered'
GROUP BY discount_band
ORDER BY MIN(o.discount_percentage);

-- Q17. Coupon performance
SELECT o.coupon_code,
       COUNT(DISTINCT o.order_id) AS total_orders,
       ROUND(SUM(oi.item_revenue), 2) AS total_revenue,
       ROUND(SUM(oi.profit), 2) AS total_profit,
       ROUND(SUM(oi.profit) * 100.0 /
             NULLIF(SUM(oi.item_revenue), 0), 2) AS profit_margin_percentage
FROM orders o
JOIN order_item oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Delivered'
  AND o.coupon_code IS NOT NULL
  AND TRIM(o.coupon_code) <> ''
GROUP BY o.coupon_code
ORDER BY total_profit DESC
LIMIT 10;

/* ========================= 4. PAYMENT ANALYSIS ========================= */

-- Q18. Popularity of payment methods
SELECT payment_method,
       COUNT(*) AS total_payment_records,
       ROUND(SUM(amount_paid), 2) AS total_amount_paid
FROM payments
GROUP BY payment_method
ORDER BY total_payment_records DESC;

-- Q19. Payment status distribution
SELECT payment_status,
       COUNT(*) AS total_payment_records,
       ROUND(SUM(amount_paid), 2) AS total_amount
FROM payments
GROUP BY payment_status
ORDER BY total_payment_records DESC;

-- Q20. Monthly payment activity (all payment statuses)
SELECT DATE_FORMAT(STR_TO_DATE(payment_date, '%Y-%m-%d'), '%Y-%m')
           AS payment_month,
       COUNT(*) AS total_payment_records,
       ROUND(SUM(amount_paid), 2) AS total_amount_paid
FROM payments
GROUP BY payment_month
ORDER BY payment_month;

/* ========================= 5. RETURNS ANALYSIS ========================= */

-- Q21. Return reasons
SELECT return_reason,
       COUNT(*) AS total_return_records,
       ROUND(SUM(refund_amount), 2) AS total_refund_amount
FROM returns
GROUP BY return_reason
ORDER BY total_return_records DESC;

-- Q22. Products with the most return records and refund value
SELECT p.product_id, p.product_name, p.category,
       COUNT(DISTINCT r.return_id) AS total_return_records,
       ROUND(SUM(r.refund_amount), 2) AS total_refund_amount
FROM returns r
JOIN products p ON r.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY total_return_records DESC
LIMIT 10;

-- Q23. Return status distribution
SELECT return_status,
       COUNT(*) AS total_return_records,
       ROUND(SUM(refund_amount), 2) AS total_refund_amount
FROM returns
GROUP BY return_status
ORDER BY total_return_records DESC;

-- Q24. Product-level return-record proxy.
-- Returns has no returned-quantity column. Aggregate sales and returns
-- separately to prevent join fan-out from inflating sold-unit totals.
WITH sold_by_product AS (
    SELECT oi.product_id, SUM(oi.quantity) AS delivered_units_sold
    FROM orders o
    JOIN order_item oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY oi.product_id
),
returns_by_product AS (
    SELECT r.product_id, COUNT(DISTINCT r.return_id) AS return_records
    FROM returns r
    JOIN orders o ON r.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
    GROUP BY r.product_id
)
SELECT p.product_id, p.product_name, p.category,
       s.delivered_units_sold,
       COALESCE(r.return_records, 0) AS return_records,
       ROUND(COALESCE(r.return_records, 0) * 100.0 /
             NULLIF(s.delivered_units_sold, 0), 2)
           AS return_record_proxy_percentage
FROM products p
JOIN sold_by_product s ON p.product_id = s.product_id
LEFT JOIN returns_by_product r ON p.product_id = r.product_id
ORDER BY return_record_proxy_percentage DESC
LIMIT 10;

-- Q25. Overall return-record proxy (not a true unit-return rate)
WITH delivered_units AS (
    SELECT SUM(oi.quantity) AS total_delivered_units
    FROM orders o
    JOIN order_item oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Delivered'
),
return_records AS (
    SELECT COUNT(DISTINCT r.return_id) AS total_return_records
    FROM returns r
    JOIN orders o ON r.order_id = o.order_id
    WHERE o.order_status = 'Delivered'
)
SELECT delivered_units.total_delivered_units,
       return_records.total_return_records,
       ROUND(return_records.total_return_records * 100.0 /
             NULLIF(delivered_units.total_delivered_units, 0), 2)
           AS return_record_proxy_percentage
FROM delivered_units
CROSS JOIN return_records;

/* ========================= 6. SALES GROWTH ANALYSIS ========================= */

-- Q26. Monthly delivered-order revenue
SELECT DATE_FORMAT(STR_TO_DATE(order_date, '%Y-%m-%d'), '%Y-%m')
           AS sales_month,
       COUNT(DISTINCT order_id) AS total_orders,
       ROUND(SUM(final_amount), 2) AS monthly_revenue
FROM orders
WHERE order_status = 'Delivered'
GROUP BY sales_month
ORDER BY sales_month;

-- Q27. Month-over-month revenue growth
WITH monthly_sales AS (
    SELECT DATE_FORMAT(STR_TO_DATE(order_date, '%Y-%m-%d'), '%Y-%m')
               AS sales_month,
           ROUND(SUM(final_amount), 2) AS monthly_revenue
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY sales_month
),
sales_growth AS (
    SELECT sales_month, monthly_revenue,
           LAG(monthly_revenue) OVER (ORDER BY sales_month)
               AS previous_month_revenue
    FROM monthly_sales
)
SELECT sales_month, monthly_revenue, previous_month_revenue,
       ROUND((monthly_revenue - previous_month_revenue) * 100.0 /
             NULLIF(previous_month_revenue, 0), 2) AS mom_growth_percentage
FROM sales_growth
ORDER BY sales_month;

-- Q28. Year-over-year revenue growth
WITH yearly_sales AS (
    SELECT YEAR(STR_TO_DATE(order_date, '%Y-%m-%d')) AS sales_year,
           COUNT(DISTINCT order_id) AS total_orders,
           ROUND(SUM(final_amount), 2) AS yearly_revenue
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY sales_year
),
yearly_growth AS (
    SELECT sales_year, total_orders, yearly_revenue,
           LAG(yearly_revenue) OVER (ORDER BY sales_year)
               AS previous_year_revenue
    FROM yearly_sales
)
SELECT sales_year, total_orders, yearly_revenue, previous_year_revenue,
       ROUND((yearly_revenue - previous_year_revenue) * 100.0 /
             NULLIF(previous_year_revenue, 0), 2) AS yoy_growth_percentage
FROM yearly_growth
ORDER BY sales_year;
