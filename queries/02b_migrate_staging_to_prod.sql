-- 1. Categories (no FK dependencies)
select count(*) from stg_categories sc;
select count(*) from categories;

INSERT INTO categories (
    category_id, category_name, parent_category_id,
    description, is_active, created_at
)
SELECT
    category_id, category_name, 
    NULLIF(TRIM(parent_category_id), '') , --this is for THE PARENT CATEGORY THEMSELVES
    description, is_active, created_at
FROM stg_categories;

-- 2. Customers (no FK dependencies)
INSERT INTO customers (
    customer_id, first_name, last_name, email, phone,
    date_of_birth, gender, address_line_1, address_line_2,
    city, state, postcode, country, customer_segment,
    loyalty_tier, acquisition_channel, is_active,
    created_at, updated_at
)
SELECT
    customer_id, first_name, last_name, email, phone,
    date_of_birth, gender, address_line_1, address_line_2,
    city, state, postcode, country, customer_segment,
    loyalty_tier, acquisition_channel, is_active,
    created_at, updated_at
FROM stg_customers;


-- 3. Products (FK: category_id → categories)

select * from stg_products sp where SKU = 'SKU-000636'; --ERROR IN INSERTING
select distinct SKU from stg_products sp order by SKU ASC;
select COUNT(distinct SKU) from stg_products sp;
select COUNT(SKU) from stg_products sp;

-- Return only SKU NOT UNIQUE
SELECT * FROM stg_products sp 
WHERE SKU IN (
  SELECT SKU FROM stg_products sp2 
  GROUP BY SKU
  HAVING COUNT(*) > 1
)order by SKU DESC;   

---PLACEHOLDER



