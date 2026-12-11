/*
    Synthetic-only mart data scrub.
    Run after copying the mart tables from Dev into css-dwh-synthetic.
    This script updates only explicitly allowlisted [marts] table columns.
    It preserves keys, codes, dates, flags, and row counts. Email values are
    pseudonymized consistently across customer and Exchange-mail fields.
    Postal addresses, notes, descriptions, and email bodies are not changed.
*/
SET NOCOUNT ON;

SET XACT_ABORT ON;

IF DB_NAME() <> N'css-dwh-synthetic'
    BEGIN
        THROW 51100, 'Scrub refused: the current database is not css-dwh-synthetic.', 1;
    END

IF OBJECT_ID(N'tempdb..#mart_numeric_targets') IS NOT NULL
    DROP TABLE #mart_numeric_targets;

IF OBJECT_ID(N'tempdb..#mart_text_targets') IS NOT NULL
    DROP TABLE #mart_text_targets;

IF OBJECT_ID(N'tempdb..#mart_email_values') IS NOT NULL
    DROP TABLE #mart_email_values;

IF OBJECT_ID(N'tempdb..#mart_email_map') IS NOT NULL
    DROP TABLE #mart_email_map;

IF OBJECT_ID(N'tempdb..#mart_name_pool') IS NOT NULL
    DROP TABLE #mart_name_pool;

IF OBJECT_ID(N'tempdb..#mart_name_values') IS NOT NULL
    DROP TABLE #mart_name_values;

IF OBJECT_ID(N'tempdb..#mart_name_map') IS NOT NULL
    DROP TABLE #mart_name_map;

-- Preview is the safe default; review the allowlists before setting this to 1.
DECLARE @apply_changes AS BIT = 1;

CREATE TABLE #mart_numeric_targets (
    table_name  sysname NOT NULL,
    column_name sysname NOT NULL,
    PRIMARY KEY (table_name, column_name)
);

