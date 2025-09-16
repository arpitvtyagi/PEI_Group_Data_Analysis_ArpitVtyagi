-- SCD-2 addition for customer table
alter table pei.dim_customer
add column effective_start_date date not null default current_date,
add column effective_end_date date,
add column is_current boolean default true;

-- SCD-2 addition for product table
alter table pei.dim_product
add column effective_start_date date not null default current_date,
add column effective_end_date date,
add column is_current boolean default true;
