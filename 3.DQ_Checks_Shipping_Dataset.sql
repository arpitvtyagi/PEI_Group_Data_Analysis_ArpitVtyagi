select 
    count(*) as total_orders,
-- ## completeness checks start ##

    -- (column 1:)shipping_id checks
	-- ideally count of total shipped_orders = count of non-null shipping ids; if not then problem has been identified.
    sum(case when shipping_id is null then 1 else 0 end) as cnt_null_ship_ids,
    sum(case when shipping_id is not null then 1 else 0 end) as cnt_nonnull_ship_ids,

    -- (column 2:)status checks
	-- null and blank check: we will get the count of null//blank statuses
    sum(case when status is null or trim(status) = '' then 1 else 0 end) as cnt_blank_status,
    
    -- (column 3:)customer_id checks
	-- customeor_id is a reference field from customer dataset but as of now we are checking nulls here:
	-- later we will also check referenial integrity checks while doing the cross dataset cheks:
    sum(case when customer_id is null then 1 else 0 end) as cnt_null_customer_ids,
    
    -- composite completeness check:all fields together
	-- this will show how many lines are actually complete and can be consumed for the later stages.
	-- any diffeence between total count vs completeness check as a whole will highlight the count:
    sum(case 
            when shipping_id is not null
             and (status is not null and trim(status) <> '')
             and (customer_id is not null)
             then 1 else 0 
        end) as cnt_complete_correct_rows,

	-- customer reference completeness
	-- this will verify whether all the shipping have a valid cusomer_id attached to it or not:
	sum(case when customer_id is null or customer_id <= 0 then 1 else 0 end) as cnt_invalid_shipments,

-- ## completeness checks end ##

-- ## uniqueness checks start ##

	-- shipping_id : distinct and duplication count
	count(distinct shipping_id) as cnt_dist_ship_ids,
    count(*) - count(distinct shipping_id) as cnt_dup_ship_ids,

	-- how many customers are appearing with the same statuses?
	count(distinct (customer_id || ' ' || status)) as cnt_dist_cust_status,
    count(*) - count(distinct (customer_id || ' ' || status)) as cnt_dup_cust_status,

	-- does exact duplicate row exist in shipping dataset? 
	count(distinct ROW(shipping_id,status,customer_id)) as cnt_unique_rows,
    count(*) - count(distinct ROW(shipping_id,status,customer_id)) as cnt_dup_rows,

-- ## uniqueness checks end ##

-- ## accuracy checks start ##

	-- shipping id should be numeric only
	sum(case when shipping_id::text ~ '[^0-9]' then 1 else 0 end) as cnt_non_num_ship_ids,
	
	-- count of proxy statuses:
	-- proxy statues list can be increased as per the busines understanding//source understanding:
	sum(case when lower(status) in ('processing','shipped','in transit','out for delivery','returned','cancelled','on hold','awaiting pickup','lost','damaged','n/a','na') then 1 else 0 end) as cnt_proxy_statuses,
	sum(case when lower(status) ~ '[^a-z]' then 1 else 0 end) as cnt_statuses_with_invalidchar,
	
  	-- customer id should be numeric only
	sum(case when customer_id::text ~ '[^0-9]' then 1 else 0 end) as cnt_non_num_cust_ids,
	sum(case when customer_id<=0 then 1 else 0 end) as cnt_invalid_cust_ids,
	
	-- distribution/density checks:
	-- count of 'status' which has most number of representations/density/distribution in the shipping dataset:
	(select max(status_cnt) from (select status, count(*) as status_cnt from pei.shipping group by status) pei_status) as cnt_max_same_statues,
	-- count of 'customers' which has most number of representations/density/distribution in the orders dataset
    (select max(cust_cnt) from (select customer_id, count(*) as cust_cnt from pei.shipping group by customer_id) pei_cust) as cnt_max_status_same_cust,
   		
-- ## accuracy checks end ##

-- ## reliability checks start ##

    -- uppercase-lowercase-Initial letter as caps check for item column:
	-- as we have seen most of the status in dataset follows initial letter as capital so:
	-- I would want all statues to follow the same and will flag the items which are not following this:
    sum(case when status <> initcap(status) then 1 else 0 end) as cnt_incompatible_case_status,

    -- whitespace issues as the start or at the end of the text fields: In orders we have status column only:
    sum(case when status <> trim(status) then 1 else 0 end) as cnt_trim_issues_status

-- ## reliability checks end ##

from pei.shipping;


-- Result:
/*
1)	No problem is found in completeness checks for all the columns.
2)	Same customer is appearing with same status multiple times and the count is 59 in the current dataaset. This can be
	correct or a problem which can be verified by the business.
3)	There are multiple customers who have multiple orders/statues tagged to them. For example: customer id 35, 173,
	183, 185 have 4 line items each and similarly. I am hghligting the max count whichi is 4 above as a check.
4)	Status Pending is appearing 150 times and this what check highligts above.
*/