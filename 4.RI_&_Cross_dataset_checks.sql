/*
Referential Integrith Checks and,
Cross-Dataset completeness, consistency, accuracy checks:
*/
select

	-- orders with missing customers:
	-- this will confirm whether our dimension tabe for customer is fine or not!
	(select count(*)
	from pei.orders o
	left join pei.customers c on o.customer_id = c.customer_id
	where c.customer_id is null) as cnt_orders_with_no_cust,
	
	-- shipping with missing customers:
	-- this will confirm whether our dimension tabe for customer is fine or not!
	(select count(*)
	from pei.shipping s
	left join pei.customers c on s.customer_id = c.customer_id
	where c.customer_id is null) as cnt_ships_with_no_cust,
	
    -- customers with no orders associated with them:
    (select count(*)
     from pei.customers c 
     left join pei.orders o on c.customer_id = o.customer_id 
     where o.customer_id is null) as cnt_cust_no_orders,

    -- customers with no shipping associated with them:
    (select count(*) 
     from pei.customers c 
     left join pei.shipping s on c.customer_id = s.customer_id 
     where s.customer_id is null) as cnt_cust_no_ships,

    -- customers who have orders in place but no shipments as of now:
    (select count(distinct c.customer_id) 
     from pei.customers c
     left join pei.orders o on c.customer_id = o.customer_id
     left join pei.shipping s on c.customer_id = s.customer_id
     where o.customer_id is not null and s.customer_id is null) as cnt_cust_with_orders_no_ships,

    -- customers who have shipments in place but no orders associated with them.
	-- this is strange which clearly signifies that these datasets are not the complete ones rather a part of a big dataset.
	-- order table is incomplete and data of orders table will be present at somewhere else else this case is not possible.
	-- ex: cust_id 219 ( nathan graham) has 3 shipements with him but no order info available for all 3 shipment_ids so which is doubtful.
    (select count(distinct c.customer_id) 
     from pei.customers c
     left join pei.orders o on c.customer_id = o.customer_id
     left join pei.shipping s on c.customer_id = s.customer_id
     where s.customer_id is not null and o.customer_id is null) as cnt_cust_with_ships_no_orders,

    -- customers who have both an order and an shipment associated with them:
    (select count(distinct c.customer_id) 
     from pei.customers c
     join pei.orders o on c.customer_id = o.customer_id
     join pei.shipping s on c.customer_id = s.customer_id) as cnt_cust_with_both,

    -- customers with no orders and no shipment:
    (select count(*) 
     from pei.customers c
     left join pei.orders o on c.customer_id = o.customer_id
     left join pei.shipping s on c.customer_id = s.customer_id
     where o.customer_id is null and s.customer_id is null) as cnt_dormant_cust,

    -- items sold with multiple prices
    (select count(*) 
     from (select item 
           from pei.orders 
           group by item 
           having count(distinct amount) > 1) pei_item) as cnt_item_with_multiple_prices;

-- Result
-- customers which exist in orders dataset but not in customer = 0
-- customers which exist in shipping dataset but not in customer = 0
-- distinct customers with no order = 90
-- distinct customers with no shipping = 96
-- distinct customers who have orders in place but no shipments as of now = 61 
-- distinct customers who have shipments in place but no orders associated with them = 55 
-- distinct customers who have both an order and an shipment associated = 99 
-- distinct customers with no orders and no shipment = 35 
-- item sold with multiple prices = 1 

