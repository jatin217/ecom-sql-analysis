-- sql bussiness querries i came up with on sql practice dataset 
-- 1. City-Wise Revenue and Net Profit
-- The problem: Leadership wants to know which cities are actually bringing in profit, not just high sales volume, so marketing knows where to spend ad budget.
--  Also made sure to filter out cancelled/returned orders so our numbers don't look inflated.




WITH city_sales AS (
    SELECT 
        c.city,
        o.order_id,
        oi.quantity,
        (oi.quantity * p.price * (1 - oi.discount)) AS line_revenue,
        (oi.quantity * (p.price * (1 - oi.discount) - p.cost)) AS line_profit
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE o.status NOT IN ('Cancelled', 'Returned')
)
SELECT 
    city,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS units_sold,
    ROUND(SUM(line_revenue), 2) AS total_revenue,
    ROUND(SUM(line_profit), 2) AS net_profit,
    ROUND((SUM(line_profit) / SUM(line_revenue)) * 100, 2) AS profit_margin_pct
FROM city_sales
GROUP BY city
ORDER BY net_profit DESC;







-- 2. Festive Season vs. Regular Product Demand
-- The problem: During festive sales like Diwali (October–November), sudden spikes cause stockouts. The inventory team needs to know which products jump in demand during those months so they can stock up early.
-- How I thought through it: Originally I wanted to compare demand vs. warehouse supply, but our database only tracks customer orders, not current warehouse stock. 
-- Also, the events table tracks app clicks (page_view, add_to_cart) rather than calendar holidays, so I used MONTH(order_date) to separate Oct–Nov from the rest of the year.


WITH product_season_demand AS (
    SELECT 
        p.product_name,
        p.category,
        SUM(CASE WHEN MONTH(o.order_date) IN (10, 11) THEN oi.quantity ELSE 0 END) AS festive_units_oct_nov,
        SUM(CASE WHEN MONTH(o.order_date) NOT IN (10, 11) THEN oi.quantity ELSE 0 END) AS regular_months_units,
        SUM(oi.quantity) AS total_units_sold
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE o.status <> 'Cancelled'
    GROUP BY p.product_name, p.category
)
SELECT 
    product_name,
    category,
    festive_units_oct_nov,
    regular_months_units,
    total_units_sold,
    ROUND((festive_units_oct_nov / total_units_sold) * 100, 1) AS festive_share_pct
FROM product_season_demand
WHERE total_units_sold > 0
ORDER BY festive_units_oct_nov DESC
LIMIT 15;










-- 3. Payment Method Breakdown on High-Value Orders (₹5,000+) by City
-- The problem: Marketing wants to push instant digital payments (UPI) on big orders (₹5,000 and above) by offering cashback discounts in cities where customers still rely heavily on slower methods like Net Banking or Cash.
-- I pivoted the query to compare all payment methods side-by-side for orders over ₹5,000 in each city so we can spot where UPI share is lowest.



WITH big_orders AS (
    SELECT 
        c.city,
        p.order_id,
        p.amount,
        p.method
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN payments p ON o.order_id = p.order_id
    WHERE p.amount >= 5000
      AND o.status = 'Delivered'
)
SELECT 
    city,
    COUNT(order_id) AS high_value_orders,
    SUM(CASE WHEN method = 'UPI' THEN 1 ELSE 0 END) AS upi_orders,
    SUM(CASE WHEN method IN ('Credit Card', 'Debit Card') THEN 1 ELSE 0 END) AS card_orders,
    SUM(CASE WHEN method = 'Net Banking' THEN 1 ELSE 0 END) AS net_banking_orders,
    SUM(CASE WHEN method = 'Cash' THEN 1 ELSE 0 END) AS cash_orders,
    ROUND((SUM(CASE WHEN method = 'UPI' THEN 1 ELSE 0 END) / COUNT(order_id)) * 100, 1) AS upi_adoption_pct
FROM big_orders
GROUP BY city
ORDER BY upi_adoption_pct ASC;




-- 4. Products with the Highest Cancellation & Return Rates
-- The problem: Operations wants to flag products that are frequently cancelled or returned so they can check for bad quality, wrong product descriptions, or supplier issues.
-- How I thought through it: One mistake I caught early: if a product was only ordered 2 times and cancelled once, it shows up as a 50% cancellation rate at the top of the list, which is misleading.
--  Adding a WHERE total_orders >= 20 filter at the end keeps only products with enough order volume to matter.