-- Only business measures are varied; keys, codes, dates, and flags are excluded.
INSERT  INTO #mart_numeric_targets (
    table_name,
    column_name
)
VALUES                             (N'dim_customer', N'credit_limit'),
                                   (N'dim_customer', N'credit_balance'),
                                   (N'dim_employee', N'bonus'),
                                   (N'dim_employee', N'bonus_from_collections'),
                                   (N'dim_product', N'retail_price'),
                                   (N'dim_product', N'cost_price'),
                                   (N'dim_product', N'average_cost_price'),
                                   (N'dim_product', N'selling_price_1'),
                                   (N'dim_product', N'selling_price_2'),
                                   (N'dim_product', N'selling_price_3'),
                                   (N'dim_product', N'selling_price_4'),
                                   (N'dim_product', N'selling_price_5'),
                                   (N'dim_product', N'selling_price_6'),
                                   (N'dim_product', N'selling_price_7'),
                                   (N'dim_product', N'sale_price'),
                                   (N'dim_product', N'trade_sale_price'),
                                   (N'dim_product', N'web_price'),
                                   (N'dim_product', N'web_list_price'),
                                   (N'dim_product', N'extended_warehouse_quantity'),
                                   (N'dim_product', N'benchmark_price'),
                                   (N'dim_product', N'suggested_price'),
                                   (N'fct_google_ads_campaign_conversions', N'total_conversions'),
                                   (N'fct_google_ads_campaign_conversions', N'total_conversions_value'),
                                   (N'fct_google_ads_campaign_daily_stats', N'total_clicks'),
                                   (N'fct_google_ads_campaign_daily_stats', N'total_impressions'),
                                   (N'fct_google_ads_campaign_daily_stats', N'total_cost'),
                                   (N'fct_google_ads_campaign_daily_stats', N'total_interactions'),
                                   (N'fct_google_daily_product_performance', N'total_impressions'),
                                   (N'fct_google_daily_product_performance', N'total_clicks'),
                                   (N'fct_order_credits', N'quantity'),
                                   (N'fct_order_credits', N'price'),
                                   (N'fct_order_credits', N'vat_amount'),
                                   (N'fct_order_credits', N'cost'),
                                   (N'fct_order_credits', N'price_before_discount'),
                                   (N'fct_order_invoices', N'quantity'),
                                   (N'fct_order_invoices', N'price'),
                                   (N'fct_order_invoices', N'vat_amount'),
                                   (N'fct_order_invoices', N'cost'),
                                   (N'fct_order_invoices', N'price_before_discount'),
                                   (N'fct_purchase_orders', N'quantity'),
                                   (N'fct_purchase_orders', N'quantity_received'),
                                   (N'fct_purchase_orders', N'cost'),
                                   (N'fct_purchase_orders', N'retail_price'),
                                   (N'fct_purchase_orders', N'trade_price'),
                                   (N'fct_sales_orders', N'deposit_value'),
                                   (N'fct_sales_orders', N'payment_to_date'),
                                   (N'fct_sales_orders', N'price'),
                                   (N'fct_sales_orders', N'quantity'),
                                   (N'fct_sales_orders', N'vat_amount'),
                                   (N'fct_sales_orders', N'cost'),
                                   (N'fct_sales_orders', N'quantity_taken'),
                                   (N'fct_sales_orders', N'price_before_discount'),
                                   (N'fct_service_credits', N'quantity'),
                                   (N'fct_service_credits', N'price_before_discount'),
                                   (N'fct_service_credits', N'price'),
                                   (N'fct_service_credits', N'vat_amount'),
                                   (N'fct_service_credits', N'cost'),
                                   (N'fct_service_engineer_performance', N'bike_build_count'),
                                   (N'fct_service_engineer_performance', N'bike_build_time_spent'),
                                   (N'fct_service_engineer_performance', N'floor_bike_build_count'),
                                   (N'fct_service_engineer_performance', N'floor_bike_build_time_spent'),
                                   (N'fct_service_engineer_performance', N'repair_time_spent'),
                                   (N'fct_service_invoices', N'repair_time'),
                                   (N'fct_service_invoices', N'total_labour_cost'),
                                   (N'fct_service_invoices', N'payment_to_date'),
                                   (N'fct_service_invoices', N'quantity'),
                                   (N'fct_service_invoices', N'price'),
                                   (N'fct_service_invoices', N'vat_amount'),
                                   (N'fct_service_invoices', N'price_before_discount'),
                                   (N'fct_service_invoices', N'cost'),
                                   (N'fct_service_orders', N'total_labour_cost'),
                                   (N'fct_service_orders', N'repair_time'),
                                   (N'fct_service_orders', N'quantity'),
                                   (N'fct_service_orders', N'price'),
                                   (N'fct_service_orders', N'vat_amount'),
                                   (N'fct_service_orders', N'price_before_discount'),
                                   (N'fct_service_orders', N'cost'),
                                   (N'fct_till_credits', N'quantity'),
                                   (N'fct_till_credits', N'price'),
                                   (N'fct_till_credits', N'vat_amount'),
                                   (N'fct_till_credits', N'cost'),
                                   (N'fct_till_credits', N'price_before_discount'),
                                   (N'fct_till_invoices', N'quantity'),
                                   (N'fct_till_invoices', N'price'),
                                   (N'fct_till_invoices', N'vat_amount'),
                                   (N'fct_till_invoices', N'cost'),
                                   (N'fct_till_invoices', N'price_before_discount'),
                                   (N'fct_used_bikes_memo', N'retail_price'),
                                   (N'fct_used_bikes_memo', N'cost_price'),
                                   (N'fct_used_bikes_memo', N'sale_price'),
                                   (N'fct_used_bikes_memo', N'sold_price'),
                                   (N'fct_used_bikes_memo', N'sold_payment_amount'),
                                   (N'fct_used_bikes_memo', N'service_cost_price'),
                                   (N'fct_xero_bank_transaction_credits', N'amount'),
                                   (N'fct_xero_bank_transaction_credits', N'tax_amount'),
                                   (N'fct_xero_bank_transaction_debits', N'amount'),
                                   (N'fct_xero_bank_transaction_debits', N'tax_amount');

CREATE TABLE #mart_text_targets (
    table_name  sysname      NOT NULL,
    column_name sysname      NOT NULL,
    target_type VARCHAR (12) NOT NULL,
    PRIMARY KEY (table_name, column_name)
);

