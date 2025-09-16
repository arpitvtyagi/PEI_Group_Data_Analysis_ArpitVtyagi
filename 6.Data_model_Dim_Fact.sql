-- dim_customer table
create table pei.dim_customer(
    customer_key serial primary key,       -- surrogate pk
    customer_id int unique not null,       -- business key
    first_name varchar(50) not null,       -- cleaned
    last_name varchar(50) not null,        -- cleaned
    age int check (age >= 0 and age <= 110),
    age_group varchar(20) generated always as (
        case when age < 30 then 'age<30' else 'age>=30' end
    ) stored,
    country varchar(50) not null check (country in ('usa','uk','uae')),
    dq_flag varchar(20) default 'valid',    -- mark invalid rows if any remain
	effective_start_date date default current_date,       -- System generated
    effective_end_date date default null,                 -- Set on expiry
    is_current boolean default true
);

-- dim_product table
create table pei.dim_product(
    product_key serial primary key,        -- surrogate pk
    item varchar(100) not null unique,            -- standardized casing
	effective_start_date date default current_date,       -- System generated
    effective_end_date date default null,                 -- Set on expiry
    is_current boolean default true
);

-- fact_orders table
create table pei.fact_orders(
    order_key serial primary key,
    order_id int not null,
    customer_key int not null references pei.dim_customer(customer_key),
    product_key int not null references pei.dim_product(product_key),
    transaction_count int default 1 check (transaction_count >= 1),
    quantity int default 1 check (quantity >= 1), -- 1 row = 1 qty (unless qty added later)
    amount numeric(10,2) check (amount > 0),     -- no zero/negative
    dq_flag varchar(20) default 'valid'         -- duplicates flagged
);



-- fact_shippping table
create table pei.fact_shipping (
    shipping_key serial primary key,
    shipping_id int not null,
    customer_key int not null references pei.dim_customer(customer_key),
    status varchar(20) not null check (status in ('pending','delivered')),
    dq_flag varchar(20) default 'valid'
);


-- my indexs woulld be on customer_key and product_key in fact_orders table - it will help me for the reporting
-- index will be on customer_key in fact_shipping table.
-- for country related aggregation: index will be on country in dim_customer
-- for age_group related aggregation: index will be on age_group in dim_customer