WITH product_cancel_stats AS (
    SELECT 
        p.product_id,
        p.product_name,
        p.category,
        COUNT(DISTINCT o.order_id) AS total_orders,
        COUNT(DISTINCT CASE WHEN o.status IN ('Cancelled', 'Returned') THEN o.order_id END) AS failed_orders,
        ROUND(SUM(CASE WHEN o.status IN ('Cancelled', 'Returned') 
            THEN oi.quantity * p.price * (1 - oi.discount) ELSE 0 END), 2) AS lost_revenue
    FROM products p
    JOIN order_items oi ON p.product_id = oi.product_id
    JOIN orders o ON oi.order_id = o.order_id
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT 
    product_name,
    category,
    total_orders,
    failed_orders,
    ROUND((failed_orders / total_orders) * 100, 2) AS cancel_return_rate_pct,
    lost_revenue
FROM product_cancel_stats
WHERE total_orders >= 20
ORDER BY cancel_return_rate_pct DESC
LIMIT 10;




-- 5. Win-Back Target List: Inactive & Never-Ordered Customers
-- The problem: Many users create an account and never place an order, or buy once and disappear for months. The CRM team wants a clean list of these users so they can send a reactivation discount coupon.
-- How I thought through it: I had to use a LEFT JOIN here instead of a normal JOIN, because a normal JOIN automatically drops customers who have zero orders in the orders table. 
-- I compared last_order_date against the latest order date in our database (MAX(order_date)).

WITH customer_order_history AS (
    SELECT 
        c.customer_id,
        c.name,
        c.email,
        c.city,
        c.segment,
        c.signup_date,
        COUNT(o.order_id) AS valid_orders,
        MAX(o.order_date) AS last_order_date,
        DATEDIFF((SELECT MAX(order_date) FROM orders), MAX(o.order_date)) AS days_since_last_order
    FROM customers c
    LEFT JOIN orders o 
        ON c.customer_id = o.customer_id 
        AND o.status NOT IN ('Cancelled', 'Returned')
    GROUP BY c.customer_id, c.name, c.email, c.city, c.segment, c.signup_date
)
SELECT 
    customer_id,
    name,
    email,
    city,
    segment,
    valid_orders,
    last_order_date,
    COALESCE(days_since_last_order, DATEDIFF((SELECT MAX(order_date) FROM orders), signup_date)) AS days_inactive,
    CASE 
        WHEN valid_orders = 0 THEN 'Signed Up - Never Ordered'
        WHEN days_since_last_order >= 180 THEN 'Inactive (6+ Months)'
    END AS target_group
FROM customer_order_history
WHERE valid_orders = 0 
   OR days_since_last_order >= 180
ORDER BY valid_orders ASC, days_inactive DESC;




-- 6. Top 3 Best-Selling Products in Every Category
-- The problem: Instead of only promoting expensive gadgets on the app homepage, the merchandising team wants to know 
-- the top 3 revenue-generating products inside each category (Accessories, Audio, Peripherals, Storage, Wearables).

-- How I thought through it: A regular ORDER BY revenue DESC LIMIT 3 only gives the top 3 overall. To get the top 3 per category, 
-- I calculated each products revenue inside a CTE and used DENSE_RANK() OVER (PARTITION BY category ...) so each category gets its own 1, 2, 3 ranking.

WITH ranked_products AS (
    SELECT 
        p.category,
        p.product_name,
        SUM(oi.quantity) AS total_units_sold,
        ROUND(SUM(oi.quantity * p.price * (1 - oi.discount)), 2) AS total_revenue,
        DENSE_RANK() OVER (
            PARTITION BY p.category 
            ORDER BY SUM(oi.quantity * p.price * (1 - oi.discount)) DESC
        ) AS category_rank
    FROM products p
    JOIN order_items oi ON p.product_id = oi.product_id
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.status NOT IN ('Cancelled', 'Returned')
    GROUP BY p.category, p.product_name
)
SELECT 
    category,
    category_rank,
    product_name,
    total_units_sold,
    total_revenue
FROM ranked_products
WHERE category_rank <= 3
ORDER BY category, category_rank;







-- 7. App Checkout Funnel: Where Are Users Dropping Off?
-- The problem: Users browse products in the app, add items to their cart, start checkout, and purchase—but most leave midway. 
-- The product team wants to see how many users reach each stage so they can fix the biggest bottleneck.
--  Using COUNT(DISTINCT user_id) for each step gives the actual number of unique shoppers moving through the funnel.

WITH funnel_stages AS (
    SELECT 
        COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS step1_page_view,
        COUNT(DISTINCT CASE WHEN event_type = 'product_view' THEN user_id END) AS step2_product_view,
        COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN user_id END) AS step3_add_to_cart,
        COUNT(DISTINCT CASE WHEN event_type = 'checkout_start' THEN user_id END) AS step4_checkout_start,
        COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS step5_purchase
    FROM events
)
SELECT 
    step1_page_view,
    step2_product_view,
    step3_add_to_cart,
    step4_checkout_start,
    step5_purchase,
    ROUND((step3_add_to_cart / step2_product_view) * 100, 1) AS view_to_cart_pct,
    ROUND((step5_purchase / step4_checkout_start) * 100, 1) AS checkout_to_buy_pct,
    ROUND((step5_purchase / step1_page_view) * 100, 1) AS overall_conversion_pct
FROM funnel_stages;