-- Pseudonymize personal and company names, preserve email equality, and null phone numbers.
INSERT  INTO #mart_text_targets (
    table_name,
    column_name,
    target_type
)
VALUES                          (N'dim_customer', N'customer_name', 'person'),
                                (N'dim_customer', N'company', 'company'),
                                (N'dim_customer', N'email', 'email'),
                                (N'dim_customer', N'web_first_name', 'first'),
                                (N'dim_customer', N'web_last_name', 'last'),
                                (N'dim_customer', N'web_company', 'company'),
                                (N'dim_customer', N'web_phone', 'phone'),
                                (N'dim_employee', N'employee_name', 'person'),
                                (N'fct_exchange_emails_with_customer', N'name', 'person'),
                                (N'fct_exchange_emails_with_customer', N'address', 'email'),
                                (N'fct_exchange_emails_with_customer', N'source_mailbox_upn', 'email'),
                                (N'fct_xero_bank_transaction_credits', N'contact_name', 'person'),
                                (N'fct_xero_bank_transaction_debits', N'contact_name', 'person');

-- Fail closed if any explicit target is missing or has an unexpected SQL type.
IF EXISTS (SELECT 1
           FROM   #mart_numeric_targets AS target
                  LEFT OUTER JOIN
                  sys.schemas AS schema_info
                  ON schema_info.name = N'marts'
                  LEFT OUTER JOIN
                  sys.tables AS table_info
                  ON table_info.schema_id = schema_info.schema_id
                     AND table_info.name = target.table_name
                  LEFT OUTER JOIN
                  sys.columns AS column_info
                  ON column_info.object_id = table_info.object_id
                     AND column_info.name = target.column_name
           WHERE  column_info.column_id IS NULL)
    BEGIN
        THROW 51101, 'Scrub refused: a numeric target is missing from the mart schema.', 1;
    END

IF EXISTS (SELECT 1
           FROM   #mart_numeric_targets AS target
                  INNER JOIN
                  sys.schemas AS schema_info
                  ON schema_info.name = N'marts'
                  INNER JOIN
                  sys.tables AS table_info
                  ON table_info.schema_id = schema_info.schema_id
                     AND table_info.name = target.table_name
                  INNER JOIN
                  sys.columns AS column_info
                  ON column_info.object_id = table_info.object_id
                     AND column_info.name = target.column_name
                  INNER JOIN
                  sys.types AS type_info
                  ON type_info.user_type_id = column_info.user_type_id
           WHERE  type_info.name NOT IN (N'bigint', N'int', N'smallint', N'tinyint', N'decimal', N'numeric', N'money', N'smallmoney', N'float', N'real'))
    BEGIN
        THROW 51102, 'Scrub refused: a numeric target has an unexpected SQL type.', 1;
    END

IF EXISTS (SELECT 1
           FROM   #mart_text_targets AS target
                  LEFT OUTER JOIN
                  sys.schemas AS schema_info
                  ON schema_info.name = N'marts'
                  LEFT OUTER JOIN
                  sys.tables AS table_info
                  ON table_info.schema_id = schema_info.schema_id
                     AND table_info.name = target.table_name
                  LEFT OUTER JOIN
                  sys.columns AS column_info
                  ON column_info.object_id = table_info.object_id
                     AND column_info.name = target.column_name
           WHERE  column_info.column_id IS NULL)
    BEGIN
        THROW 51103, 'Scrub refused: a text target is missing from the mart schema.', 1;
    END

IF EXISTS (SELECT 1
           FROM   #mart_text_targets AS target
                  INNER JOIN
                  sys.schemas AS schema_info
                  ON schema_info.name = N'marts'
                  INNER JOIN
                  sys.tables AS table_info
                  ON table_info.schema_id = schema_info.schema_id
                     AND table_info.name = target.table_name
                  INNER JOIN
                  sys.columns AS column_info
                  ON column_info.object_id = table_info.object_id
                     AND column_info.name = target.column_name
                  INNER JOIN
                  sys.types AS type_info
                  ON type_info.user_type_id = column_info.user_type_id
           WHERE  type_info.name NOT IN (N'char', N'varchar', N'nchar', N'nvarchar', N'text', N'ntext'))
    BEGIN
        THROW 51104, 'Scrub refused: a text target has an unexpected SQL type.', 1;
    END

