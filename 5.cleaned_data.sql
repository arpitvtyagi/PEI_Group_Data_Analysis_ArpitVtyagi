-- cleaned customer data:
-- apply transformations on whatever problems we identified and store data into pei.clean_customers.

create table pei.clean_customers as
select 
    customer_id,
    -- remove invalid chars from first and last name
    regexp_replace(first, '[^A-Za-z'' ]', '', 'g') as first_name,
    regexp_replace(last, '[^A-Za-z'' ]', '', 'g') as last_name,
    case 
        when age < 0 or age > 110 then null
        else age
    end as clean_age,
    lower(trim(country)) as country,
    -- dq flag to know what is the problem and which columns has it!
    case
        when first ~ '[^A-Za-z'' ]' or last ~ '[^A-Za-z'' ]' then 'invalid_name'
        when age < 0 or age > 110 then 'invalid_age'
        when lower(country) not in ('usa','uk','uae') then 'invalid_country'
        else 'valid'
    end as dq_flag
from pei.customers;

--select * from pei.clean_customers;


-- cleaned orders data:
-- apply transformations on the problems identified and store data into pei.clean_orders.

create table pei.clean_orders as
select distinct
    order_id,
    lower(trim(item)) as item, -- standardize casing
	customer_id,
    amount,
    -- dq flag for duplicate
	-- if not needed by business can be removed:
    case
        when amount <= 0 then 'invalid_amount'
        when count(*) over (partition by customer_id, lower(item), amount) > 1 
             then 'duplicate'
        else 'valid'
    end as dq_flag
from pei.orders;


--select * from pei.clean_orders;

--cleaned shipping table:
-- apply transformations on the problems identified and store data into pei.clean_shipping.

create table pei.clean_shipping as
select distinct
    shipping_id,
    lower(trim(status)) as status,
	customer_id,    
    -- dq flag
	-- if not needed by business then can be removed
    case
        when lower(status) not in ('pending','delivered') 
             then 'invalid_status'
        when count(*) over (partition by customer_id, lower(status)) > 1 
             then 'duplicate'
        else 'valid'
    end as dq_flag
from pei.shipping;

--select * from pei.clean_shipping order by customer_id, status asc;
