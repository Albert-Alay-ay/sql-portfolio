

--find users with duplicate emails

with find_dup as (select sc.email, count(*) over( partition by sc.email) as dup
from stg_customers sc) select FD.* from find_dup as fd
where  fd.dup > 1;


--find the details  of the duplicated users

with find_dup as 
(select rank() over(partition by sc.email order by sc.customer_id asc ) as rank, count(*) over( partition by sc.email) as dup, 
sc.customer_id , sc.first_name, sc.last_name, sc.email, sc.date_of_birth, sc.created_at
from stg_customers sc) 
select  fd.* 
from find_dup as fd
where fd.dup > 1;


-- delete duplicates
  select * from stg_categories sc ;
select * from stg_products sp ;
select * from stg_order_items soi ;
select * from stg_payments sp ;
select * from stg_orders;
select * from stg_customers sc; 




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