-- Protect primary/unique keys and declared foreign-key columns from accidental allowlist changes.
IF EXISTS (SELECT 1
           FROM   (SELECT schema_info.schema_id,
                          table_info.object_id,
                          column_info.column_id
                   FROM   #mart_numeric_targets AS target
                          INNER JOIN
                          sys.schemas AS schema_info
                          ON schema_info.name = N'marts'
                          INNER JOIN
                          sys.tables AS table_info
                          ON table_info.schema_id = schema_info.schema_id
                             AND table_info.name = target.table_name
                          INNER JOIN
                          sys.columns AS column_info
                          ON column_info.object_id = table_info.object_id
                             AND column_info.name = target.column_name
                   UNION ALL
                   SELECT schema_info.schema_id,
                          table_info.object_id,
                          column_info.column_id
                   FROM   #mart_text_targets AS target
                          INNER JOIN
                          sys.schemas AS schema_info
                          ON schema_info.name = N'marts'
                          INNER JOIN
                          sys.tables AS table_info
                          ON table_info.schema_id = schema_info.schema_id
                             AND table_info.name = target.table_name
                          INNER JOIN
                          sys.columns AS column_info
                          ON column_info.object_id = table_info.object_id
                             AND column_info.name = target.column_name) AS targets
           WHERE  EXISTS (SELECT 1
                          FROM   sys.indexes AS index_info
                                 INNER JOIN
                                 sys.index_columns AS index_column
                                 ON index_column.object_id = index_info.object_id
                                    AND index_column.index_id = index_info.index_id
                          WHERE  index_info.object_id = targets.object_id
                                 AND index_info.is_unique = 1
                                 AND index_column.column_id = targets.column_id
                                 AND index_column.is_included_column = 0)
                  OR EXISTS (SELECT 1
                             FROM   sys.foreign_key_columns AS foreign_key_column
                             WHERE  foreign_key_column.parent_object_id = targets.object_id
                                    AND foreign_key_column.parent_column_id = targets.column_id))
    BEGIN
        THROW 51105, 'Scrub refused: a target is part of a primary/unique key or declared foreign key.', 1;
    END

-- Print the exact target list without scanning or changing permanent mart data.
SELECT   N'numeric measure' AS target_type,
         table_name,
         column_name
FROM     #mart_numeric_targets
UNION ALL
SELECT   target_type,
         table_name,
         column_name
FROM     #mart_text_targets
ORDER BY target_type, table_name, column_name;

IF @apply_changes = 0
    BEGIN
        PRINT 'Preview only. Review the target list, then set @apply_changes = 1 to apply the scrub.';
        RETURN;
    END

-- Build one shared pseudonym map so equal normalized customer and Exchange email values remain equal.
CREATE TABLE #mart_email_values (
    normalized_email NVARCHAR (320) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY
);

CREATE TABLE #mart_email_map (
    normalized_email NVARCHAR (320) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
    fake_email       NVARCHAR (64)  NOT NULL UNIQUE
);

DECLARE @table_name AS sysname;

DECLARE @column_name AS sysname;

DECLARE @target_type AS VARCHAR (12);

DECLARE @sql AS NVARCHAR (MAX);

DECLARE email_value_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   table_name,
                 column_name
        FROM     #mart_text_targets
        WHERE    target_type = 'email'
        ORDER BY table_name, column_name;

OPEN email_value_cursor;

FETCH NEXT FROM email_value_cursor INTO @table_name, @column_name;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'INSERT INTO #mart_email_values (normalized_email) ' + N'SELECT DISTINCT source_value.normalized_email ' + N'FROM (SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N'))), N'' '', N'''')) COLLATE DATABASE_DEFAULT AS normalized_email ' + N'FROM [marts].' + QUOTENAME(@table_name) + N' AS t ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL ' + N'AND LEN(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')) <= 320) AS source_value ' + N'WHERE source_value.normalized_email <> N'''' ' + N'AND NOT EXISTS (SELECT 1 FROM #mart_email_values AS existing_value WHERE existing_value.normalized_email = source_value.normalized_email);';
        EXECUTE sys.sp_executesql @sql;
        FETCH NEXT FROM email_value_cursor INTO @table_name, @column_name;
    END

