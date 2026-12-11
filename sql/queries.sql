-- Northwind SQL Business Analysis: all queries (SQLite)
-- Revenue per order line = UnitPrice * Quantity * (1 - Discount)

-- Setup / exploration
SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;

-- Setup / exploration
SELECT 'Customers' AS table_name, COUNT(*) AS rows FROM Customers
UNION ALL SELECT 'Orders', COUNT(*) FROM Orders
UNION ALL SELECT 'Order Details', COUNT(*) FROM "Order Details"
UNION ALL SELECT 'Products', COUNT(*) FROM Products
UNION ALL SELECT 'Categories', COUNT(*) FROM Categories
UNION ALL SELECT 'Employees', COUNT(*) FROM Employees
UNION ALL SELECT 'Suppliers', COUNT(*) FROM Suppliers
UNION ALL SELECT 'Shippers', COUNT(*) FROM Shippers;

-- Q1. Who are the top 10 customers by revenue?
SELECT
    c.CompanyName,
    c.Country,
    COUNT(DISTINCT o.OrderID) AS num_orders,
    ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2) AS revenue
FROM Orders o
JOIN "Order Details" od ON o.OrderID = od.OrderID
JOIN Customers c        ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID
ORDER BY revenue DESC
LIMIT 10;

-- Q2. How does revenue change month by month?
SELECT MIN(OrderDate) AS first_order, MAX(OrderDate) AS last_order, COUNT(*) AS total_orders FROM Orders;

-- Q2. How does revenue change month by month?
SELECT
    strftime('%Y-%m', o.OrderDate) AS month,
    COUNT(DISTINCT o.OrderID) AS num_orders,
    ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2) AS revenue
FROM Orders o
JOIN "Order Details" od ON o.OrderID = od.OrderID
GROUP BY month
ORDER BY month;

-- Q3. What is the top product by revenue in each category?
WITH product_revenue AS (
    SELECT
        cat.CategoryName,
        p.ProductName,
        ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2) AS revenue
    FROM "Order Details" od
    JOIN Products p     ON od.ProductID = p.ProductID
    JOIN Categories cat ON p.CategoryID = cat.CategoryID
    GROUP BY cat.CategoryName, p.ProductName
),
ranked AS (
    SELECT *,
           RANK() OVER (PARTITION BY CategoryName ORDER BY revenue DESC) AS rnk
    FROM product_revenue
)
SELECT CategoryName, ProductName, revenue
FROM ranked
WHERE rnk = 1
ORDER BY revenue DESC;

-- Q3. What is the top product by revenue in each category?
SELECT ProductName, UnitPrice
FROM Products
ORDER BY UnitPrice DESC
LIMIT 5;

-- Q4. How does revenue grow year by year, and what is the cumulative total?
WITH yearly AS (
    SELECT
        strftime('%Y', o.OrderDate) AS year,
        ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2) AS revenue
    FROM Orders o
    JOIN "Order Details" od ON o.OrderID = od.OrderID
    GROUP BY year
)
SELECT
    year,
    revenue,
    ROUND(SUM(revenue) OVER (ORDER BY year), 2) AS running_total,
    LAG(revenue) OVER (ORDER BY year) AS prev_year_revenue,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY year))
          / LAG(revenue) OVER (ORDER BY year), 1) AS yoy_growth_pct
FROM yearly
ORDER BY year;

-- Q5. How many customers are repeat buyers vs. one-time buyers?
WITH customer_orders AS (
    SELECT CustomerID, COUNT(*) AS num_orders
    FROM Orders
    GROUP BY CustomerID
)
SELECT
    CASE
        WHEN num_orders = 1 THEN 'One-time'
        WHEN num_orders BETWEEN 2 AND 5 THEN '2-5 orders'
        ELSE '6+ orders'
    END AS customer_type,
    COUNT(*) AS num_customers,
    ROUND(AVG(num_orders), 1) AS avg_orders
FROM customer_orders
GROUP BY customer_type
ORDER BY num_customers DESC;

-- Q5. How many customers are repeat buyers vs. one-time buyers?
SELECT c.CustomerID, c.CompanyName
FROM Customers c
LEFT JOIN Orders o ON c.CustomerID = o.CustomerID
WHERE o.OrderID IS NULL;

-- Q6. How is revenue split across customer groups (top 25%, next 25%, etc.)?
WITH customer_revenue AS (
    SELECT
        o.CustomerID,
        SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) AS revenue
    FROM Orders o
    JOIN "Order Details" od ON o.OrderID = od.OrderID
    GROUP BY o.CustomerID
),
grouped AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY revenue DESC) AS quartile
    FROM customer_revenue
)
SELECT
    quartile,
    COUNT(*) AS num_customers,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(100.0 * SUM(revenue) / (SELECT SUM(revenue) FROM customer_revenue), 1) AS pct_of_revenue
