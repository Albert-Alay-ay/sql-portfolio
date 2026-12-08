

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
  