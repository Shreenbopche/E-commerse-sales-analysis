-- Q1:  Dashboard KPIs
SELECT
  COUNT(*)                                                    AS total_orders,
  ROUND(SUM(CASE WHEN Order_Status NOT IN ('Cancelled','Returned')
                 THEN Total_Amount END), 2)                   AS total_revenue,
  ROUND(SUM(CASE WHEN Order_Status NOT IN ('Cancelled','Returned')
                 THEN Total_Amount END)
        / SUM(Order_Status NOT IN ('Cancelled','Returned')), 2) AS avg_order_value,
  COUNT(DISTINCT Customer_ID)                                 AS total_customers,
  ROUND(SUM(Order_Status = 'Delivered') * 100 / COUNT(*), 2)  AS delivered_pct,
  ROUND(SUM(Order_Status = 'Cancelled') * 100 / COUNT(*), 2)  AS cancelled_pct,
  ROUND(SUM(Order_Status = 'Returned')  * 100 / COUNT(*), 2)  AS returned_pct
FROM sales_clean;

-- Q2: Monthly revenue with month-over-month growth
WITH monthly AS (
  SELECT DATE_FORMAT(Order_Date,'%Y-%m') AS ym,
         SUM(Total_Amount) AS revenue
  FROM sales_clean
  WHERE Order_Status NOT IN ('Cancelled','Returned')
  GROUP BY ym
)
SELECT ym,
       ROUND(revenue,2) AS revenue,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY ym))
             / LAG(revenue) OVER (ORDER BY ym) * 100, 2) AS mom_growth_pct
FROM monthly
ORDER BY ym;

-- Q3: Top 10 cities by revenue
SELECT City, COUNT(*) AS orders, ROUND(SUM(Total_Amount),2) AS revenue
FROM sales_clean
WHERE Order_Status NOT IN ('Cancelled','Returned')
GROUP BY City
ORDER BY revenue DESC
LIMIT 10;

-- Q4: Revenue by state with share of total
SELECT State,
       ROUND(SUM(Total_Amount),2) AS revenue,
       ROUND(SUM(Total_Amount) * 100 / SUM(SUM(Total_Amount)) OVER (), 2) AS pct_of_total
FROM sales_clean
WHERE Order_Status NOT IN ('Cancelled','Returned')
GROUP BY State
ORDER BY revenue DESC;

-- Q5: Cancellation and return rate by payment mode
SELECT Payment_Mode,
       COUNT(*) AS orders,
       ROUND(SUM(Order_Status = 'Cancelled') * 100 / COUNT(*), 2) AS cancel_pct,
       ROUND(SUM(Order_Status = 'Returned')  * 100 / COUNT(*), 2) AS return_pct
FROM sales_clean
GROUP BY Payment_Mode
ORDER BY cancel_pct DESC;

-- Q6: Revenue by category
SELECT p.Category, COUNT(*) AS orders, ROUND(SUM(s.Total_Amount),2) AS revenue
FROM sales_clean s
JOIN products p ON s.Product_ID = p.Product_ID
WHERE s.Order_Status NOT IN ('Cancelled','Returned')
GROUP BY p.Category
ORDER BY revenue DESC;
-- Q7: Top 10 brands by revenue
SELECT p.Brand, ROUND(SUM(s.Total_Amount),2) AS revenue
FROM sales_clean s
JOIN products p ON s.Product_ID = p.Product_ID
WHERE s.Order_Status NOT IN ('Cancelled','Returned')
GROUP BY p.Brand
ORDER BY revenue DESC
LIMIT 10;
-- Q7: Top 10 brands by revenue
SELECT p.Brand, ROUND(SUM(s.Total_Amount),2) AS revenue
FROM sales_clean s
JOIN products p ON s.Product_ID = p.Product_ID
WHERE s.Order_Status NOT IN ('Cancelled','Returned')
GROUP BY p.Brand
ORDER BY revenue DESC
LIMIT 10;
-- Q8: Top 3 products in each category (window function)
WITH ranked AS (
  SELECT p.Category, p.Product_Name,
         ROUND(SUM(s.Total_Amount),2) AS revenue,
         RANK() OVER (PARTITION BY p.Category ORDER BY SUM(s.Total_Amount) DESC) AS rnk
  FROM sales_clean s
  JOIN products p ON s.Product_ID = p.Product_ID
  WHERE s.Order_Status NOT IN ('Cancelled','Returned')
  GROUP BY p.Category, p.Product_Name
)
SELECT * FROM ranked WHERE rnk <= 3 ORDER BY Category, rnk;

