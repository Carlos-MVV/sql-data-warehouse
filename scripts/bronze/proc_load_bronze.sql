/*
=============================================================
Stored Procedure: Load bronze layer from source 
=============================================================
Script Purpose:
    This stored procedure loads all CRM and ERP files into the 
	bronze schema from external CSV files.
	For each file it performs the following actions:
	1-Truncates table.
	2-Gets current date (To measure loading time).
	3-Bulk inserts data from csv file into bronze tables.
	4-Gets current date (To measure loading time).

Parameters:
	None.
	This stored procedure doesn't accept any parameters, and 
	doesn't return any values

Usage example:
	EXEC bronze.load_bronze;
	
WARNING:
    Running this script will delete all current data from each
	bronze table, before reloading it from csv files.
*/


CREATE OR ALTER PROCEDURE bronze.load_bronze 
AS 
BEGIN

	DECLARE @start_time AS DATETIME, @end_time AS DATETIME;
	DECLARE @batch_start_time AS DATETIME, @batch_end_time AS DATETIME;

	BEGIN TRY
	
		PRINT '===================================================';
		PRINT '					LOADING FILES';
		PRINT '===================================================';
		PRINT ''

		-- CRM files


		PRINT '---------------------------------------------------'
		PRINT '				  LOADING CRM FILES'
		PRINT '---------------------------------------------------'
		PRINT ''

		-- TABLE bronze.crm_cust_info
		-- First we truncate 
		PRINT 'Truncating table: bronze.crm_cust_info'
		TRUNCATE TABLE bronze.crm_cust_info
		
		PRINT 'Bulk inserting into table: bronze.crm_cust_info'
		-- Gets time for ETL loading time evaluation
		SET @start_time = GETDATE()
		-- Gets time for batch loading time evaluation
		SET @batch_start_time = GETDATE()

		-- Bulk insert
		BULK INSERT bronze.crm_cust_info
			FROM 'C:\Users\Piky\OneDrive\Escritorio\Project_DataWarehouse\sql-data-warehouse\datasets\source_crm\cust_info.csv'
			WITH (
				FIRSTROW = 2, -- skip the first row
				FIELDTERMINATOR = ',',  -- reparates each column by a ','
				ROWTERMINATOR = '\n',  -- skips to the next row after a '\n'
				TABLOCK -- Locks table while loading for better performance
			)

		-- Gets time for ETL evaluation
		SET @end_time = GETDATE() 

		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';

		-- TABLE bronze.crm_prd_info
		PRINT ''
		PRINT '---------------------------------------------------'
		PRINT 'Truncating table: bronze.crm_prd_info'
		TRUNCATE TABLE bronze.crm_prd_info

		PRINT 'Bulk inserting into table: bronze.crm_prd_info'
		SET @start_time = GETDATE()
		BULK INSERT bronze.crm_prd_info
			FROM 'C:\Users\Piky\OneDrive\Escritorio\Project_DataWarehouse\sql-data-warehouse\datasets\source_crm\prd_info.csv'
			WITH (
				FIRSTROW = 2,
				FIELDTERMINATOR = ',', 
				ROWTERMINATOR = '\n',
				TABLOCK 
			)
		SET @end_time = GETDATE() 
		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';

		-- TABLE bronze.crm_sales_details
		PRINT ''
		PRINT '---------------------------------------------------'
		PRINT 'Truncating table: bronze.crm_sales_details'
		TRUNCATE TABLE bronze.crm_sales_details

		PRINT 'Bulk inserting into table: bronze.crm_sales_details'
		SET @start_time = GETDATE()
		BULK INSERT bronze.crm_sales_details
			FROM 'C:\Users\Piky\OneDrive\Escritorio\Project_DataWarehouse\sql-data-warehouse\datasets\source_crm\sales_details.csv'
			WITH (
				FIRSTROW = 2, 
				FIELDTERMINATOR = ',',
				ROWTERMINATOR = '\n',
				TABLOCK
			)
		SET @end_time = GETDATE() 
		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';
		PRINT ''


		-- ERP files


		PRINT ''
		PRINT '---------------------------------------------------'
		PRINT '				  LOADING ERP FILES'
		PRINT '---------------------------------------------------'
		PRINT ''

		-- TABLE bronze.erp_cust_az12
		PRINT 'Truncating table: bronze.erp_cust_az12'
		TRUNCATE TABLE bronze.erp_cust_az12
	
		PRINT 'Bulk inserting into table: bronze.erp_cust_az12'
		SET @start_time = GETDATE()
		BULK INSERT bronze.erp_cust_az12
			FROM 'C:\Users\Piky\OneDrive\Escritorio\Project_DataWarehouse\sql-data-warehouse\datasets\source_erp\cust_az12.csv'
			WITH (
				FIRSTROW = 2, 
				FIELDTERMINATOR = ',', 
				ROWTERMINATOR = '\n',
				TABLOCK
			)
		SET @end_time = GETDATE() 
		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';

		-- TABLE bronze.erp_loc_a101
		PRINT ''
		PRINT '---------------------------------------------------'
		PRINT 'Truncating table: bronze.erp_loc_a101'
		TRUNCATE TABLE bronze.erp_loc_a101
	
		PRINT 'Bulk inserting into table: bronze.erp_loc_a101'
		SET @start_time = GETDATE()
		BULK INSERT bronze.erp_loc_a101
			FROM 'C:\Users\Piky\OneDrive\Escritorio\Project_DataWarehouse\sql-data-warehouse\datasets\source_erp\loc_a101.csv'
			WITH (
				FIRSTROW = 2, 
				FIELDTERMINATOR = ',',
				ROWTERMINATOR = '\n',
				TABLOCK 
			)
		SET @end_time = GETDATE() 
		PRINT ''
		PRINT '>> Loading time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR(50)) + ' seconds';

		-- TABLE bronze.erp_px_cat_g1v2
		PRINT ''
		PRINT '---------------------------------------------------'
		PRINT 'Truncating table: bronze.erp_px_cat_g1v2'
		TRUNCATE TABLE bronze.erp_px_cat_g1v2

		PRINT 'Bulk inserting into table: bronze.erp_px_cat_g1v2'
		SET @start_time = GETDATE()
		BULK INSERT bronze.erp_px_cat_g1v2
			FROM 'C:\Users\Piky\OneDrive\Escritorio\Project_DataWarehouse\sql-data-warehouse\datasets\source_erp\PX_CAT_G1V2.csv'
			WITH (
				FIRSTROW = 2, 
				FIELDTERMINATOR = ',',
				ROWTERMINATOR = '\n', 
				TABLOCK 
			)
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

	-- Error handling message
	BEGIN CATCH
		PRINT '=========================================================================' 
		PRINT 'ERROR ocurred while loading'
		PRINT 'Error message: ' + ERROR_MESSAGE();
		PRINT 'Error number: ' + CAST(ERROR_NUMBER() AS NVARCHAR(50));
		PRINT 'Error line: ' + CAST(ERROR_LINE() AS NVARCHAR(50));
		PRINT '=========================================================================' 
	END CATCH;

END;


