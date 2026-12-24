/*
========================================================================
Quality Checks 
========================================================================
Scripts Purpose:

	This script includes multiple quality tests for data consistency,
	accuracy and standardization for each 'silver' schema table.

	It includes tests for:

	- Null or duplicate primary keys.
	- Unwanted spaces in string fields.
	- Data standardization and consistency.
	- Invalid date ranges and orders.
	- Data consistency between realted fields.

Usage Notes:

	- Run each test individualy after loading the silver layer.
	- Investigate and resolve any discrepancies found during checks.

========================================================================
*/

USE DataWarehouse;

------------------------------------------------------------------------
--                          crm_cust_info
------------------------------------------------------------------------

SELECT * FROM silver.crm_cust_info;

-- Check for nulls or duplicates in PK
-- Expected result: No Result

SELECT
cst_id,
COUNT(*) repetitions
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Check for unwated spaces
-- Expected result: No Result

SELECT
cst_firstname
FROM silver.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname)

SELECT
cst_lastname
FROM silver.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname)

-- Check for different (unwanted) values.

-- Expected result: Single,Married,n/a
SELECT DISTINCT cst_marital_status
FROM silver.crm_cust_info

-- Expected result: Female,Male,n/a
SELECT DISTINCT cst_gndr
FROM silver.crm_cust_info


------------------------------------------------------------------------
--                          crm_prd_info
------------------------------------------------------------------------
SELECT * FROM silver.crm_prd_info;

-- Check for nulls or duplicates in PK & FK
-- Expected result: No Result

SELECT DISTINCT prd_id
FROM (
SELECT prd_id,
	   COUNT(*) AS num_repetitions
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL
)t;

-- Check for unwated spaces
-- Expected result: No Result

SELECT 
prd_key
FROM silver.crm_prd_info
WHERE TRIM(prd_key) != prd_key;

SELECT 
prd_nm
FROM silver.crm_prd_info
WHERE TRIM(prd_nm) != prd_nm

-- Check for NULL or Negative Numbers 
-- Expected result: No Result

SELECT * 
FROM silver.crm_prd_info
WHERE prd_cost < 0 OR prd_cost IS NULL


-- Check for different (unwanted) values.
-- Expected result: Mountain, n/a, other Sales, Road, Touring
SELECT DISTINCT prd_line
FROM silver.crm_prd_info

--Check for invalid date orders
SELECT * FROM silver.crm_prd_info WHERE prd_start_dt > prd_end_dt

------------------------------------------------------------------------
--                          crm_sales_details
------------------------------------------------------------------------

SELECT 
*
FROM silver.crm_sales_details;

-- Check that Pks and Fks are the same 
-- Expected result: No Result
SELECT 
sls_prd_key
FROM silver.crm_sales_details
WHERE sls_prd_key NOT IN (SELECT prd_key FROM silver.crm_prd_info);

-- Check invalid dates order
-- Expected result: No Result
SELECT
*
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_due_dt OR sls_order_dt > sls_ship_dt

-- Check Data Consistency: Between Sales, Quantity, and Price
-- Buisiness Rules:
--		>> Sales = Quantity * Price
--		>> NULLs, zeros and negatives are not allowed
-- Expected result: No Result
SELECT DISTINCT
sls_sales,
sls_price,
sls_quantity
FROM silver.crm_sales_details
WHERE sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
	  OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
	  OR sls_sales != sls_quantity * sls_price
ORDER BY sls_sales

------------------------------------------------------------------------
--                          erp_cust_az12
------------------------------------------------------------------------

SELECT
*
FROM silver.erp_cust_az12

-- Normalize PK
-- Expected result: No result
SELECT
cid,
bdate,
gen
FROM silver.erp_cust_az12
WHERE cid NOT IN (SELECT DISTINCT cst_key FROM silver.crm_cust_info)

-- Check for out of range dates
-- Expected result: No result
SELECT
cid,
bdate,
gen
FROM silver.erp_cust_az12
WHERE bdate > GETDATE()

-- Check for invalid data
-- Expected result: Male, Female, n/a
SELECT DISTINCT
gen
FROM silver.erp_cust_az12

------------------------------------------------------------------------
--                          erp_loc_a101
------------------------------------------------------------------------

SELECT * FROM silver.erp_loc_a101;

-- Normalizing keys
-- Expected result: No result
SELECT 
*
FROM silver.erp_loc_a101
WHERE cid LIKE '%__-%'

-- Verify invalid options
-- Expected result: No abreviations, NULLs, or blank spaces
SELECT DISTINCT
cntry
FROM silver.erp_loc_a101

------------------------------------------------------------------------
--                          erp_px_cat_g1v2
------------------------------------------------------------------------

SELECT
id,
cat, 
subcat,
maintenance
FROM silver.erp_px_cat_g1v2

-- Normalize keys
-- Expected result: No result

SELECT
id,
cat, 
subcat,
maintenance
FROM silver.erp_px_cat_g1v2
WHERE id IN (
SELECT prd_key FROM silver.crm_prd_info);

-- Check for invalid values
-- Expected result:No result
SELECT 
*
FROM silver.erp_px_cat_g1v2
WHERE subcat != TRIM(subcat) OR cat != TRIM(cat) OR maintenance != TRIM(maintenance);


-- Check for invalid values
-- Expected result:No, Yes
SELECT DISTINCT
maintenance
FROM silver.erp_px_cat_g1v2;

-- Check for invalid values
-- Expected result:No abreviations,blank spaces
SELECT DISTINCT
cat
FROM silver.erp_px_cat_g1v2;