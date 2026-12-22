-- Seeds meta.source_table_config: the list of source tables the ingestion pipelines copy into lh_bronze.
-- Runs before AND after every DACPAC publish (pre_deployment.sql and post_deployment.sql). Before: so the ingestion
-- pipelines get their config even when the publish later fails on views over a not-yet-loaded lh_bronze. After: so a
-- brand-new warehouse is seeded once its table exists. Idempotent: updates existing rows,
-- inserts new ones, never deletes. To stop loading a table set is_enabled = 0 rather than removing its row.
--
-- To add a table: add one row below. source_query is only needed when the copy must join another table
-- (it must be a SELECT with no WHERE clause; the pipeline appends the incremental watermark filter).
-- Guard: on the very first publish to a new warehouse the pre-deployment run happens before the table exists
IF OBJECT_ID(N'[meta].[source_table_config]', N'U') IS NOT NULL
    BEGIN
        -- A failed earlier run in the same session leaves the temp table behind; clear it so a re-run starts clean
        DROP TABLE IF EXISTS #seed_source_table_config;
        -- Text columns declare the warehouse collation explicitly: Fabric temp tables default to SQL_Latin1_General_CP1_CI_AS,
        -- which cannot be compared with the warehouse's Latin1_General_100_CI_AS_KS_WS_SC_UTF8 columns (Msg 468)
        CREATE TABLE #seed_source_table_config (
            [source_system]    VARCHAR (50)   COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NOT NULL,
            [source_schema]    VARCHAR (128)  COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NOT NULL,
            [source_table]     VARCHAR (128)  COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NOT NULL,
            [target_schema]    VARCHAR (128)  COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NOT NULL,
            [target_table]     VARCHAR (128)  COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NOT NULL,
            [is_incremental]   BIT            NOT NULL,
            [primary_key]      VARCHAR (400)  COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NULL,
            [watermark_column] VARCHAR (128)  COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NULL,
            [source_query]     VARCHAR (4000) COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 NULL,
            [is_enabled]       BIT            NOT NULL
        )
        WITH (-- Distributed temp table: the default (non-distributed) kind cannot be joined to warehouse tables in the
        -- UPDATE/INSERT below and fails with Msg 15816 "not supported in distributed processing mode"
        DISTRIBUTION = ROUND_ROBIN);
        INSERT  INTO #seed_source_table_config (
            [source_system],
            [source_schema],
            [source_table],
            [target_schema],
            [target_table],
            [is_incremental],
            [primary_key],
            [watermark_column],
            [source_query],
            [is_enabled]
        )
        VALUES                                 -- ERP (CCData) incremental headers: upsert rows modified since the last load
                                               ('erp', 'dbo', 'Customer', 'raw_ccdata', 'Customer', 1, 'CustomerCode', 'row_modified_datetime', NULL, 1),
                                               ('erp', 'dbo', 'InvoiceHeader', 'raw_ccdata', 'InvoiceHeader', 1, 'TransType,InvoiceNo', 'row_modified_datetime', NULL, 1),
                                               ('erp', 'dbo', 'Products', 'raw_ccdata', 'Products', 1, 'ModelNo', 'row_modified_datetime', NULL, 1),
                                               ('erp', 'dbo', 'Repairs', 'raw_ccdata', 'Repairs', 1, 'FaultNo', 'row_modified_datetime', NULL, 1),
                                               -- Stock is read through op.vw_fabric_stock (CCData; script in data_platform/admin/ccdata/vw_fabric_stock.sql): same rows,
                                               -- but its three column names with spaces are renamed, because Fabric's Lakehouse upsert cannot handle such names
                                               ('erp', 'op', 'vw_fabric_stock', 'raw_ccdata', 'Stock', 1, 'StockCode', 'row_modified_datetime', NULL, 1),
                                               ('erp', 'dbo', 'SundryHeader', 'raw_ccdata', 'SundryHeader', 1, 'TransType,InvoiceNo', 'row_modified_datetime', NULL, 1),
                                               -- ERP incremental detail lines: no modified date of their own, so they take the header's
                                               -- row_modified_datetime through a join (carried into bronze as the watermark column)
                                               ('erp', 'dbo', 'InvoiceDetails', 'raw_ccdata', 'InvoiceDetails', 1, 'TransType,InvoiceNo,GroupSeqNo', 'h.row_modified_datetime', 'SELECT d.[TransType], d.[InvoiceNo], d.[StockCode], d.[Price], d.[Qty], d.[VATValue], d.[ReturnToStock], d.[Cost], d.[Description], d.[Reason], d.[GroupSeqNo], d.[QtyTaken], d.[AnalysisDept], d.[OrigPrice], d.[OrigVATValue], d.[Credited], d.[CreditNo], d.[TaxCode], d.[StockPrice], d.[SiteNo], d.[StockLocation], d.[DiscountApprovedBy], d.[MultiBuyDiscount], d.[BrakeSetup], h.[row_modified_datetime] FROM dbo.InvoiceDetails d INNER JOIN dbo.InvoiceHeader h ON d.InvoiceNo = h.InvoiceNo AND d.TransType = h.TransType', 1),
                                               ('erp', 'dbo', 'RepairsDetails', 'raw_ccdata', 'RepairsDetails', 1, 'FaultNo,GroupSeqNo', 'h.row_modified_datetime', 'SELECT d.[FaultNo], d.[StockCode], d.[Description], d.[Qty], d.[CostPrice], d.[SellPrice], d.[GroupSeqNo], d.[SiteNo], d.[StockLocation], d.[Credited], d.[CreditNo], d.[Broken], d.[Reason], d.[ItemType], d.[RequestID], d.[DiscountApprovedBy], d.[MultiBuyDiscount], d.[StockPrice], d.[TaxCode], d.[QtyTaken], h.[row_modified_datetime] FROM dbo.RepairsDetails d INNER JOIN dbo.Repairs h ON d.FaultNo = h.FaultNo', 1),
                                               ('erp', 'dbo', 'SundryDetails', 'raw_ccdata', 'SundryDetails', 1, 'TransType,InvoiceNo,GroupSeqNo', 'h.row_modified_datetime', 'SELECT d.[TransType], d.[InvoiceNo], d.[StockCode], d.[Price], d.[Qty], d.[VATValue], d.[Cost], d.[Description], d.[GroupSeqNo], d.[AnalysisDept], d.[TaxCode], d.[StockPrice], d.[SiteNo], d.[StockLocation], d.[RefundItem], d.[MultiBuyDiscount], d.[Reason], h.[row_modified_datetime] FROM dbo.SundryDetails d INNER JOIN dbo.SundryHeader h ON d.InvoiceNo = h.InvoiceNo AND d.TransType = h.TransType', 1),
                                               -- ERP full-refresh tables: overwritten on every load
                                               ('erp', 'dbo', 'SaleOrderHeader', 'raw_ccdata', 'SaleOrderHeader', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'SaleOrderDetails', 'raw_ccdata', 'SaleOrderDetails', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'StockCountedLocations', 'raw_ccdata', 'StockCountedLocations', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'Quotations', 'raw_ccdata', 'Quotations', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'QuotationDetails', 'raw_ccdata', 'QuotationDetails', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'PurchaseOrderHeader', 'raw_ccdata', 'PurchaseOrderHeader', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'PurchaseOrderDetails', 'raw_ccdata', 'PurchaseOrderDetails', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'CustomerPhoneNo', 'raw_ccdata', 'CustomerPhoneNo', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'UsedBikes', 'raw_ccdata', 'UsedBikes', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'AdminUsers', 'raw_ccdata', 'AdminUsers', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'Events', 'raw_ccdata', 'Events', 0, NULL, NULL, NULL, 1),
                                               ('erp', 'dbo', 'Makes', 'raw_ccdata', 'Makes', 0, NULL, NULL, NULL, 1),
                                               -- Web DB (Css2): full refresh every run, as in the ADF Web SQL Server pipeline
                                               ('web', 'dbo', 'customers', 'raw_css2', 'customers', 0, NULL, NULL, NULL, 1),
                                               ('web', 'dbo', 'products', 'raw_css2', 'products', 0, NULL, NULL, NULL, 1),
                                               ('web', 'op', 'ItemGroupings_T', 'raw_css2', 'ItemGroupings_T', 0, NULL, NULL, NULL, 1),
                                               ('web', 'op', 'ProductOptions_T', 'raw_css2', 'ProductOptions_T', 0, NULL, NULL, NULL, 1),
                                               -- categories_products was missing from the ADF Web SQL Server list, so Azure's copy was always empty
                                               ('web', 'dbo', 'categories_products', 'raw_css2', 'categories_products', 0, NULL, NULL, NULL, 1),
                                               -- Google BigQuery, source_schema = BigQuery dataset. Incremental tables are upserted on their key, re-fetching a
                                               -- window before the last load (pl_ingest_google: Merchant Center 4 days as in ADF, Ads 30 days for late conversions);
                                               -- watermark_column is the date column the window filters on. Full refresh for the small ads tables.
                                               ('google', 'google_ads_staging', 'ads_AccountBasicStats_5605924582', 'raw_google', 'ads_AccountBasicStats_5605924582', 0, NULL, NULL, 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_AccountBasicStats_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_AccountConversionStats_5605924582', 'raw_google', 'ads_AccountConversionStats_5605924582', 0, NULL, NULL, 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_AccountConversionStats_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_AccountStats_5605924582', 'raw_google', 'ads_AccountStats_5605924582', 0, NULL, NULL, 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_AccountStats_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_AssetGroup_5605924582', 'raw_google', 'ads_AssetGroup_5605924582', 0, NULL, NULL, 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_AssetGroup_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_BudgetStats_5605924582', 'raw_google', 'ads_BudgetStats_5605924582', 0, NULL, NULL, 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_BudgetStats_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_CampaignConversionStats_5605924582', 'raw_google', 'ads_CampaignConversionStats_5605924582', 1, 'segments_date,campaign_id,segments_ad_network_type,segments_conversion_action,segments_conversion_attribution_event_type,segments_slot', 'segments_date', 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_CampaignConversionStats_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_CampaignLabel_5605924582', 'raw_google', 'ads_CampaignLabel_5605924582', 0, NULL, NULL, 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_CampaignLabel_5605924582`', 1),
                                               ('google', 'google_ads_staging', 'ads_CampaignStats_5605924582', 'raw_google', 'ads_CampaignStats_5605924582', 1, 'segments_date,campaign_id,segments_ad_network_type,segments_click_type,segments_device', 'segments_date', 'SELECT * FROM `silicon-reason-474320-g2.google_ads_staging.ads_CampaignStats_5605924582`', 1),
                                               ('google', 'merchant_centre_staging', 'vw_daily_product_performance', 'raw_google', 'vw_daily_product_performance', 1, 'partition_date,offer_id,destination', 'partition_date', 'SELECT * FROM `silicon-reason-474320-g2.merchant_centre_staging.vw_daily_product_performance`', 1),
                                               ('google', 'merchant_centre_staging', 'vw_PriceCompetitiveness', 'raw_google', 'vw_PriceCompetitiveness', 1, 'partition_date,id,report_country_code', 'partition_date', 'SELECT * FROM `silicon-reason-474320-g2.merchant_centre_staging.vw_PriceCompetitiveness`', 1),
                                               ('google', 'merchant_centre_staging', 'vw_PriceInsights', 'raw_google', 'vw_PriceInsights', 1, 'partition_date,id', 'partition_date', 'SELECT * FROM `silicon-reason-474320-g2.merchant_centre_staging.vw_PriceInsights`', 1);
        -- Refresh rows that already exist (matched on source system + target table)
        UPDATE c
        SET    c.[source_schema]    = s.[source_schema],
               c.[source_table]     = s.[source_table],
               c.[target_schema]    = s.[target_schema],
               c.[is_incremental]   = s.[is_incremental],
               c.[primary_key]      = s.[primary_key],
               c.[watermark_column] = s.[watermark_column],
               c.[source_query]     = s.[source_query],
               c.[is_enabled]       = s.[is_enabled]
        FROM   [meta].[source_table_config] AS c
               INNER JOIN
               #seed_source_table_config AS s
               ON s.[source_system] = c.[source_system]
                  AND s.[target_table] = c.[target_table];
        -- Add rows that are new in this file
        INSERT INTO [meta].[source_table_config] (
            [source_system],
            [source_schema],
            [source_table],
            [target_schema],
            [target_table],
            [is_incremental],
            [primary_key],
            [watermark_column],
            [source_query],
            [is_enabled]
        )
        SELECT s.[source_system],
               s.[source_schema],
               s.[source_table],
               s.[target_schema],
               s.[target_table],
               s.[is_incremental],
               s.[primary_key],
               s.[watermark_column],
               s.[source_query],
               s.[is_enabled]
        FROM   #seed_source_table_config AS s
        WHERE  NOT EXISTS (SELECT 1
                           FROM   [meta].[source_table_config] AS c
                           WHERE  c.[source_system] = s.[source_system]
                                  AND c.[target_table] = s.[target_table]);
        DROP TABLE #seed_source_table_config; -- session temp table only; no user data affected
    END