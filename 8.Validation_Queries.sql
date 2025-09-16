-- validation queries ( post insert )
-- validate row count/referential integrity etc.

select 'Customer Count From DIM' as validation, count(*) as result from pei.dim_customer
union all
select 'Customer Count From Clean Customer' , count(customer_id) from pei.clean_customers
union all
select 'Product Count From DIM', count(*) from pei.dim_product
union all
select 'Product Count From Clean Orders', count(distinct item) from pei.clean_orders
union all
select 'Fact Orders Count', count(*) from pei.fact_orders
union all
select 'Clean Orders Count', count(*) from pei.clean_orders
union all
select 'Fact Shipping Count', count(*) from pei.fact_shipping
union all
select 'Clean Shipping Count', count(*) from pei.clean_shipping
union all
select 'Missing Customers(Fact Orders)', count(*) 
from pei.fact_orders fo
left join pei.dim_customer dc on fo.customer_key = dc.customer_key
where dc.customer_key is null
union all
select 'Missing Customers(Fact Shipping)', count(*) 
from pei.fact_shipping fs
left join pei.dim_customer dc on fs.customer_key = dc.customer_key
where dc.customer_key is null
union all
select 'Missing Products(Fact Orders)', count(*) 
from pei.fact_orders fo
left join pei.dim_product dc on fo.product_key = dc.product_key
where dc.product_key is null;

