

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


-- 03 DISCREPANCIES IN ORDER TOTAL AND PAYMENT

select sc.customer_id, so.order_date, so.subtotal_amount as order_subtotal, 
so.tax_amount as order_tax, so.shipping_amount as order_shipment_amount,
so.total_amount as order_total_amount, sp.amount as payment_amount, sp.payment_status, sp.payment_date
from stg_orders so 
join stg_customers sc on sc.customer_id  = so.customer_id 
join stg_payments sp  on sp.order_id  = so.order_id 
where so.total_amount != sp.amount;

select count(*)
from stg_orders so 
join stg_payments sp  on sp.order_id  = so.order_id 
where so.total_amount != sp.amount;

with opd as (
	select so.order_id, so.subtotal_amount as order_subtotal, so.total_amount as order_total_amount, sp.amount as payment_amount, ABS(so.total_amount -sp.amount) as pda -- payment_discrepancy_amount
from stg_orders so 
join stg_payments sp  on sp.order_id  = so.order_id 
where so.total_amount != sp.amount
)select order_id, order_total_amount, payment_amount, pda as discrepancy from opd order by pda desc;



-- 04 DELETE INVALID REVIEWS



select * from stg_reviews sr  
where rating > 5 or rating = 0  or rating is null;

 
delete FROM stg_reviews
WHERE rating IS NULL OR rating < 1 OR rating > 5;

-- 05 PRODUCTS WITH NO INVENTORY RECORD 


select * from stg_products sp  
where sp.product_id  not in (select distinct si.product_id  from stg_inventory si );

select count(sp.product_id ) from stg_products sp  
where sp.product_id  not in (select distinct si.product_id  from stg_inventory si );

select sp.product_name, sc.category_name  from stg_products sp
join stg_categories sc  on sc.category_id  = sp.category_id 
where sp.product_id  not in (select distinct si.product_id  from stg_inventory si );

INSERT INTO stg_inventory (
    inventory_id, product_id, warehouse_code,
    quantity_on_hand, quantity_reserved, quantity_available,
    reorder_point, reorder_quantity, last_restocked_at, updated_at
)
SELECT
    'INV-' || p.product_id,
    p.product_id,
    'WH-DEFAULT',
    0, 0, 0,
    10, 50,
    NULL,
    CURRENT_TIMESTAMP
FROM stg_products p
WHERE NOT EXISTS (
    SELECT 1 FROM stg_inventory i WHERE i.product_id = p.product_id
);

----------------------------------------------------------------------

