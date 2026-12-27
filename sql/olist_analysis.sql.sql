--按月订单排行
SELECT 
     strftime('%Y-%m', order_purchase_timestamp) AS month,
	 Count(*) AS num_order
From orders
Group by month
ORDER by month;
--客户城市分布
SELECT
     customer_city,
	 Count(*) AS customer_count
From customers
Group by customer_city
Order by customer_count DESC;
--一共多少订单
SELECT 
	  Count(*) AS total_orders
From orders;
-- 订单几种状态
SELECT order_status,
     Count (*) AS total_status
From orders
Group by order_status
Order by total_status DESC;
--订单有多少张被取消了
SELECT
      Count(*) AS order_canceled
From orders
WHERE order_status = 'canceled';

--客户最多的前5个州
SELECT customer_state,
      Count(DISTINCT customer_unique_id) AS customer_count
From customers
Group by customer_state
Order by customer_count DESC
Limit 5;

--客户最常用哪种付款方式？每种方式平均每笔付多少钱？
SELECT payment_type,
       Count(*) AS num_payments,
	   ROUND(AVG(payment_value), 2) AS avg_payment
From order_payments
Group by payment_type
Order by num_payments DESC;

--每个月的销售额是多少？
SELECT
	  strftime('%Y-%m', order_purchase_timestamp) AS month,
      sum(payment_value)AS totalvalue_by_month
From order_payments
JOIN orders
     ON orders.order_id = order_payments.order_id
where orders.order_status Not IN ('canceled','unavailable')
Group by month
Order by month;

--2-2. 哪个商品品类收入最高？
SELECT
      product_category_name_english,SUM(price) AS revenue
From order_items
Join products
     on order_items.product_id = products.product_id
Join product_category_name_translation
     on product_category_name_translation.product_category_name = products.product_category_name
Group by product_category_name_english
Order by revenue DESC
LIMIT 10;

--2-3. 配送天数越长，评分越低吗？
--加上没送到的review
SELECT review_score, Round(Avg(julianday(order_delivered_customer_date) - julianday(order_purchase_timestamp)),2) AS Deliver_days,
       Count(review_score) AS num_reviews
From order_reviews
Join orders
     on order_reviews.order_id = orders.order_id
Group by review_score;

--除去没送到的review
SELECT review_score, Round(Avg(julianday(order_delivered_customer_date) - julianday(order_purchase_timestamp)),2) AS Deliver_days,
       Count(review_score) AS num_reviews
From order_reviews
Join orders
     on order_reviews.order_id = orders.order_id
	 where order_delivered_customer_date is not NULL
Group by review_score;

--3-1. 新客户 vs 复购客户，各贡献多少收入？**********************难*********************************************************************
WITH customer_summary AS 
(SELECT customer_unique_id, Sum(payment_value) AS total_spent, Count(DISTINCT(orders.order_id)) AS num_orders
From customers
Join orders
     on customers.customer_id= orders.customer_id
Join order_payments
     on order_payments.order_id = orders.order_id
Group by customer_unique_id)
SELECT 
      Case WHEN num_orders = 1 THEN 'New' ELSE 'Repeat' END customer_type,
	       Count(*) AS num_customers,sum(total_spent) AS revenue
From customer_summary
Group by customer_type;

--子查询******************************************************************************************************888
SELECT 
      Case WHEN num_orders = 1 THEN 'New' ELSE 'Repeat' END customer_type,
	       Count(*) AS num_customers,sum(total_spent) AS revenue
From(
SELECT customer_unique_id, Sum(payment_value) AS total_spent, Count(DISTINCT(orders.order_id)) AS num_orders
From customers
Join orders
     on customers.customer_id= orders.customer_id
Join order_payments
     on order_payments.order_id = orders.order_id
Group by customer_unique_id) AS customer_summary
Group by customer_type;


--3-2. 迟到的订单比准时的平均低几分？
WITH Review_score_VS_Delivery_delay AS
(SELECT review_score,Round(julianday(order_delivered_customer_date) - julianday(order_estimated_delivery_date)) AS delay_delivery
From orders
Join order_reviews
     on orders.order_id = order_reviews.order_id
	 where order_delivered_customer_date IS NOT NULL)
SELECT 
     CASE WHEN delay_delivery > 0 THEN 'DELAY' ELSE 'ON TIME' END delivery_type,
	           Avg(review_score) AS Avg_review_score
From Review_score_VS_Delivery_delay
Group by delivery_type;
	 
--找出比平均价格贵的商品
SELECT
      product_id, price
From order_items
     where price > (SELECT avg(price) From order_items);
	 
--条件汇总：SUM(CASE WHEN ...)迟到订单数、准时订单数、迟到率（%）
SELECT
      Count(*) AS total_orders,
	  SUM(CASE WHEN(julianday(order_delivered_customer_date) - julianday(order_estimated_delivery_date)) > 0  THEN 1 ELSE 0 END) AS delayed_orders,
	  SUM(CASE WHEN(julianday(order_delivered_customer_date) - julianday(order_estimated_delivery_date)) <= 0  THEN 1 ELSE 0 END) AS ontime_orders,
      Round(
	  SUM(CASE WHEN(julianday(order_delivered_customer_date) - julianday(order_estimated_delivery_date)) > 0 THEN 1 ELSE 0 END)
	  *100.0/ count(*),2) AS delay_rate
From orders
     where order_delivered_customer_date IS NOT NULL;
