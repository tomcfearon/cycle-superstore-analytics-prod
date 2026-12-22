CREATE VIEW [int].[consolidated_product]
AS
-- Public contract keeps downstream joins stable while helper views own the internal logic.
SELECT product_key,
       stock_code,
       brand,
       erp_brand,
       title,
       product_group_title,
       category,
       subcategory,
       retail_price,
       cost_price,
       average_cost_price,
       selling_price_1,
       selling_price_2,
       selling_price_3,
       selling_price_4,
       selling_price_5,
       selling_price_6,
       selling_price_7,
       sale_price,
       trade_sale_price,
       is_active,
       is_on_web,
       is_discontinued,
       -- Translate the source ERP status codes into readable product status labels.
       CASE WHEN [status] = '*DSC'
                 OR [status] = '*DSC ' THEN 'Discontinued' WHEN [status] = '*WD ' THEN 'Write Down' WHEN [status] = '*AGD' THEN 'Aged' ELSE 'Current' END AS erp_status,
       web_is_active,
       web_is_list_hidden,
       color,
       size,
       product_options_last_refreshed,
       item_groupings_last_refreshed,
       store_db_title,
       web_link,
       main_image_link,
       additional_image_links,
       web_category_path,
       google_category,
       html_details,
       gender,
       item_material,
       web_product_id,
       web_parent_product_id,
       web_price,
       web_list_price,
       extended_warehouse_quantity,
       web_is_bike_product,
       model_year,
       is_new,
       stock_type,
       bike_sundry,
       bike_category,
       electric_manual_sundry,
       main_bike_type,
       category_type,
       subcategory_type,
       variant_descriptor,
       is_distribution,
       main_sundry_repairs,
       benchmark_price,
       suggested_price,
       clean_product_name,
       -- Report labels, moved here from the semantic model's DAX calculated columns (Direct Lake models cannot have them).
       -- Each one gives the same result as the DAX it replaces; flags are compared as BIT and prices at 2 decimals,
       -- exactly as marts.dim_product stores them, so NULLs and rounding behave the same as in the model.
       -- DAX: IF([Is Distribution] = TRUE(), "Distribution", "Retail")
       CASE WHEN CAST (is_distribution AS BIT) = 1 THEN 'Distribution' ELSE 'Retail' END AS distribution_label,
       -- DAX: IF([Is Discontinued] = TRUE(), "Discontinued", "Active")
       CASE WHEN CAST (is_discontinued AS BIT) = 1 THEN 'Discontinued' ELSE 'Active' END AS discontinued_label,
       -- DAX SWITCH on [Retail Price]; DAX treats a blank price as 0, so a NULL price falls in the first band (ISNULL)
       CASE WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 750 THEN N'€0 - €750'
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 1500 THEN N'€751 - €1,500'
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 3000 THEN N'€1,501 - €3,000'
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 5000 THEN N'€3,001 - €5,000'
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 10000 THEN N'€5,001 - €10,000'
            ELSE N'Over €10,000' END AS retail_price_band,
       -- Sort order for retail_price_band (same thresholds)
       CASE WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 750 THEN 1
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 1500 THEN 2
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 3000 THEN 3
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 5000 THEN 4
            WHEN ISNULL(CAST (retail_price AS DECIMAL (18, 2)), 0) <= 10000 THEN 5
            ELSE 6 END AS retail_price_band_sort,
       -- DAX: IF([Is On Web] = TRUE(), "On Web", BLANK())
       CASE WHEN CAST (is_on_web AS BIT) = 1 THEN 'On Web' END AS web_link_display,
       row_modified_datetime
FROM   [int].[product_consolidated_enriched];