CLOSE email_value_cursor;

DEALLOCATE email_value_cursor;

WITH ranked_email
AS   (SELECT normalized_email,
             ROW_NUMBER() OVER (ORDER BY normalized_email) AS email_number
      FROM   #mart_email_values)
INSERT INTO #mart_email_map (
    normalized_email,
    fake_email
)
SELECT normalized_email,
       CASE WHEN normalized_email LIKE N'%@%.%' THEN CONCAT(N'contact', RIGHT(REPLICATE(N'0', 12) + CONVERT (NVARCHAR (20), email_number), 12), N'@synthetic.invalid') ELSE CONCAT(N'contact', RIGHT(REPLICATE(N'0', 12) + CONVERT (NVARCHAR (20), email_number), 12), N'.invalid') END
FROM   ranked_email;

-- Create stable-in-this-run, readable replacement names without persisting a source-to-fake mapping.
CREATE TABLE #mart_name_pool (
    name_number INT           NOT NULL PRIMARY KEY,
    first_name  NVARCHAR (30) NOT NULL,
    last_name   NVARCHAR (30) NOT NULL
);

INSERT  INTO #mart_name_pool (
    name_number,
    first_name,
    last_name
)
VALUES                       (1, N'Avery', N'Morgan'),
                             (2, N'Blake', N'Taylor'),
                             (3, N'Casey', N'Jordan'),
                             (4, N'Dakota', N'Parker'),
                             (5, N'Elliot', N'Riley'),
                             (6, N'Finley', N'Quinn'),
                             (7, N'Harper', N'Rowan'),
                             (8, N'Jamie', N'Hayes'),
                             (9, N'Kai', N'Bennett'),
                             (10, N'Logan', N'Bailey'),
                             (11, N'Morgan', N'Campbell'),
                             (12, N'Noel', N'Kennedy'),
                             (13, N'Peyton', N'Reese'),
                             (14, N'Rory', N'Brooks'),
                             (15, N'Sage', N'Foster'),
                             (16, N'Skyler', N'Gray'),
                             (17, N'Taylor', N'Hayden'),
                             (18, N'Winter', N'Lane'),
                             (19, N'Emerson', N'Wells'),
                             (20, N'Robin', N'Blair');

CREATE TABLE #mart_name_values (
    target_type     VARCHAR (12)   NOT NULL,
    normalized_name NVARCHAR (400) COLLATE DATABASE_DEFAULT NOT NULL,
    PRIMARY KEY (target_type, normalized_name)
);

DECLARE name_value_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   table_name,
                 column_name,
                 target_type
        FROM     #mart_text_targets
        WHERE    target_type IN ('first', 'last', 'person', 'company')
        ORDER BY table_name, column_name;

OPEN name_value_cursor;