--2
WITH delivery AS (
    SELECT
        julianday(order_delivered_customer_date)
          - julianday(order_estimated_delivery_date) AS delay_days
    FROM orders
    WHERE order_delivered_customer_date IS NOT NULL
)
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN delay_days > 0  THEN 1 ELSE 0 END) AS delayed_orders,
    SUM(CASE WHEN delay_days <= 0 THEN 1 ELSE 0 END) AS ontime_orders,
    ROUND(SUM(CASE WHEN delay_days > 0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS delay_rate
FROM delivery;

--HAVING：筛选分组后的结果:练习： 找出订单数超过 1000 的州；
SELECT c.customer_state,count(*) AS num_orders
From orders o
Join customers c
     on o.customer_id = c.customer_id
Group by customer_state
	 having count(*) > 1000
ORDER by num_orders DESC;

--② 平均评分低于 3.5 的商品品类
SELECT Round(avg(r.review_score),2) AS Avg_score,p.product_category_name
From order_reviews r
Join order_items i
     on r.order_id = i.order_id
Join products p
    on i.product_id = p.product_id
where product_category_name is not null
Group by product_category_name
      having avg(review_score) < 3.5;

--4. LEFT JOIN + IS NULL：找"没有的" 练习： 哪些订单没有评价
SELECT orders.order_id, orders.order_status
FROM orders
LEFT JOIN order_reviews
    ON orders.order_id = order_reviews.order_id
WHERE orders.order_status = 'delivered'
  AND order_reviews.order_id IS NULL;

--有没有商品从来没卖出去过？
SELECT p.product_id,p.product_category_name
From products p
LEFT Join order_items i
     on p.product_id = i.product_id
WHERE i.order_id is NULL;

SELECT COUNT(*) FROM products;
SELECT COUNT(DISTINCT product_id) FROM order_items;

--5. COALESCE：处理空值,--2-2. 哪个商品品类收入最高？
--5. COALESCE：处理空值 把 NULL 换成别的值，比如 COALESCE(product_category_name_english, 'unknown')。
--练习： 2-2 里，有些商品没有品类名或没有英文翻译，它们被 JOIN 丢掉了。改成 LEFT JOIN + COALESCE，看看这部分收入有多少。
SELECT COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown') AS category,
       ROUND(SUM(oi.price), 2) AS revenue
FROM order_items oi
LEFT JOIN products p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
GROUP BY category
ORDER BY revenue DESC;

--4-3. SUM() OVER：累计求和 :每个月旁边写上"从第一个月到这个月，一共卖了多少"。
With Month_sales AS
(Select strftime('%Y-%m',order_purchase_timestamp)AS month,
       sum(payment_value)AS revenue
From orders
Join order_payments
     on orders.order_id = order_payments.order_id
Group by month)	 
SELECT month, revenue, 
      sum(revenue)over(order by month) AS cumulative_revenue
From Month_sales
Order by month;

--4-1. LAG：拿到上一行的值 → 算环比增长:在每个月旁边，放上上个月的销售额，这样就能相减、相除。
--LAG(revenue) OVER (ORDER BY month) AS prev_revenue
With Month_sales AS
(SELECT strftime('%Y-%m',order_purchase_timestamp) AS month,
       sum(payment_value) AS revenue
From orders
Join order_payments
     on orders.order_id = order_payments.order_id
Group by month)
WITH Rank AS
SELECT month, revenue,
       Round((revenue - LAG(revenue) OVER(ORDER BY month))*100.0/ LAG(revenue) OVER(ORDER BY month),2) AS Growth_Rate
From Month_sales
ORDER BY Month;

--4-2. ROW_NUMBER / RANK：排名 → 每个品类前 3 名. 在每个商品旁边写上"它在自己品类里排第几"，然后只留 1、2、3 名。
--ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category 难******************************************************************************
WITH product_sales AS(
SELECT order_items.product_id AS items,product_category_name_english AS category,SUM(price) AS revenue
From order_items
Join products
    on order_items.product_id= products.product_id
Join product_category_name_translation
    on products.product_category_name = product_category_name_translation.product_category_name
Group by items),
Ranked AS(
SELECT items,category,revenue,
        ROW_NUMBER() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category
from product_sales)
SELECT *
From Ranked
     where rank_in_category <= 3
Order by category,rank_in_category;
--**************************************************************************************************************************************************************
--4.4cohort每一批新客户里，有多少人在首购后 6 个月内买了第二次
WITH timetable AS(
Select customer_unique_id,strftime('%Y-%m-%d',order_purchase_timestamp)AS purchase_date
From orders
Join customers
    on orders.customer_id = customers.customer_id
	where order_status Not IN ('canceled','unavailable')),
first_purchase AS(
Select Min(purchase_date)AS first_date,strftime('%Y-%m',Min(purchase_date))AS first_month,customer_unique_id
From timetable
Group by customer_unique_id),
Flag AS(
SELECT julianday(purchase_date)-julianday(first_date)AS time_gap,first_month,timetable.customer_unique_id     
From timetable
Join first_purchase
     on timetable.customer_unique_id = first_purchase.customer_unique_id),
personal_flag AS(
SELECT
      MAX(CASE WHEN time_gap >0 AND time_gap <= 180 THEN 1 ELSE 0 END) AS repeat_180,
	  customer_unique_id,first_month
From Flag
group by customer_unique_id,first_month)
SELECT COUNT(*)AS num_customer,SUM(repeat_180)AS repeat_customer,Round(SUM(repeat_180)*100.0/COUNT(*),2)AS cohort_rate_180,first_month
From personal_flag
Group by first_month
Order by first_month;



