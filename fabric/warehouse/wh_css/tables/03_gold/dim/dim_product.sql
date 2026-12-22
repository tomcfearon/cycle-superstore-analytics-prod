-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_product] (
    [product_key]                    VARCHAR (52)    NOT NULL,
    [stock_code]                     VARCHAR (50)    NULL,
    [brand]                          VARCHAR (255)   NULL,
    [erp_brand]                      VARCHAR (255)   NULL,
    [erp_status]                     VARCHAR (20)    NULL,
    [title]                          VARCHAR (255)   NULL,
    [product_group_title]            VARCHAR (255)   NULL,
    [category]                       VARCHAR (255)   NULL,
    [subcategory]                    VARCHAR (255)   NULL,
    [retail_price]                   DECIMAL (18, 2) NULL,
    [cost_price]                     DECIMAL (18, 2) NULL,
    [average_cost_price]             DECIMAL (18, 2) NULL,
    [selling_price_1]                DECIMAL (18, 2) NULL,
    [selling_price_2]                DECIMAL (18, 2) NULL,
    [selling_price_3]                DECIMAL (18, 2) NULL,
    [selling_price_4]                DECIMAL (18, 2) NULL,
    [selling_price_5]                DECIMAL (18, 2) NULL,
    [selling_price_6]                DECIMAL (18, 2) NULL,
    [selling_price_7]                DECIMAL (18, 2) NULL,
    [sale_price]                     DECIMAL (18, 2) NULL,
    [trade_sale_price]               DECIMAL (18, 2) NULL,
    [is_active]                      BIT             NULL,
    [is_on_web]                      BIT             NULL,
    [is_discontinued]                BIT             NULL,
    [web_is_active]                  BIT             NULL,
    [web_is_list_hidden]             BIT             NULL,
    [color]                          VARCHAR (50)    NULL,
    [size]                           VARCHAR (50)    NULL,
    [product_options_last_refreshed] DATETIME2 (0)   NULL,
    [item_groupings_last_refreshed]  DATETIME2 (0)   NULL,
    [store_db_title]                 VARCHAR (255)   NULL,
    [web_link]                       VARCHAR (2048)  NULL,
    [main_image_link]                VARCHAR (2048)  NULL,
    [additional_image_links]         varchar(max)  NULL,
    [web_category_path]              VARCHAR (1024)  NULL,
    [google_category]                VARCHAR (1024)  NULL,
    [html_details]                   varchar(max)  NULL,
    [gender]                         VARCHAR (10)    NULL,
    [item_material]                  VARCHAR (255)   NULL,
    -- Keep product_id as text because web and stock identifiers are alphanumeric keys.
    [product_id]                     VARCHAR (52)    NULL,
    [product_group_id]               INT             NULL,
    [web_price]                      DECIMAL (18, 2) NULL,
    [web_list_price]                 DECIMAL (18, 2) NULL,
    [extended_warehouse_quantity]    INT             NULL,
    [web_is_bike_product]            BIT             NULL,
    [model_year]                     VARCHAR (50)    NULL,
    [is_new]                         BIT             NULL,
    [stock_type]                     VARCHAR (20)    NULL,
    [bike_sundry]                    VARCHAR (10)    NULL,
    [bike_category]                  VARCHAR (30)    NULL,
    [electric_manual_sundry]         VARCHAR (10)    NULL,
    [main_bike_type]                 VARCHAR (30)    NULL,
    [category_type]                  VARCHAR (30)    NULL,
    [subcategory_type]               VARCHAR (255)   NULL,
    [variant_descriptor]             VARCHAR (255)   NULL, -- colour/size suffix stripped from ERP title vs. product group title
    [is_distribution]                BIT             NULL,
    [main_sundry_repairs]            VARCHAR (10)    NULL,
    -- Google Merchant Center pricing signals (latest partition per product)
    [benchmark_price]                DECIMAL (18, 2) NULL, -- market benchmark price from Price Competitiveness report
    [suggested_price]                DECIMAL (18, 2) NULL, -- suggested price from Price Insights report
    -- Derived presentation column
    [clean_product_name]             VARCHAR (500)   NULL, -- product_group_title with brand, category/subcategory type, and common bike-type phrases removed
    [row_modified_datetime]          DATETIME2 (0)   NULL, -- ERP-stamped DATETIME2(6); used as watermark for incremental loading
    -- Report labels (formerly DAX calculated columns in the semantic model); appended last so the publish adds them in place
    [distribution_label]             VARCHAR (20)    NULL, -- 'Distribution' / 'Retail'
    [discontinued_label]             VARCHAR (20)    NULL, -- 'Discontinued' / 'Active'
    [retail_price_band]              VARCHAR (50)    NULL, -- e.g. '€751 - €1,500'
    [retail_price_band_sort]         INT             NULL, -- 1-6, sort order for retail_price_band
    [web_link_display]               VARCHAR (20)    NULL  -- 'On Web' or NULL
);
GO
ALTER TABLE [marts].[dim_product]
    ADD CONSTRAINT [PK_dim_product] PRIMARY KEY NONCLUSTERED ([product_key]) NOT ENFORCED;
GO
