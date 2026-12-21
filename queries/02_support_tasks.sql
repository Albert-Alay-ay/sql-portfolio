

--01  delete duplicates


--find users with duplicate emails

with find_dup as (select sc.email, count(*) over( partition by sc.email) as dup
from stg_customers sc) select FD.* from find_dup as fd
where  fd.dup > 1;


--find the details  of the duplicated users

with find_dup as 
(select rank() over(partition by sc.email order by sc.customer_id, sc.created_at asc ) as rank, count(*) over( partition by sc.email) as dup, 
sc.customer_id , sc.first_name, sc.last_name, sc.email, sc.date_of_birth, sc.created_at
from stg_customers sc) 
select  fd.* 
from find_dup as fd
where fd.dup > 1
--and fd.rank > 1
;


-- delete duplicates
with del_dup as 
(select rank() over(partition by sc.email order by sc.customer_id, sc.created_at asc ) as rank, count(*) over( partition by sc.email) as dup, 
sc.customer_id , sc.first_name, sc.last_name, sc.email, sc.date_of_birth, sc.created_at
from stg_customers sc) 
delete 
--select * 
from stg_customers where customer_id in 
( select dd.customer_id from del_dup as dd
where dd.dup > 1 and dd.rank > 1);


-- 02 invalid order status


select distinct order_status from stg_orders so;

select order_status from stg_orders so where order_status not in ( 'Delivered', 'Shipped', 'Processing', 'Cancelled', 'Pending', 'Refunded');

select count(*), so.order_status from stg_orders so 
where order_status not in ( 'Delivered', 'Shipped', 'Processing', 
-- 'Cancelled', 
--'Pending', since no invalid status is present, we are using Pending and cancelled as a sample 
'Refunded' 
)
group by so.order_status;

update stg_orders set order_status = CASE 
WHEN LOWER(order_status) IN ('deliver', 'delivered' --ETC) THEN 'Delivered'
WHEN LOWER(order_status) IN ('ship', 'shipped' --ETC) THEN 'Shipped'
WHEN LOWER(order_status) IN ('in process', 'processing', 'process' --ETC) THEN 'Processing'
WHEN LOWER(order_status) IN ('cancel', 'cancelled' --ETC) THEN 'Cancelled'
WHEN LOWER(order_status) IN ('pending' --ETC) THEN 'Pending'
WHEN LOWER(order_status) IN ('refund', 'refunded' --ETC) THEN 'Refunded'
ELSE 'Cancelled' END AS order_status
where order_id in (
    select order_id from stg_orders so where order_status not in ( 'Delivered', 'Shipped', 'Processing', 'Cancelled', 'Pending', 'Refunded');
)


