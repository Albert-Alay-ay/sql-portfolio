


with RevQty6mo as (
	with maxorderdate as (
		select MAX(order_date) as mval from stg_orders
	)
	select sc.category_name, SUM(soi.line_total) as total_amt, SUM(soi.quantity) as total_units_sold
	from maxorderdate, stg_order_items soi
	join stg_products sp on sp.product_id = soi.product_id 
	join stg_categories sc  on sc.category_id  = sp.category_id 
	join stg_payments sp2 on sp2.order_id = soi.order_id 
	join stg_orders so  on so.order_id = soi.order_id
	where lower(sp2.payment_status) = 'completed'
	and so.order_date >= (maxorderdate.mval - INTERVAL '12 months')
	group by sc.category_name
	order by SUM(soi.quantity) desc
)
select * from RevQty6mo
where total_amt > 10000;


----------------------------------------------------------------------------------

with total_perCX_perMO as (
select cx.customer_id, CONCAT(CONCAT(cx.last_name, ', '), cx.first_name) as cx_name,  DATE_TRUNC('month', order_date) AS months, o.total_amount as month_total
from stg_customers as cx
join stg_orders	 as o on o.customer_id = cx.customer_id
join stg_payments as sp on sp.order_id = o.order_id
where EXTRACT("YEAR" from O.ORDER_DATE) = '2024'
and LOWER(SP.PAYMENT_STATUS) = 'completed'
group by months, cx.customer_id, o.total_amount
order by months, month_total desc)
select cx_name,  months,  month_total 
from total_perCX_perMO t1 
where (
	select COUNT(*) 
	from total_perCX_perMO t2
	where t2.months = t1.months 
	and (t2.month_total > t1.month_total or (t2.month_total = t1.month_total and t2.cx_name = t1.cx_name))
) < 4;


-------------------------------------------------------------------------------------


with products_in_orders as (
	select distinct product_id 
	from stg_order_items soi
)select sp.product_name, sc.category_name, sp.brand 
from stg_products sp
join stg_categories sc on sc.category_id = sp.category_id
where sp.product_id not in (
	select product_id from products_in_orders
)

--------------------------------------------------------------------------------------



with OrdersPerCX as (select concat(concat(sc.first_name, ' '),  sc.last_name) as cxname, MIN(so.order_date) as first_order_date, 
MAX(so.order_date) as last_order_date,  count(*) as total_orders
from stg_customers sc 
join stg_orders so on sc.customer_id = so.customer_id 
group by sc.customer_id) 
select cxname, total_orders, age(last_order_date, first_order_date) as cx_patronage
from OrdersPerCX  where total_orders > 3
order by total_orders desc;



___________________________________________________________________________________


with CxLatestOrders as (select ROW_NUMBER() OVER (PARTITION BY so.customer_id ORDER BY so.order_date DESC) AS rn, so.customer_id, so.order_id, so.order_date, so.total_amount
from stg_orders so
order by so.customer_id) select clo.customer_id, clo.order_id, clo.order_date, clo.total_amount  from CxLatestOrders clo
where rn = 1
order by clo.customer_id, clo.order_date desc;


___________________________________________________________________________________


with products_total as (select c.category_name, p.product_name, sum(oi.line_total) as total_revenue
FROM stg_order_items oi
JOIN stg_products   p ON oi.product_id = p.product_id
JOIN stg_categories c ON p.category_id = c.category_id
group by c.category_name, p.product_id 
order by c.category_name, p.product_name asc) select pt.category_name, pt.product_name, pt.total_revenue, 
RANK() OVER(partition by pt.category_name  order by PT.TOTAL_REVENUE desc) as RANKING
from products_total as pt
order by pt.category_name, pt.total_revenue desc;


______________________________________________________________________________________


with monthly_rev as (select
EXTRACT(YEAR  FROM so.order_date) AS year,
EXTRACT(MONTH FROM so.order_date) AS month,
SUM(so.total_amount) as REVENUE
FROM stg_orders so
WHERE 
EXTRACT(YEAR FROM so.order_date) IN (2023, 2024)
AND so.order_status != 'Cancelled'
group by year, month) select 
mr.year, mr.month, mr.revenue, mr.revenue - LAG(mr.revenue) over (order by mr.year, mr.month) as monthly_change, 
ROUND( ((mr.revenue - LAG(mr.revenue) over (order by mr.year, mr.month)) / LAG(mr.revenue) over (order by mr.year, mr.month)) * 100, 2) as change_percentage
from monthly_rev as mr;



________________________________________________________________________________________



with daily_sales as (select
cast (so.order_date as DATE) as cal_day,
SUM(so.total_amount) as daily_rev
FROM stg_orders so
WHERE 
EXTRACT(YEAR FROM so.order_date) = '2024'
AND so.order_status != 'Cancelled'
group by cast (so.order_date as DATE)
order by cast (so.order_date as DATE) asc) 
select ds.cal_day, ds.daily_rev,
sum(ds.daily_rev) over (ORDER BY ds.cal_day
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
) AS running_total
from daily_sales as ds;


___________________________________________________________________________________

select so.*, count(*) over(partition by customer_id) as customers_total_orders from stg_orders so