FROM grouped
GROUP BY quartile
ORDER BY quartile;

-- Q7. Which employees generate the most revenue?
SELECT
    e.FirstName || ' ' || e.LastName AS employee,
    e.Title,
    COUNT(DISTINCT o.OrderID) AS num_orders,
    ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)), 2) AS revenue,
    ROUND(SUM(od.UnitPrice * od.Quantity * (1 - od.Discount))
          / COUNT(DISTINCT o.OrderID), 2) AS avg_order_value,
    RANK() OVER (ORDER BY SUM(od.UnitPrice * od.Quantity * (1 - od.Discount)) DESC) AS rnk
FROM Employees e
JOIN Orders o           ON e.EmployeeID = o.EmployeeID
JOIN "Order Details" od ON o.OrderID = od.OrderID
GROUP BY e.EmployeeID
ORDER BY revenue DESC;

-- Q8. How fast does each shipper deliver, and how many orders ship late?
SELECT
    s.CompanyName AS shipper,
    COUNT(*) AS num_orders,
    ROUND(AVG(julianday(o.ShippedDate) - julianday(o.OrderDate)), 1) AS avg_days_to_ship,
    SUM(CASE WHEN o.ShippedDate > o.RequiredDate THEN 1 ELSE 0 END) AS late_orders,
    ROUND(100.0 * SUM(CASE WHEN o.ShippedDate > o.RequiredDate THEN 1 ELSE 0 END)
          / COUNT(*), 1) AS pct_late
FROM Orders o
JOIN Shippers s ON o.ShipVia = s.ShipperID
WHERE o.ShippedDate IS NOT NULL
GROUP BY s.CompanyName
ORDER BY pct_late DESC;

-- Q8. How fast does each shipper deliver, and how many orders ship late?
SELECT COUNT(*) AS not_shipped FROM Orders WHERE ShippedDate IS NULL;

-- Q9. Is the late-delivery rate linked to which employee handles the order?
SELECT
    e.FirstName || ' ' || e.LastName AS employee,
    COUNT(*) AS shipped_orders,
    ROUND(AVG(julianday(o.ShippedDate) - julianday(o.OrderDate)), 1) AS avg_days_to_ship,
    ROUND(100.0 * SUM(CASE WHEN o.ShippedDate > o.RequiredDate THEN 1 ELSE 0 END)
          / COUNT(*), 1) AS pct_late
FROM Orders o
JOIN Employees e ON o.EmployeeID = e.EmployeeID
WHERE o.ShippedDate IS NOT NULL
GROUP BY e.EmployeeID
ORDER BY pct_late DESC;

-- Q10. Are orders with shorter delivery windows more likely to be late?
WITH windows AS (
    SELECT
        OrderID,
        CAST(julianday(RequiredDate) - julianday(OrderDate) AS INTEGER) AS days_allowed,
        julianday(ShippedDate) - julianday(OrderDate) AS days_taken,
        CASE WHEN ShippedDate > RequiredDate THEN 1 ELSE 0 END AS is_late
    FROM Orders
    WHERE ShippedDate IS NOT NULL
)
SELECT
    days_allowed,
    COUNT(*) AS num_orders,
    ROUND(AVG(days_taken), 1) AS avg_days_taken,
    ROUND(100.0 * AVG(is_late), 1) AS pct_late
FROM windows
GROUP BY days_allowed
ORDER BY days_allowed;

-- Q10. Are orders with shorter delivery windows more likely to be late?
WITH windows AS (
    SELECT
        julianday(RequiredDate) - julianday(OrderDate) AS days_allowed,
        CASE WHEN ShippedDate > RequiredDate THEN 1 ELSE 0 END AS is_late
    FROM Orders
    WHERE ShippedDate IS NOT NULL
)
SELECT
    CASE
        WHEN days_allowed < 7  THEN '1) under 7 days'
        WHEN days_allowed < 14 THEN '2) 7-13 days'
        WHEN days_allowed < 21 THEN '3) 14-20 days'
        WHEN days_allowed < 29 THEN '4) 21-28 days'
        ELSE '5) 29+ days'
    END AS window_group,
    COUNT(*) AS num_orders,
    ROUND(100.0 * AVG(is_late), 1) AS pct_late
FROM windows
GROUP BY window_group
ORDER BY window_group;
