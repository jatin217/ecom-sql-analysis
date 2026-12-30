# E-Commerce Business Analysis: Excel + SQL + Power BI

Seven real-world business questions, answered with MySQL and summarised in a Power BI dashboard.

![Dashboard](dashboard<img width="1085" height="800" alt="dashboard" src="https://github.com/user-attachments/assets/3ffb6daa-2d35-47fd-beb7-b0fa68b39d48" />
.png)

## Dashboard Pages

### Page 2
![power bi page 2](dashboard_page_2.png)

### Page 3
![power bi page 3](dashboard_page_3.png)

### Page 4
![power bi page 4](dashboard_page_4.png)
## About

I wrote the questions a business team would actually ask, then answered each one with SQL on a multi-table e-commerce dataset, and built a dashboard from the same data.

## Dataset

Relational data across 9 tables, included in the [`data/`](data/) folder. Size: 308 customers, 973 orders, 58 products, 5 categories (Accessories, Audio, Peripherals, Storage, Wearables).

| Table | What it holds | Key columns |
|---|---|---|
| `customers` | Customer profiles | customer_id, name, email, city, segment, signup_date |
| `orders` | One row per order | order_id, customer_id, order_date, status, channel |
| `order_items` | Products inside each order | order_id, product_id, quantity, discount |
| `products` | Product catalogue | product_id, product_name, category, price, cost |
| `payments` | Payment per order | order_id, amount, method, payment_date |
| `events` | App activity | user_id, event_type, event_time |
| `logins` | Login history | user_id, login_date |
| `employee`, `departments` | Internal staff data | emp_id, dept_id, salary |

**How tables connect:** `customers` → `orders` → `order_items` ← `products`, and `orders` → `payments`.

## Business Questions

| # | Question | Asked by | SQL used |
|---|---|---|---|
| 1 | Which cities bring in real profit, not just high sales? | Marketing | CTE, 4-table join, profit margin |
| 2 | Which products spike in demand during Diwali (Oct–Nov)? | Inventory | `CASE WHEN`, `MONTH()` |
| 3 | In which cities do customers avoid UPI on ₹5,000+ orders? | Marketing | Conditional aggregation |
| 4 | Which products have the highest cancellation and return rates? | Operations | CTE, rate calculation, volume filter |
| 5 | Which customers never ordered or went inactive for 6+ months? | CRM | `LEFT JOIN`, `DATEDIFF`, `COALESCE` |
| 6 | What are the top 3 products in each category? | Merchandising | `DENSE_RANK() OVER (PARTITION BY ...)` |
| 7 | Where do users drop off in the checkout funnel? | Product | `COUNT(DISTINCT CASE WHEN ...)` |

All queries are in [`q_com_sql.sql`](q_com_sql.sql), each with the problem and my reasoning in comments.

## Decisions Worth Noting

- **Clean numbers:** Cancelled and returned orders are excluded from revenue and profit, so results aren't inflated.
- **Fair rates:** Return rates only include products with 20+ orders. Without that filter, a product with 2 orders and 1 cancellation shows a misleading 50%.
- **No lost customers:** The win-back list uses a `LEFT JOIN`, because a normal join would drop customers who never placed an order.
- **Top N per group:** `LIMIT 3` only gives the overall top 3, so I used `DENSE_RANK()` with `PARTITION BY category`.
- **Data limits:** There is no warehouse stock table, so festive demand is measured from order history rather than stock levels.

## Dashboard

Built in Power BI on the same data:

- KPI cards: customers, orders, products, total revenue
- Orders by category (bar chart)
- Orders by status: delivered, shipped, returned (donut chart)
- Orders per month (line chart)

## Methodology & Tools
"I used AI as a study for this project. Whenever I got stuck on a tricky SQL function or needed help brainstorming how to structure my analysis, I used it to explain concepts or debug errors. It really helped me understand the logic better, while the actual coding and final dashboard were put together by me.

MySQL · Power BI (DAX)

## Files

```
├── data/           # dataset files
├── q_com_sql.sql   # 7 business queries
├── dashboard.pbix  # Power BI file
├── dashboard.png   # screenshot
└── README.md
```
