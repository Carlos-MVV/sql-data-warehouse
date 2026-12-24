/*
=============================================================
Stored Procedure: Load Silver Layer From Bronze Layer 
=============================================================
Script Purpose:
    This stored procedure loads all CRM and ERP files into the 
	silver schema tables from the bronze schema.
Actions performed:
	1-Truncates silver schema tables.
	2-Gets current date (To measure loading time).
	3-Inserts transformed and cleansed data from bronze schema tables into silver schema tables.
	4-Gets current date (To measure loading time).
	5-Shows total time spent inserting the tables

Parameters:
	None.
	This stored procedure doesn't accept any parameters, and 
	doesn't return any values

Usage example:
	EXEC silver.load_bronze;
	
WARNING:
    Running this script will delete all current data from each
	silver table, before reloading it from the bronze schema tables.
*/
CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
	
	DECLARE @start_time AS DATETIME, @end_time AS DATETIME;
	DECLARE @batch_start_time AS DATETIME, @batch_end_time AS DATETIME;

	BEGIN TRY
		
		PRINT '===================================================';
		PRINT '				  LOADING Silver Files';
		PRINT '===================================================';
		PRINT ''

		PRINT '---------------------------------------------------'
		PRINT '				  LOADING CRM Tables'
		PRINT '---------------------------------------------------'
		PRINT ''
		------------------------------------------------------------------------
		--                      crm_cust_info
		------------------------------------------------------------------------
		PRINT '>> Truncating Table: silver.crm_cust_info';
		TRUNCATE TABLE silver.crm_cust_info;
		PRINT '>> Inserting Data Into: silver.crm_cust_info';

		-- Gets time for ETL loading time evaluation
		SET @start_time = GETDATE()
		-- Gets time for batch loading time evaluation
		SET @batch_start_time = GETDATE()

		INSERT INTO silver.crm_cust_info(
			cst_id,
			cst_key,
			cst_firstname,
			cst_lastname,
			cst_marital_status,
			cst_gndr,
			cst_create_date)
		--Remove duplicates
		SELECT
		cst_id,
		cst_key,
		-- Remove unwanted spaces
		TRIM(cst_firstname) AS cst_firstname,
		TRIM(cst_lastname)AS cst_lastname,
		-- Data Standardization & Consistency
		CASE WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
			 WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
			 ElSE 'n/a'
		END cst_marital_status,

		-- Data Standardization & Consistency
		CASE WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
			 WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
			 ElSE 'n/a'
		END cst_gndr,
		cst_create_date
		FROM
		(
			SELECT
				*,
				ROW_NUMBER() OVER(PARTITION BY cst_id ORDER BY cst_create_date DESC) as flag_last
			FROM bronze.crm_cust_info

		) t
		WHERE flag_last = 1 AND cst_id IS NOT NULL

		SET @end_time = GETDATE()

		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''
		------------------------------------------------------------------------
		--                      crm_prd_info
		------------------------------------------------------------------------
		PRINT '---------------------------------------------------'
		PRINT '>> Truncating Table: silver.crm_prd_info';
		TRUNCATE TABLE silver.crm_prd_info;
		PRINT '>> Inserting Data Into: silver.crm_prd_info';

		-- Gets time for batch loading time evaluation
		SET @start_time = GETDATE()

		INSERT INTO silver.crm_prd_info (
			prd_id,
			cat_id,
			prd_key,
			prd_nm,
			prd_cost,
			prd_line,
			prd_start_dt,
			prd_end_dt
		)
		SELECT 
		prd_id,
		-- Derived Columns
		-- Separate the prd_key into two keys so they can be joined with other tables
		REPLACE (SUBSTRING(prd_key,1,5),'-','_') AS cat_id,
		REPLACE (SUBSTRING(prd_key,7,LEN(prd_key)),'-','_') AS prd_key,
		prd_nm,
		ISNULL(prd_cost,0) AS prd_cost,
		CASE TRIM(UPPER(prd_line)) 
			 WHEN 'M' THEN 'Mountain'
			 WHEN 'R' THEN 'Road'
			 WHEN 'S' THEN 'other Sales'
			 WHEN 'T' THEN 'Touring'
			 ELSE 'n/a'
		END prd_line,
		-- Deleted unecessary date information
		-- Implemented new policy that overwrites the end date as the previous day of the next start day for every dif product (Data enrichment)

		CAST(prd_start_dt AS DATE) prd_start_dt,
		CAST(LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt) - 1 AS DATE) prd_end_dt
		FROM bronze.crm_prd_info 

		SET @end_time = GETDATE()

		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''

		------------------------------------------------------------------------
		--                      crm_sales_details
		------------------------------------------------------------------------
		PRINT '---------------------------------------------------'
		PRINT '>> Truncating Table: silver.crm_sales_details';
		TRUNCATE TABLE silver.crm_sales_details;
		PRINT '>> Inserting Data Into: silver.crm_sales_details';

		-- Gets time for batch loading time evaluation
		SET @start_time = GETDATE()

		INSERT INTO silver.crm_sales_details(
			sls_ord_num,
			sls_prd_key,
			sls_cust_id,
			sls_order_dt,
			sls_ship_dt,
			sls_due_dt,
			sls_sales,
			sls_quantity,
			sls_price
		)
		SELECT 
		sls_ord_num,
		REPLACE (sls_prd_key,'-','_') sls_prd_key,
		sls_cust_id,
		CASE WHEN sls_order_dt <= 0 OR LEN(sls_order_dt) != 8 THEN NULL
			 ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
		END sls_order_dt,
		CASE WHEN sls_ship_dt <= 0 OR LEN(sls_ship_dt) != 8 THEN NULL
			 ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
		END sls_ship_dt,
		CASE WHEN sls_due_dt <= 0 OR LEN(sls_due_dt) != 8 THEN NULL
			 ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
		END sls_due_dt,
		CASE WHEN sls_sales <=0 OR sls_sales IS NULL OR sls_sales != sls_quantity * ABS(sls_price) THEN sls_quantity * ABS(sls_price)
			 ELSE sls_sales
		END sls_sales,
		sls_quantity,
		CASE WHEN sls_price <= 0 OR sls_price IS NULL THEN sls_sales / NULLIF(sls_quantity,0)
			 ELSE sls_price
		END sls_price
		FROM bronze.crm_sales_details;

		SET @end_time = GETDATE()

		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''

		PRINT ''
		PRINT '---------------------------------------------------'
		PRINT '				  LOADING ERP Tables'
		PRINT '---------------------------------------------------'
		PRINT ''
		------------------------------------------------------------------------
		--                      erp_cust_az12
		------------------------------------------------------------------------
		PRINT '>> Truncating Table: silver.erp_cust_az12';
		TRUNCATE TABLE silver.erp_cust_az12;
		PRINT '>> Inserting Data Into: silver.erp_cust_az12';

		-- Gets time for batch loading time evaluation
		SET @start_time = GETDATE()

		INSERT INTO silver.erp_cust_az12(
			cid,
			bdate,
			gen
		)
		SELECT
		CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid,4,LEN(cid))
			 ELSE cid
		END cid,
		CASE WHEN bdate > GETDATE() THEN NULL
			 ELSE bdate
		END bdate,
		CASE WHEN TRIM(UPPER(gen)) IN ('F','FEMALE') THEN 'Female'
			 WHEN TRIM(UPPER(gen)) IN ('M' ,'MALE') THEN 'Male'
			 ELSE 'n/a'
		END gen
		FROM bronze.erp_cust_az12

		SET @end_time = GETDATE()

		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''

		------------------------------------------------------------------------
		--                      erp_loc_a101
		------------------------------------------------------------------------
		PRINT '---------------------------------------------------'
		PRINT '>> Truncating Table: silver.erp_loc_a101';
		TRUNCATE TABLE silver.erp_loc_a101;
		PRINT '>> Inserting Data Into: silver.erp_loc_a101';

		-- Gets time for batch loading time evaluation
		SET @start_time = GETDATE()

		INSERT silver.erp_loc_a101(
			cid,
			cntry
		)
		SELECT 
		REPLACE(cid,'-','') cid,
		CASE WHEN TRIM(cntry) = 'DE' THEN 'Germany'
			 WHEN TRIM(cntry) IN ('US','USA') THEN 'United States'
			 WHEN TRIM(cntry) IS NULL OR TRIM(cntry)  = '' THEN 'n/a'
			 ELSE TRIM(cntry)
		END cntry
		FROM bronze.erp_loc_a101

		SET @end_time = GETDATE()

		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''

		------------------------------------------------------------------------
		--                      erp_px_cat_g1v2
		------------------------------------------------------------------------
		PRINT '---------------------------------------------------'
		PRINT '>> Truncating Table: silver.erp_px_cat_g1v2';
		TRUNCATE TABLE silver.erp_px_cat_g1v2;
		PRINT '>> Inserting Data Into: silver.erp_px_cat_g1v2';

		-- Gets time for batch loading time evaluation
		SET @start_time = GETDATE()

		INSERT INTO silver.erp_px_cat_g1v2(
		id,
		cat,
		subcat,
		maintenance
		)
		SELECT 
		id,
		cat,
		subcat,
		maintenance
		FROM bronze.erp_px_cat_g1v2;

		SET @end_time = GETDATE()

		-- Gets last timer for batch time evaluation
		SET @batch_end_time = GETDATE()
		
		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''
		PRINT '========================================================================='
		PRINT ''
		PRINT '>> TOTAL BRONZE LAYER LOADING TIME: ' + CAST(DATEDIFF(second, @batch_start_time,@batch_end_time) AS NVARCHAR(50)) + ' seconds'
		PRINT ''
		PRINT '========================================================================='

	END TRY

	BEGIN CATCH
		PRINT '=========================================================================' 
		PRINT 'ERROR ocurred while loading silver layer'
		PRINT 'Error message: ' + ERROR_MESSAGE();
		PRINT 'Error number: ' + CAST(ERROR_NUMBER() AS NVARCHAR(50));
		PRINT 'Error line: ' + CAST(ERROR_LINE() AS NVARCHAR(50));
		PRINT '=========================================================================' 
	END CATCH
END