FETCH NEXT FROM name_value_cursor INTO @table_name, @column_name, @target_type;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'INSERT INTO #mart_name_values (target_type, normalized_name) ' + N'SELECT DISTINCT @group_name, source_value.normalized_name ' + N'FROM (SELECT LOWER(LTRIM(RTRIM(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')))) COLLATE DATABASE_DEFAULT AS normalized_name ' + N'FROM [marts].' + QUOTENAME(@table_name) + N' AS t ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL ' + N'AND LEN(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')) <= 400) AS source_value ' + N'WHERE source_value.normalized_name <> N'''' ' + N'AND NOT EXISTS (SELECT 1 FROM #mart_name_values AS existing_value ' + N'WHERE existing_value.target_type = @group_name AND existing_value.normalized_name = source_value.normalized_name);';
        EXECUTE sys.sp_executesql @sql, N'@group_name varchar(12)', @group_name = @target_type;
        FETCH NEXT FROM name_value_cursor INTO @table_name, @column_name, @target_type;
    END

CLOSE name_value_cursor;

DEALLOCATE name_value_cursor;

CREATE TABLE #mart_name_map (
    target_type     VARCHAR (12)   NOT NULL,
    normalized_name NVARCHAR (400) COLLATE DATABASE_DEFAULT NOT NULL,
    fake_value      NVARCHAR (128) NOT NULL,
    PRIMARY KEY (target_type, normalized_name)
);

WITH ranked_name
AS   (SELECT target_type,
             normalized_name,
             ROW_NUMBER() OVER (PARTITION BY target_type ORDER BY normalized_name) AS name_number
      FROM   #mart_name_values)
INSERT INTO #mart_name_map (
    target_type,
    normalized_name,
    fake_value
)
SELECT ranked_name.target_type,
       ranked_name.normalized_name,
       CASE ranked_name.target_type WHEN 'first' THEN CONCAT(name_pool.first_name, N' ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) WHEN 'last' THEN CONCAT(name_pool.last_name, N' ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) WHEN 'company' THEN CONCAT(N'Synthetic Company ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) ELSE CONCAT(name_pool.first_name, N' ', name_pool.last_name, N' ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) END
FROM   ranked_name
       INNER JOIN
       #mart_name_pool AS name_pool
       ON name_pool.name_number = ((ranked_name.name_number - 1) % 20) + 1;

-- Update name fields together so repeated values receive the same pseudonym.
DECLARE text_update_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   table_name,
                 column_name,
                 target_type
        FROM     #mart_text_targets
        WHERE    target_type IN ('first', 'last', 'person', 'company')
        ORDER BY table_name, column_name;

BEGIN TRY
    BEGIN TRANSACTION;
    OPEN text_update_cursor;
    FETCH NEXT FROM text_update_cursor INTO @table_name, @column_name, @target_type;
    WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @sql = N'UPDATE t SET ' + QUOTENAME(@column_name) + N' = name_map.fake_value ' + N'FROM [marts].' + QUOTENAME(@table_name) + N' AS t ' + N'INNER JOIN #mart_name_map AS name_map ON name_map.target_type = @group_name ' + N'AND name_map.normalized_name = LOWER(LTRIM(RTRIM(CONVERT(nvarchar(400), t.' + QUOTENAME(@column_name) + N')))) COLLATE DATABASE_DEFAULT ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL ' + N'AND LEN(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')) <= 400;';
            EXECUTE sys.sp_executesql @sql, N'@group_name varchar(12)', @group_name = @target_type;
            FETCH NEXT FROM text_update_cursor INTO @table_name, @column_name, @target_type;
        END
    CLOSE text_update_cursor;
    DEALLOCATE text_update_cursor;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF CURSOR_STATUS('local', 'text_update_cursor') >= 0
        CLOSE text_update_cursor;
    IF CURSOR_STATUS('local', 'text_update_cursor') > -3
        DEALLOCATE text_update_cursor;
    IF @@TRANCOUNT > 0
        ROLLBACK;
    THROW;
END CATCH

-- Pseudonymize both customer email and mail-address fields from the same normalized mapping.
DECLARE email_update_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   table_name,
                 column_name
        FROM     #mart_text_targets
        WHERE    target_type = 'email'
        ORDER BY table_name, column_name;

BEGIN TRY
    BEGIN TRANSACTION;
    OPEN email_update_cursor;
    FETCH NEXT FROM email_update_cursor INTO @table_name, @column_name;
    WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @sql = N'UPDATE t SET ' + QUOTENAME(@column_name) + N' = email_map.fake_email ' + N'FROM [marts].' + QUOTENAME(@table_name) + N' AS t ' + N'INNER JOIN #mart_email_map AS email_map ' + N'ON email_map.normalized_email = LOWER(REPLACE(LTRIM(RTRIM(CONVERT(nvarchar(320), t.' + QUOTENAME(@column_name) + N'))), N'' '', N'''')) COLLATE DATABASE_DEFAULT ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL ' + N'AND LEN(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')) <= 320;';
            EXECUTE sys.sp_executesql @sql;
            FETCH NEXT FROM email_update_cursor INTO @table_name, @column_name;
        END
    CLOSE email_update_cursor;
    DEALLOCATE email_update_cursor;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF CURSOR_STATUS('local', 'email_update_cursor') >= 0
        CLOSE email_update_cursor;
    IF CURSOR_STATUS('local', 'email_update_cursor') > -3
        DEALLOCATE email_update_cursor;
    IF @@TRANCOUNT > 0
        ROLLBACK;
    THROW;
