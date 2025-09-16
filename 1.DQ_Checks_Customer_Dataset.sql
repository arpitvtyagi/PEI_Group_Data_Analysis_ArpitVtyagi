select 
    count(*) as total_customers,
-- ## completeness checks start ##

    -- (column 1:)customer_id checks
	-- ideally total customers = non-null customers ids; if not then problem has been identified.
    sum(case when customer_id is null then 1 else 0 end) as cnt_null_customer_ids,
    sum(case when customer_id is not null then 1 else 0 end) as cnt_nonnull_customer_ids,

    -- (column 2:)first name checks
	-- null and blank check: we will get the count of null//blank first names
    sum(case when first is null or trim(first) = '' then 1 else 0 end) as cnt_blank_firstname,
    
    -- (column 3:)last name checks
	-- null and blank check: we will get the count of null//blank last names
    sum(case when last is null or trim(last) = '' then 1 else 0 end) as cnt_blank_lastnames,
    
    -- (column 4:)age checks
	-- age is a number but a special one so we are checing null chceks here. later we will check the accuracy too.
    sum(case when age is null then 1 else 0 end) as cnt_null_ages,
    
    -- (column 5:)country checks
	-- as report consumes country as an important dimension so: count of blanks//null countries
    sum(case when country is null or trim(country) = '' then 1 else 0 end) as cnt_blank_countries,
    
    -- comlete line items as a whole check:(all mandatory fields together)
	-- this will show how many lines are actually complete and can be consumed for the later stages.
    sum(case 
            when customer_id is not null
             and (first is not null and trim(first) <> '') 
             and (last is not null and trim(last) <> '' )
             and (age is not null and age >0 )
             and (country is not null and trim(country) <> '' )
            then 1 else 0 
        end) as cnt_complete_correct_rows,
		
-- ## completeness checks end ##

-- ## uniqueness checks start ##

	count(distinct customer_id) as cnt_dist_cust_ids,
    count(*) - count(distinct customer_id) as cnt_dup_cust_ids,

	-- count of distinct and duplicate names:
	count(distinct row(first, last)) as cnt_dist_fullnames,
	count(*) - count(distinct row(first, last)) as cnt_dup_full_names,

	-- count of distinct/duplicate name with country to be more sure:
	count(distinct row(first, last, country)) as cnt_dist_name_and_cntry,
	count(*) - count(distinct row(first, last, country)) as cnt_dup_name_and_cntry,

	-- count of distinct/duplicate rows to be more sure:
	count(distinct row(customer_id, first, last, age, country)) as cnt_dist_full_rows,
	count(*) - count(distinct row(customer_id, first, last, age, country)) as cnt_dup_full_rows,

-- ## uniqueness checks end ##

-- ## accuracy checks start ##

	-- duplicate identity: here customer id would be different but all other details would be exactly same:
	count(*) - count(distinct ( lower(first) || ' ' || lower(last) || ' ' || age || ' ' || lower(country))) as cnt_dup_identity,

	-- customer id should be numeric only
	sum(case when customer_id::text ~ '[^0-9]' then 1 else 0 end) as cnt_non_num_cust_ids,
	
	-- count of proxy first-names and last-names
	-- proxy names list can be increased as per the busines understanding//source understanding
	sum(case when lower(first) in ('anonymous','unknown','test','test user','demo','user','sample','firstname','first name','n/a','na') then 1 else 0 end) as cnt_proxy_firstnames,
	sum(case when lower(last) in ('anonymous','unknown','test','test user','demo','user','sample','lastname','last name','n/a','na') then 1 else 0 end) as cnt_proxy_lastnames,
	sum(case when length(first) < 2 or length(last) < 2 then 1 else 0 end) as cnt_short_names,
    sum(case when length(first) > 50 or length(last) > 50 then 1 else 0 end) as cnt_long_names,
    sum(case when lower(first) ~ '[^a-z '']' or lower(last) ~ '[^a-z '']' then 1 else 0 end) as cnt_name_with_invalidchars,


	-- age is a number but a special one so count of zero//negative//underage//>110 will be useful.
	-- 110 is very much possible but i am assuming it as a extreme case. It can be changed as per business case.
	sum(case when age = 0 then 1 else 0 end) as cnt_zero_ages,
    sum(case when age < 0 then 1 else 0 end) as cnt_negative_ages,
	sum(case when age> 0 and age < 15 then 1 else 0 end) as cnt_underage_ages,
    sum(case when age > 110 then 1 else 0 end) as cnt_unrealistic_ages,
		
	-- as report consumes country as an important dimension so count of "proxy"//"Invalid" countries
	sum(case when lower(country) in ('missing','various','multiple','global','other','international','n/a','na','unknown','0') then 1 else 0 end) as cnt_proxy_countries,
	sum(case when lower(country) not in ('usa','uk','uae') then 1 else 0 end) as cnt_invalid_countries,
	
	
-- ## accuracy checks end ##

-- ## reliability checks start ##

    -- uppercase-lowercase consistency check:
    sum(case when country <> upper(country) then 1 else 0 end) as cnt_mixed_case_cntry,

    -- whitespace issues as the start or at the end of the text fields:
    sum(case when first <> trim(first) or last <> trim(last) or country <> trim(country) then 1 else 0 end) as cnt_trim_issues,

    -- age reliability (over-representation of one value)
    (select round(1.0*max(age_cnt)/count(*)*100,2) from (select age, count(*) as age_cnt from pei.customers group by age) pei2 ) as max_customers_same_age_per

-- ## reliability checks end ##

from pei.customers;

-- Result:
/*
1) Data passed all Completeness, Uniqueness and Reliability checks.
2) One Accuracy issue is found which is related to the "names with invalid character". We are getting 12 such names in the customer data.
Ex: "N!cole" // "R0bert" // "L@rry" etc.
*/