-- Q9: Does a bigger discount lead to more units sold?
SELECT CASE WHEN p.Discount_Percent < 10 THEN '0-9%'
            WHEN p.Discount_Percent < 20 THEN '10-19%'
            WHEN p.Discount_Percent < 30 THEN '20-29%'
            ELSE '30%+' END AS discount_band,
       COUNT(*)           AS orders,
       SUM(s.Quantity)    AS units_sold,
       ROUND(AVG(s.Quantity),2) AS avg_qty_per_order
FROM sales_clean s
JOIN products p ON s.Product_ID = p.Product_ID
GROUP BY discount_band
ORDER BY discount_band;

-- Q10: Revenue by customer tier
SELECT c.Customer_Tier,
       COUNT(DISTINCT s.Customer_ID) AS customers,
       ROUND(SUM(s.Total_Amount),2)  AS revenue,
       ROUND(SUM(s.Total_Amount) / COUNT(DISTINCT s.Customer_ID), 2) AS revenue_per_customer
FROM sales_clean s
JOIN customers c ON s.Customer_ID = c.Customer_ID
WHERE s.Order_Status NOT IN ('Cancelled','Returned')
GROUP BY c.Customer_Tier
ORDER BY revenue DESC;


-- Q11: One-time vs repeat buyers
WITH cust AS (
  SELECT Customer_ID, COUNT(*) AS orders
  FROM sales_clean
  WHERE Order_Status NOT IN ('Cancelled','Returned')
  GROUP BY Customer_ID
)
SELECT CASE WHEN orders = 1 THEN 'One-time'
            WHEN orders <= 3 THEN '2-3 orders'
            ELSE '4+ orders' END AS buyer_type,
       COUNT(*) AS customers
FROM cust
GROUP BY buyer_type;

-- Q12: Pareto check: how much revenue comes from the top 20% of customers?
WITH cust AS (
  SELECT Customer_ID, SUM(Total_Amount) AS spent
  FROM sales_clean
  WHERE Order_Status NOT IN ('Cancelled','Returned')
  GROUP BY Customer_ID
),
bucketed AS (
  SELECT spent, NTILE(5) OVER (ORDER BY spent DESC) AS bucket FROM cust
)
SELECT bucket,
       COUNT(*) AS customers,
       ROUND(SUM(spent),2) AS revenue,
       ROUND(SUM(spent) * 100 / SUM(SUM(spent)) OVER (), 2) AS pct_of_revenue
FROM bucketed
GROUP BY bucket
ORDER BY bucket;

-- Q13: Behaviour by age group
SELECT Customer_Age_Group,
       COUNT(*) AS orders,
       ROUND(AVG(Total_Amount),2) AS avg_order_value,
       ROUND(SUM(Order_Status = 'Returned') * 100 / COUNT(*), 2) AS return_pct
FROM sales_clean
GROUP BY Customer_Age_Group
ORDER BY avg_order_value DESC;

-- Q14: Average rating and review coverage by category
SELECT p.Category,
       ROUND(AVG(s.Rating),2) AS avg_rating,
       COUNT(s.Rating) AS rated_orders,
       ROUND(COUNT(s.Rating) * 100 / COUNT(*), 1) AS pct_rated
FROM sales_clean s
JOIN products p ON s.Product_ID = p.Product_ID
GROUP BY p.Category
ORDER BY avg_rating DESC;

-- Q20: Coupon usage vs no coupon: order value and returns
SELECT CASE WHEN Coupon_Code = 'NO_COUPON' THEN 'No coupon' ELSE 'Used coupon' END AS coupon_use,
       COUNT(*) AS orders,
       ROUND(AVG(Order_Value),2) AS avg_order_value,
       ROUND(SUM(Order_Status = 'Returned') * 100 / COUNT(*), 2) AS return_pct
FROM sales_clean
GROUP BY coupon_use;

SELECT Coupon_Code, COUNT(*) AS orders,
       ROUND(SUM(Coupon_Discount),2) AS total_discount_given
FROM sales_clean
WHERE Coupon_Code <> 'NO_COUPON'
GROUP BY Coupon_Code ORDER BY total_discount_given DESC;
SELECT Customer_Tier, MIN(Total_Spent), MAX(Total_Spent), COUNT(*)
FROM customers GROUP BY Customer_Tier;