END CATCH

-- Phone data is nulled instead of being replaced with plausible contact details.
SET @sql = N'UPDATE [marts].[dim_customer] SET [web_phone] = NULL WHERE [web_phone] IS NOT NULL;';

BEGIN TRY
    BEGIN TRANSACTION;
    EXECUTE sys.sp_executesql @sql;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;
    THROW;
END CATCH

-- Vary only allowlisted measures; unchanged zero and NULL values remain as-is.
DECLARE @set_clause AS NVARCHAR (MAX);

DECLARE @where_clause AS NVARCHAR (MAX);

DECLARE numeric_table_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   DISTINCT table_name
        FROM     #mart_numeric_targets
        ORDER BY table_name;

OPEN numeric_table_cursor;

FETCH NEXT FROM numeric_table_cursor INTO @table_name;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @set_clause = STRING_AGG(CONVERT (NVARCHAR (MAX), QUOTENAME(target.column_name) + N' = CASE WHEN t.' + QUOTENAME(target.column_name) + N' IS NULL OR t.' + QUOTENAME(target.column_name) + N' = 0 THEN t.' + QUOTENAME(target.column_name) + N' ELSE COALESCE(TRY_CONVERT(' + CASE WHEN type_info.name IN (N'decimal', N'numeric') THEN CONCAT(type_info.name, N'(', column_info.precision, N',', column_info.scale, N')') ELSE type_info.name END + N', ROUND(CONVERT(float, t.' + QUOTENAME(target.column_name) + N') * (0.90 + ((CONVERT(bigint, CHECKSUM(NEWID())) & 2147483647) % 2001) / 10000.0), ' + CONVERT (NVARCHAR (3), CASE WHEN type_info.name IN (N'decimal', N'numeric') THEN column_info.scale WHEN type_info.name IN (N'money', N'smallmoney') THEN 4 WHEN type_info.name IN (N'float', N'real') THEN 8 ELSE 0 END) + N')), t.' + QUOTENAME(target.column_name) + N') END'), N', '),
               @where_clause = STRING_AGG(CONVERT (NVARCHAR (MAX), N'(t.' + QUOTENAME(target.column_name) + N' IS NOT NULL AND t.' + QUOTENAME(target.column_name) + N' <> 0)'), N' OR ')
        FROM   #mart_numeric_targets AS target
               INNER JOIN
               sys.schemas AS schema_info
               ON schema_info.name = N'marts'
               INNER JOIN
               sys.tables AS table_info
               ON table_info.schema_id = schema_info.schema_id
                  AND table_info.name = target.table_name
               INNER JOIN
               sys.columns AS column_info
               ON column_info.object_id = table_info.object_id
                  AND column_info.name = target.column_name
               INNER JOIN
               sys.types AS type_info
               ON type_info.user_type_id = column_info.user_type_id
        WHERE  target.table_name = @table_name;
        SET @sql = N'UPDATE t SET ' + @set_clause + N' FROM [marts].' + QUOTENAME(@table_name) + N' AS t WHERE ' + @where_clause + N';';
        BEGIN TRY
            BEGIN TRANSACTION;
            EXECUTE sys.sp_executesql @sql;
            COMMIT TRANSACTION;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0
                ROLLBACK;
            CLOSE numeric_table_cursor;
            DEALLOCATE numeric_table_cursor;
            THROW;
        END CATCH
        PRINT CONCAT('Scrambled [marts].', QUOTENAME(@table_name), '.');
        FETCH NEXT FROM numeric_table_cursor INTO @table_name;
    END

CLOSE numeric_table_cursor;

DEALLOCATE numeric_table_cursor;

PRINT 'Synthetic mart scrub completed. Keys, codes, dates, flags, and row counts were not intentionally changed.';