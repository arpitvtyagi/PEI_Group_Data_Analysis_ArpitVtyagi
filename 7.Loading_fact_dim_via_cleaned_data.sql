-- loading dim_customer table from cleaned dataset:
--select * from pei.dim_customer;
insert into pei.dim_customer (customer_id, first_name, last_name, age, country, dq_flag)
select distinct
    customer_id,
    first_name,
    last_name,
    clean_age,    -- use cleaned age
    country,
    dq_flag
from pei.clean_customers;

-- loading dim_product table from cleaned dataset:
-- select * from pei.dim_product
insert into pei.dim_product(item)
select distinct lower(trim(item))
from pei.clean_orders;

-- load fact_orders;
insert into pei.fact_orders (order_id, customer_key, product_key, transaction_count, quantity, amount, dq_flag)
select
    o.order_id,
    c.customer_key,
    p.product_key,
    1 as transaction_count,      -- default 1 row = 1 transaction
    1 as quantity,               -- default quantity = 1 (no qty column in source)
    o.amount,
    o.dq_flag
from pei.clean_orders o
join pei.dim_customer c on o.customer_id = c.customer_id
join pei.dim_product p on o.item = p.item;

-- load fact_shipping;
insert into pei.fact_shipping (shipping_id, customer_key, status, dq_flag)
select
    s.shipping_id,
    c.customer_key,
    s.status,
    s.dq_flag
from pei.clean_shipping s
join pei.dim_customer c on s.customer_id = c.customer_id;

select * from pei.fact_shipping
select * from pei.fact_orders
select * from pei.dim_customer
select * from pei.dim_product

