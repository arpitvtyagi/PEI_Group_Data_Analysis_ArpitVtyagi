select 
    count(*) as total_orders,
-- ## completeness checks start ##

    -- (column 1:)order_id checks
	-- ideally count of total orders = count of non-null orders ids; if not then problem has been identified.
    sum(case when order_id is null then 1 else 0 end) as cnt_null_order_ids,
    sum(case when order_id is not null then 1 else 0 end) as cnt_nonnull_order_ids,

    -- (column 2:)item name checks
	-- null and blank check: we will get the count of null//blank first names
    sum(case when item is null or trim(item) = '' then 1 else 0 end) as cnt_blank_item,
    
    -- (column 3:)amount checks
	-- amount is a number but a special one so we are checing null chceks here. later we will check the accuracy too.
    sum(case when amount is null then 1 else 0 end) as cnt_null_amounts,
    
    -- (column 4:)customer_id checks
	-- customeor_id is a reference field from customer dataset but as of now we are checking nulls here:
	-- later we will also check referenial integrity checks while doing the cross dataset cheks:
    sum(case when customer_id is null then 1 else 0 end) as cnt_null_customer_ids,
    
    -- composite completeness check:all fields together
	-- this will show how many lines are actually complete and can be consumed for the later stages.
	-- any diffeence between total count vs completeness check as a whole will highlight the count:
    sum(case 
            when order_id is not null
             and (item is not null and trim(item) <> '') 
             and (amount is not null )
             and (customer_id is not null)
             then 1 else 0 
        end) as cnt_complete_correct_rows,

	-- customer reference completeness
	-- this will verify whether all the orders have a valid cusomer_id attached to it or not:
	sum(case when customer_id is null or customer_id = 0 or customer_id<0 then 1 else 0 end) as cnt_invalid_orders,

-- ## completeness checks end ##

-- ## uniqueness checks start ##

	-- order_id distinct and duplication count
	count(distinct order_id) as cnt_dist_order_ids,
    count(*) - count(distinct order_id) as cnt_dup_order_ids,

	-- item and customer combination checks:
	-- this will tell us whether customer is ordering same item again and again.
	-- this is not a problem but may be a good check to consider. It may be "duplicate" or may be a "repeat purchase".
	count(distinct (customer_id || ' ' || item)) as cnt_distinct_custitem,
    count(*) - count(distinct (customer_id || ' ' || item)) as cnt_dup_custitem,

    -- customer, item, amount combination uniqueness:
	-- again, this could be duplicate or repeat purchase too:
	count(distinct row(customer_id, item, amount)) as cnt_distinct_CIA,
	count(*) - count(distinct row(customer_id, item, amount)) as cnt_dup_CIA,
	
	-- full row distinct and duplication count
	count(distinct row(order_id, item, amount, customer_id)) as cnt_dist_full_rows,
	count(*) - count(distinct row(order_id, item, amount, customer_id)) as cnt_dup_full_rows,

-- ## uniqueness checks end ##

-- ## accuracy checks start ##

	-- customer id should be numeric only
	sum(case when order_id::text ~ '[^0-9]' then 1 else 0 end) as cnt_non_num_order_ids,
	
	-- count of proxy first-names and last-names
	-- proxy names list can be increased as per the busines understanding//source understanding
	sum(case when lower(item) in ('sample item','sample','unknown','item','test item','demo','sample','error item','','n/a','na') then 1 else 0 end) as cnt_proxy_item,
	sum(case when length(item) < 2 then 1 else 0 end) as cnt_short_items,
    sum(case when length(item) > 100 then 1 else 0 end) as cnt_long_items,
    sum(case when lower(item) ~ '[^a-z0-9 ]' then 1 else 0 end) as cnt_items_with_invalidchars,
	
	-- amount is a number but a special one so count of zero//negative// will be useful.
	-- 1000000(1 milion) is very much possible but i am assuming it as a extreme case. It can be changed as per business case.
	sum(case when amount <= 0 then 1 else 0 end) as cnt_zero_or_neg_amt,
   	sum(case when amount>1000000 then 1 else 0 end) as cnt_huge_amt,

  	-- customer id should be numeric only
	sum(case when customer_id::text ~ '[^0-9]' then 1 else 0 end) as cnt_non_num_cust_ids,

	-- distribution accuracy checks:
	-- count of 'amount' which has most number of representations in the orders dataset
	(select max(amt_cnt) from (select amount, count(*) as amt_cnt from pei.orders group by amount) pei_amt) as cnt_max_orders_same_amt,
	-- count of 'items' which has most number of representations in the orders dataset
    (select max(item_cnt) from (select item, count(*) as item_cnt from pei.orders group by item) pei_item) as cnt_max_orders_same_item,

	-- items with more than one prcing:
	-- may be  apotential issue but may be a price drop or discount too:
	(select count(*) from (select item from pei.orders group by item having count(	distinct amount)>1) pei_item ) as cnt_items_with_mult_price,
   		
-- ## accuracy checks end ##

-- ## reliability checks start ##

    -- uppercase-lowercase-Initial letter as caps check for item column:
	-- as we have seen most of the items in dataset follows initial letter as capital one so:
	-- we would want all items to follow the same and will flag the items which are not following this:
    sum(case when item <> initcap(item) then 1 else 0 end) as cnt_incompatible_case_item,

    -- whitespace issues as the start or at the end of the text fields: In orders we have item column only:
    sum(case when item <> trim(item) then 1 else 0 end) as cnt_trim_issues

-- ## reliability checks end ##

from pei.orders;


-- Result:
/*
1)	13 customer & item pair are identified. This may be a repeat purchase or possiible duplicates too.
	This needs to be discussed with business.
2)	Similary 9 customer, item, and amount pair are found.This may be a repeat purchase or possiible duplicates too.
	This needs to be discussed with business.
3)	25 casing issues are found in the item name. 
4)	There is on item which has 2 different prices associated with it. 
*/



