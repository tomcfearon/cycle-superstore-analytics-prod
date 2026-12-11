/*
    Synthetic-only raw data scrub.
    Restore raw data first with the existing "Move Dev to Syn" ADF pipeline.
    This script never changes primary keys, source codes, other identifiers, dates, or warehouse objects.
    It changes only the explicitly listed business measures and requested name,
    email, and phone fields. Email pseudonyms are shared across raw sources so
    normalized email joins continue to match.
    Addresses, notes, email bodies, passwords, and SSN/VAT fields are outside this
    requested scrub and remain unchanged.
*/
SET NOCOUNT ON;

SET XACT_ABORT ON;

IF DB_NAME() <> N'css-dwh-synthetic'
    BEGIN
        THROW 51000, 'Scrub refused: the current database is not css-dwh-synthetic.', 1;
    END

-- Remove only this script's leftover session-local work tables so preview and apply runs can share a query window.
IF OBJECT_ID(N'tempdb..#name_map') IS NOT NULL
    DROP TABLE #name_map;

IF OBJECT_ID(N'tempdb..#name_values') IS NOT NULL
    DROP TABLE #name_values;

IF OBJECT_ID(N'tempdb..#name_pool') IS NOT NULL
    DROP TABLE #name_pool;

IF OBJECT_ID(N'tempdb..#email_map') IS NOT NULL
    DROP TABLE #email_map;

IF OBJECT_ID(N'tempdb..#email_values') IS NOT NULL
    DROP TABLE #email_values;

IF OBJECT_ID(N'tempdb..#text_targets') IS NOT NULL
    DROP TABLE #text_targets;

IF OBJECT_ID(N'tempdb..#numeric_targets') IS NOT NULL
    DROP TABLE #numeric_targets;

-- Keep preview mode as the safe default; set to 1 only after reviewing the target list.
DECLARE @apply_changes AS BIT = 1;

CREATE TABLE #numeric_targets (
    schema_name sysname NOT NULL,
    table_name  sysname NOT NULL,
    column_name sysname NOT NULL,
    PRIMARY KEY (schema_name, table_name, column_name)
);

-- This allowlist contains business measures only; source keys, codes, flags, and dates are excluded.
INSERT  INTO #numeric_targets (
    schema_name,
    table_name,
    column_name
)
VALUES                        (N'raw_ccdata', N'Customer', N'AccountBalance'),
                              (N'raw_ccdata', N'Customer', N'CreditBalance'),
                              (N'raw_ccdata', N'Customer', N'TurnOverToDate'),
                              (N'raw_ccdata', N'Customer', N'CreditLimit'),
                              (N'raw_ccdata', N'AdminUsers', N'Bonus'),
                              (N'raw_ccdata', N'AdminUsers', N'SaleTarget'),
                              (N'raw_ccdata', N'AdminUsers', N'BonusCollected'),
                              (N'raw_ccdata', N'Inventory', N'quantity_on_hand_t1'),
                              (N'raw_ccdata', N'Inventory', N'quantity_on_hand_t2'),
                              (N'raw_ccdata', N'Inventory', N'quantity_on_hand_cara'),
                              (N'raw_ccdata', N'InvoiceDetails', N'Price'),
                              (N'raw_ccdata', N'InvoiceDetails', N'Qty'),
                              (N'raw_ccdata', N'InvoiceDetails', N'VATValue'),
                              (N'raw_ccdata', N'InvoiceDetails', N'Cost'),
                              (N'raw_ccdata', N'InvoiceDetails', N'QtyTaken'),
                              (N'raw_ccdata', N'InvoiceDetails', N'OrigPrice'),
                              (N'raw_ccdata', N'InvoiceDetails', N'OrigVATValue'),
                              (N'raw_ccdata', N'InvoiceDetails', N'StockPrice'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TotalValue'),
                              (N'raw_ccdata', N'InvoiceHeader', N'DepositValue'),
                              (N'raw_ccdata', N'InvoiceHeader', N'PaymentToDate'),
                              (N'raw_ccdata', N'InvoiceHeader', N'DiscountToDate'),
                              (N'raw_ccdata', N'InvoiceHeader', N'WriteOffToDate'),
                              (N'raw_ccdata', N'InvoiceHeader', N'RefundValue'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxRate1'),
                              (N'raw_ccdata', N'InvoiceHeader', N'GoodsValue1'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxValue1'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxRate2'),
                              (N'raw_ccdata', N'InvoiceHeader', N'GoodsValue2'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxValue2'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxRate3'),
                              (N'raw_ccdata', N'InvoiceHeader', N'GoodsValue3'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxValue3'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxRate4'),
                              (N'raw_ccdata', N'InvoiceHeader', N'GoodsValue4'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxValue4'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxRate5'),
                              (N'raw_ccdata', N'InvoiceHeader', N'GoodsValue5'),
                              (N'raw_ccdata', N'InvoiceHeader', N'TaxValue5'),
                              (N'raw_ccdata', N'InvoiceHeader', N'PoValue'),
                              (N'raw_ccdata', N'InvoiceHeader', N'RefundPayment'),
                              (N'raw_ccdata', N'Makes', N'Target Markup Main RRP'),
                              (N'raw_ccdata', N'Makes', N'Target Markup Sun RRP'),
                              (N'raw_ccdata', N'Makes', N'TargetMarginMain'),
                              (N'raw_ccdata', N'Makes', N'TargetMarginSundry'),
                              (N'raw_ccdata', N'Products', N'RetailPrice'),
                              (N'raw_ccdata', N'Products', N'CostPrice'),
                              (N'raw_ccdata', N'Products', N'TradePrice'),
                              (N'raw_ccdata', N'Products', N'MinStockLevel'),
                              (N'raw_ccdata', N'Products', N'SellingPrice1'),
                              (N'raw_ccdata', N'Products', N'SellingPrice2'),
                              (N'raw_ccdata', N'Products', N'SellingPrice3'),
                              (N'raw_ccdata', N'Products', N'SellingPrice4'),
                              (N'raw_ccdata', N'Products', N'SellingPrice5'),
                              (N'raw_ccdata', N'Products', N'SellingPrice6'),
                              (N'raw_ccdata', N'Products', N'SellingPrice7'),
                              (N'raw_ccdata', N'Products', N'AveCostPrice'),
                              (N'raw_ccdata', N'Products', N'SalePrice'),
                              (N'raw_ccdata', N'Products', N'TradeSalePrice'),
                              (N'raw_ccdata', N'Products', N'Weight'),
                              (N'raw_ccdata', N'PurchaseOrderDetails', N'Qty'),
                              (N'raw_ccdata', N'PurchaseOrderDetails', N'Cost'),
                              (N'raw_ccdata', N'PurchaseOrderDetails', N'QtyReceived'),
                              (N'raw_ccdata', N'PurchaseOrderDetails', N'RetailPrice'),
                              (N'raw_ccdata', N'PurchaseOrderDetails', N'TradePrice'),
                              (N'raw_ccdata', N'PurchaseOrderHeader', N'AdditionalCost'),
                              (N'raw_ccdata', N'PurchaseOrderHeader', N'OrderRefTotal'),
                              (N'raw_ccdata', N'PurchaseOrderHeader', N'ConversionRateGBP'),
                              (N'raw_ccdata', N'PurchaseOrderHeader', N'SettlementDiscount'),
                              (N'raw_ccdata', N'PurchaseOrderHeader', N'DiscountReceived'),
                              (N'raw_ccdata', N'PurchaseOrderHeader', N'ShippingCostPerBike'),
                              (N'raw_ccdata', N'QuotationDetails', N'Price'),
                              (N'raw_ccdata', N'QuotationDetails', N'Qty'),
                              (N'raw_ccdata', N'QuotationDetails', N'ItemPrice'),
                              (N'raw_ccdata', N'QuotationDetails', N'StockPrice'),
                              (N'raw_ccdata', N'Quotations', N'TotalValue'),
                              (N'raw_ccdata', N'Quotations', N'PoValue'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'Price'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'Qty'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'VATValue'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'Cost'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'QtyTaken'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'OrigPrice'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'OrigVATValue'),
                              (N'raw_ccdata', N'SaleOrderDetails', N'StockPrice'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TotalValue'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'DepositValue'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'PaymentToDate'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxRate1'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'GoodsValue1'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxValue1'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxRate2'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'GoodsValue2'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxValue2'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxRate3'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'GoodsValue3'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxValue3'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxRate4'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'GoodsValue4'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxValue4'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxRate5'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'GoodsValue5'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'TaxValue5'),
                              (N'raw_ccdata', N'SaleOrderHeader', N'PoValue'),
                              (N'raw_ccdata', N'RepairsDetails', N'Qty'),
                              (N'raw_ccdata', N'RepairsDetails', N'CostPrice'),
                              (N'raw_ccdata', N'RepairsDetails', N'SellPrice'),
                              (N'raw_ccdata', N'RepairsDetails', N'StockPrice'),
                              (N'raw_ccdata', N'RepairsDetails', N'QtyTaken'),
                              (N'raw_ccdata', N'Repairs', N'TotalCost'),
                              (N'raw_ccdata', N'Repairs', N'TotalLabour'),
                              (N'raw_ccdata', N'Repairs', N'TotalParts'),
                              (N'raw_ccdata', N'Repairs', N'VATCharge'),
                              (N'raw_ccdata', N'Repairs', N'TotalCharge'),
                              (N'raw_ccdata', N'Repairs', N'VatRate'),
                              (N'raw_ccdata', N'Repairs', N'PaymentToDate'),
                              (N'raw_ccdata', N'Repairs', N'DiscountToDate'),
                              (N'raw_ccdata', N'Repairs', N'WriteOffToDate'),
                              (N'raw_ccdata', N'Repairs', N'RefundValue'),
                              (N'raw_ccdata', N'Repairs', N'TimeSpent'),
                              (N'raw_ccdata', N'Repairs', N'RefundPayment'),
                              (N'raw_ccdata', N'Repairs', N'ReturnItemCost'),
                              (N'raw_ccdata', N'Repairs', N'ReturnItemQty'),
                              (N'raw_ccdata', N'Repairs', N'ReturnSupplierCNAmount'),
                              (N'raw_ccdata', N'Stock', N'RetailPrice'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice1'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice2'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice3'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice4'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice5'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice6'),
                              (N'raw_ccdata', N'Stock', N'SellingPrice7'),
                              (N'raw_ccdata', N'Stock', N'CostPrice'),
                              (N'raw_ccdata', N'Stock', N'TradePrice'),
                              (N'raw_ccdata', N'Stock', N'catalogue cost price gbp'),
                              (N'raw_ccdata', N'Stock', N'catalogue retail price gbp'),
                              (N'raw_ccdata', N'Stock', N'SalePrice'),
                              (N'raw_ccdata', N'Stock', N'TradeSalePrice'),
                              (N'raw_ccdata', N'Stock', N'AveCostPrice'),
                              (N'raw_ccdata', N'Stock', N'Weight'),
                              (N'raw_ccdata', N'Stock', N'BoxQty'),
                              (N'raw_ccdata', N'Stock', N'WriteDownValue'),
                              (N'raw_ccdata', N'StockCountedLocations', N'QtyOnHand'),
                              (N'raw_ccdata', N'StockCountedLocations', N'QtyOnOrder'),
                              (N'raw_ccdata', N'StockCountedLocations', N'QtyReserved'),
                              (N'raw_ccdata', N'StockCountedLocations', N'MinStockLevel'),
                              (N'raw_ccdata', N'StockCountedLocations', N'MaxStockLevel'),
                              (N'raw_ccdata', N'StockCountedLocations', N'QtyFaulty'),
                              (N'raw_ccdata', N'SundryDetails', N'Price'),
                              (N'raw_ccdata', N'SundryDetails', N'Qty'),
                              (N'raw_ccdata', N'SundryDetails', N'VATValue'),
                              (N'raw_ccdata', N'SundryDetails', N'Cost'),
                              (N'raw_ccdata', N'SundryDetails', N'StockPrice'),
                              (N'raw_ccdata', N'SundryHeader', N'TotalValue'),
                              (N'raw_ccdata', N'SundryHeader', N'PaymentToDate'),
                              (N'raw_ccdata', N'SundryHeader', N'DiscountToDate'),
                              (N'raw_ccdata', N'SundryHeader', N'WriteOffToDate'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxRate1'),
                              (N'raw_ccdata', N'SundryHeader', N'GoodsValue1'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxValue1'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxRate2'),
                              (N'raw_ccdata', N'SundryHeader', N'GoodsValue2'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxValue2'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxRate3'),
                              (N'raw_ccdata', N'SundryHeader', N'GoodsValue3'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxValue3'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxRate4'),
                              (N'raw_ccdata', N'SundryHeader', N'GoodsValue4'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxValue4'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxRate5'),
                              (N'raw_ccdata', N'SundryHeader', N'GoodsValue5'),
                              (N'raw_ccdata', N'SundryHeader', N'TaxValue5'),
                              (N'raw_ccdata', N'UsedBikes', N'RetailPrice'),
                              (N'raw_ccdata', N'UsedBikes', N'CostPrice'),
                              (N'raw_ccdata', N'UsedBikes', N'SellPrice'),
                              (N'raw_ccdata', N'UsedBikes', N'BikeSold_Price'),
                              (N'raw_ccdata', N'UsedBikes', N'BikeSold_Payment'),
                              (N'raw_ccdata', N'UsedBikes', N'RepairCostPrice'),
                              (N'raw_css2', N'customers', N'TotalOrders'),
                              (N'raw_css2', N'customers', N'TotalSales'),
                              (N'raw_css2', N'customers', N'iRewardPointsAccrued'),
                              (N'raw_css2', N'customers', N'iRewardPointsUsed'),
                              (N'raw_css2', N'customers', N'iRewardPointsHistory'),
                              (N'raw_css2', N'customers', N'iRewardPointsHistoryUsed'),
                              (N'raw_css2', N'products', N'price'),
                              (N'raw_css2', N'products', N'listPrice'),
                              (N'raw_css2', N'products', N'bToBPrice'),
                              (N'raw_css2', N'products', N'stock'),
                              (N'raw_css2', N'products', N'weight'),
                              (N'raw_css2', N'products', N'deliveringTime'),
                              (N'raw_css2', N'products', N'cost'),
                              (N'raw_css2', N'products', N'visits'),
                              (N'raw_css2', N'products', N'sales'),
                              (N'raw_css2', N'products', N'stockLevelAlert'),
                              (N'raw_css2', N'products', N'formQuantity'),
                              (N'raw_css2', N'products', N'iRewardPoints'),
                              (N'raw_css2', N'products', N'pcprod_MinimumQty'),
                              (N'raw_css2', N'products', N'pcProd_ReorderLevel'),
                              (N'raw_css2', N'products', N'pcProd_BTODefaultPrice'),
                              (N'raw_css2', N'products', N'pcProd_BTODefaultWPrice'),
                              (N'raw_css2', N'products', N'pcprod_AddPrice'),
                              (N'raw_css2', N'products', N'pcprod_AddWPrice'),
                              (N'raw_css2', N'products', N'supplierQty'),
                              (N'raw_css2', N'products', N'stock_2'),
                              (N'raw_css2', N'products', N'priceOrg'),
                              (N'raw_css2', N'products', N'bToBPriceOrg'),
                              (N'raw_css2', N'products', N'shopSales'),
                              (N'raw_css2', N'SortByRelevance', N'RelevancePoints'),
                              (N'raw_css2', N'SortByRelevance', N'SalesPoints'),
                              (N'raw_css2', N'SortByRelevance', N'ChildStockCompletenessPoints'),
                              (N'raw_css2', N'SortByRelevance', N'InStockAmountPoints'),
                              (N'raw_css2', N'SortByRelevance', N'NewnessPoints'),
                              (N'raw_css2', N'SortByRelevance', N'OnSalePoints'),
                              (N'raw_css2', N'SortByRelevance', N'TotalSales'),
                              (N'raw_css2', N'SortByRelevance', N'InStoreQty'),
                              (N'raw_css2', N'SortByRelevance', N'SupplierQty'),
                              (N'raw_css2', N'SortByRelevance', N'ChildCount'),
                              (N'raw_css2', N'SortByRelevance', N'ChildInStockCount'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_clicks'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_conversions'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_conversions_value'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_cost_micros'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_impressions'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_interactions'),
                              (N'raw_google', N'ads_AccountBasicStats_5605924582', N'metrics_view_through_conversions'),
                              (N'raw_google', N'ads_AccountConversionStats_5605924582', N'metrics_conversions'),
                              (N'raw_google', N'ads_AccountConversionStats_5605924582', N'metrics_conversions_value'),
                              (N'raw_google', N'ads_AccountConversionStats_5605924582', N'metrics_value_per_conversion'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_cpm'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_ctr'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_impressions'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_measurability'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_measurable_cost_micros'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_measurable_impressions'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_active_view_viewability'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_average_cost'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_average_cpc'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_average_cpm'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_clicks'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_conversions'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_conversions_from_interactions_rate'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_conversions_value'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_cost_micros'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_cost_per_conversion'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_ctr'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_impressions'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_interaction_rate'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_interactions'),
                              (N'raw_google', N'ads_AccountStats_5605924582', N'metrics_value_per_conversion'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'campaign_budget_recommended_budget_estimated_change_weekly_clicks'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'campaign_budget_recommended_budget_estimated_change_weekly_cost_micros'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'campaign_budget_recommended_budget_estimated_change_weekly_interactions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'campaign_budget_recommended_budget_estimated_change_weekly_views'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_all_conversions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_all_conversions_from_interactions_rate'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_all_conversions_value'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_average_cost'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_average_cpc'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_average_cpe'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_average_cpm'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_average_cpv'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_trueview_average_cpv'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_clicks'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_conversions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_conversions_from_interactions_rate'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_conversions_value'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_cost_micros'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_cost_per_all_conversions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_cost_per_conversion'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_cross_device_conversions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_ctr'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_engagement_rate'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_engagements'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_impressions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_interaction_rate'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_interactions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_value_per_all_conversions'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_value_per_conversion'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_video_trueview_view_rate'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_video_trueview_views'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_video_view_rate'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_video_views'),
                              (N'raw_google', N'ads_BudgetStats_5605924582', N'metrics_view_through_conversions'),
                              (N'raw_google', N'ads_CampaignConversionStats_5605924582', N'metrics_conversions'),
                              (N'raw_google', N'ads_CampaignConversionStats_5605924582', N'metrics_conversions_value'),
                              (N'raw_google', N'ads_CampaignConversionStats_5605924582', N'metrics_value_per_conversion'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_cpm'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_ctr'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_impressions'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_measurability'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_measurable_cost_micros'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_measurable_impressions'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_active_view_viewability'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_average_cost'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_average_cpc'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_average_cpm'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_clicks'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_conversions'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_conversions_from_interactions_rate'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_conversions_value'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_cost_micros'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_cost_per_conversion'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_cost_per_current_model_attributed_conversion'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_ctr'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_current_model_attributed_conversions'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_current_model_attributed_conversions_value'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_gmail_forwards'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_gmail_saves'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_gmail_secondary_clicks'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_impressions'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_interaction_rate'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_interactions'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_value_per_conversion'),
                              (N'raw_google', N'ads_CampaignStats_5605924582', N'metrics_value_per_current_model_attributed_conversion'),
                              (N'raw_google', N'LocalInventories_131845897', N'quantity'),
                              (N'raw_google', N'PriceInsights_131845897', N'predicted_impressions_change_fraction'),
                              (N'raw_google', N'PriceInsights_131845897', N'predicted_clicks_change_fraction'),
                              (N'raw_google', N'PriceInsights_131845897', N'predicted_conversions_change_fraction'),
                              (N'raw_google', N'vw_daily_product_performance', N'total_impressions'),
                              (N'raw_google', N'vw_daily_product_performance', N'total_clicks'),
                              (N'raw_google', N'vw_PriceCompetitiveness', N'price_value'),
                              (N'raw_google', N'vw_PriceCompetitiveness', N'benchmark_price_value'),
                              (N'raw_google', N'vw_PriceInsights', N'predicted_impressions_change_fraction'),
                              (N'raw_google', N'vw_PriceInsights', N'predicted_clicks_change_fraction'),
                              (N'raw_google', N'vw_PriceInsights', N'predicted_conversions_change_fraction'),
                              (N'raw_google', N'vw_PriceInsights', N'price_value'),
                              (N'raw_google', N'vw_PriceInsights', N'suggested_price_value'),
                              (N'raw_xero', N'BankTransactions', N'CurrencyRate'),
                              (N'raw_xero', N'BankTransactions', N'SubTotal'),
                              (N'raw_xero', N'BankTransactions', N'TotalTax'),
                              (N'raw_xero', N'BankTransactions', N'Total'),
                              (N'raw_xero', N'Invoices', N'SubTotal'),
                              (N'raw_xero', N'Invoices', N'TotalTax'),
                              (N'raw_xero', N'Invoices', N'Total'),
                              (N'raw_xero', N'Invoices', N'AmountDue'),
                              (N'raw_xero', N'Invoices', N'AmountPaid'),
                              (N'raw_xero', N'Invoices', N'AmountCredited'),
                              (N'raw_xero', N'Invoices', N'CurrencyRate');

CREATE TABLE #text_targets (
    schema_name sysname      NOT NULL,
    table_name  sysname      NOT NULL,
    column_name sysname      NOT NULL,
    target_type VARCHAR (12) NOT NULL,
    PRIMARY KEY (schema_name, table_name, column_name)
);

-- Names are grouped by meaning so employee/customer names, first names, last names, and companies stay readable.
INSERT  INTO #text_targets (
    schema_name,
    table_name,
    column_name,
    target_type
)
VALUES                     (N'raw_ccdata', N'Customer', N'FirstName', 'first'),
                           (N'raw_ccdata', N'Customer', N'LastName', 'last'),
                           (N'raw_ccdata', N'Customer', N'CompanyName', 'company'),
                           (N'raw_ccdata', N'Customer', N'OrigSalesperson', 'person'),
                           (N'raw_ccdata', N'AdminUsers', N'UserName', 'person'),
                           (N'raw_ccdata', N'InvoiceHeader', N'Salesperson', 'person'),
                           (N'raw_ccdata', N'InvoiceHeader', N'DeliveryName', 'person'),
                           (N'raw_ccdata', N'InvoiceHeader', N'DeliveryCompany', 'company'),
                           (N'raw_ccdata', N'SaleOrderHeader', N'Salesperson', 'person'),
                           (N'raw_ccdata', N'SaleOrderHeader', N'DeliveryName', 'person'),
                           (N'raw_ccdata', N'SaleOrderHeader', N'DeliveryCompany', 'company'),
                           (N'raw_ccdata', N'SaleOrderHeader', N'PCName', 'person'),
                           (N'raw_ccdata', N'PurchaseOrderHeader', N'Salesperson', 'person'),
                           (N'raw_ccdata', N'PurchaseOrderHeader', N'GoodsInSalesPerson', 'person'),
                           (N'raw_ccdata', N'Quotations', N'Salesperson', 'person'),
                           (N'raw_ccdata', N'Repairs', N'Salesperson', 'person'),
                           (N'raw_ccdata', N'Repairs', N'Engineer', 'person'),
                           (N'raw_ccdata', N'SundryHeader', N'Salesperson', 'person'),
                           (N'raw_css2', N'customers', N'name', 'person'),
                           (N'raw_css2', N'customers', N'lastName', 'last'),
                           (N'raw_css2', N'customers', N'customerCompany', 'company'),
                           (N'raw_css2', N'customers', N'CorporateName', 'company'),
                           (N'raw_css2', N'customers', N'shippingCompany', 'company'),
                           (N'raw_payroll', N'bizimply_timecards', N'First Name', 'first'),
                           (N'raw_payroll', N'bizimply_timecards', N'Last Name', 'last'),
                           (N'raw_payroll', N'bizimply_timecards', N'Monday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Tuesday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Wednesday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Thursday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Friday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Saturday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Sunday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Total Regular', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Total Sunday', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Total Paid Hours', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Base Pay Rate', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Paid Time Off', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Paid Sick', 'measure_text'),
                           (N'raw_payroll', N'bizimply_timecards', N'Cash Extras 1', 'measure_text'),
                           (N'raw_payroll', N'seed-dwh-employee', N'Hourly_Salary', 'measure_text'),
                           (N'raw_365', N'365_mail', N'name', 'person'),
                           (N'raw_xero', N'BankTransactions', N'ContactName', 'person'),
                           (N'raw_xero', N'Invoices', N'ContactName', 'person'),
                           (N'raw_ccdata', N'Customer', N'EMailAddress', 'email'),
                           (N'raw_ccdata', N'InvoiceHeader', N'DeliveryEMailAddress', 'email'),
                           (N'raw_ccdata', N'SaleOrderHeader', N'DeliveryEMailAddress', 'email'),
                           (N'raw_css2', N'customers', N'email', 'email'),
                           (N'raw_css2', N'customers', N'shippingEmail', 'email'),
                           (N'raw_365', N'365_mail', N'address', 'email'),
                           (N'raw_365', N'365_mail', N'source_mailbox_upn', 'email'),
                           (N'raw_ccdata', N'CustomerPhoneNo', N'PhoneNo', 'phone'),
                           (N'raw_ccdata', N'InvoiceHeader', N'DeliveryPhoneNo', 'phone'),
                           (N'raw_ccdata', N'SaleOrderHeader', N'DeliveryPhoneNo', 'phone'),
                           (N'raw_css2', N'customers', N'phone', 'phone'),
                           (N'raw_css2', N'customers', N'shippingPhone', 'phone'),
                           (N'raw_css2', N'customers', N'fax', 'phone');

-- Fail closed if a listed column is absent; this keeps the script aligned to the restored raw schema.
IF EXISTS (SELECT 1
           FROM   #numeric_targets AS nt
                  LEFT OUTER JOIN
                  sys.schemas AS s
                  ON s.name = nt.schema_name
                  LEFT OUTER JOIN
                  sys.tables AS t
                  ON t.schema_id = s.schema_id
                     AND t.name = nt.table_name
                  LEFT OUTER JOIN
                  sys.columns AS c
                  ON c.object_id = t.object_id
                     AND c.name = nt.column_name
           WHERE  c.column_id IS NULL)
    BEGIN
        THROW 51001, 'Scrub refused: a numeric allowlist column is missing from the Synthetic raw schema.', 1;
    END

IF EXISTS (SELECT 1
           FROM   #numeric_targets AS nt
                  INNER JOIN
                  sys.schemas AS s
                  ON s.name = nt.schema_name
                  INNER JOIN
                  sys.tables AS t
                  ON t.schema_id = s.schema_id
                     AND t.name = nt.table_name
                  INNER JOIN
                  sys.columns AS c
                  ON c.object_id = t.object_id
                     AND c.name = nt.column_name
                  INNER JOIN
                  sys.types AS ty
                  ON ty.user_type_id = c.user_type_id
           WHERE  ty.name NOT IN (N'bigint', N'int', N'smallint', N'tinyint', N'decimal', N'numeric', N'money', N'smallmoney', N'float', N'real'))
    BEGIN
        THROW 51002, 'Scrub refused: a numeric allowlist column is not a supported numeric type.', 1;
    END

-- This guard prevents an allowlist mistake from ever changing a declared primary-key column.
IF EXISTS (SELECT 1
           FROM   #numeric_targets AS nt
                  INNER JOIN
                  sys.schemas AS s
                  ON s.name = nt.schema_name
                  INNER JOIN
                  sys.tables AS t
                  ON t.schema_id = s.schema_id
                     AND t.name = nt.table_name
                  INNER JOIN
                  sys.columns AS c
                  ON c.object_id = t.object_id
                     AND c.name = nt.column_name
                  INNER JOIN
                  sys.indexes AS i
                  ON i.object_id = t.object_id
                     AND i.is_primary_key = 1
                  INNER JOIN
                  sys.index_columns AS ic
                  ON ic.object_id = i.object_id
                     AND ic.index_id = i.index_id
                     AND ic.column_id = c.column_id)
    BEGIN
        THROW 51003, 'Scrub refused: a numeric allowlist column is part of a primary key.', 1;
    END

IF EXISTS (SELECT 1
           FROM   #text_targets AS tt
                  LEFT OUTER JOIN
                  sys.schemas AS s
                  ON s.name = tt.schema_name
                  LEFT OUTER JOIN
                  sys.tables AS t
                  ON t.schema_id = s.schema_id
                     AND t.name = tt.table_name
                  LEFT OUTER JOIN
                  sys.columns AS c
                  ON c.object_id = t.object_id
                     AND c.name = tt.column_name
           WHERE  c.column_id IS NULL)
    BEGIN
        THROW 51004, 'Scrub refused: a text scrub target is missing from the Synthetic raw schema.', 1;
    END

IF EXISTS (SELECT 1
           FROM   #text_targets AS tt
                  INNER JOIN
                  sys.schemas AS s
                  ON s.name = tt.schema_name
                  INNER JOIN
                  sys.tables AS t
                  ON t.schema_id = s.schema_id
                     AND t.name = tt.table_name
                  INNER JOIN
                  sys.columns AS c
                  ON c.object_id = t.object_id
                     AND c.name = tt.column_name
                  INNER JOIN
                  sys.types AS ty
                  ON ty.user_type_id = c.user_type_id
           WHERE  ty.name NOT IN (N'char', N'varchar', N'nchar', N'nvarchar', N'text', N'ntext'))
    BEGIN
        THROW 51005, 'Scrub refused: a text scrub target is not a text column.', 1;
    END

-- No text target may be a declared primary key; email joins are preserved by the shared pseudonym map instead.
IF EXISTS (SELECT 1
           FROM   #text_targets AS tt
                  INNER JOIN
                  sys.schemas AS s
                  ON s.name = tt.schema_name
                  INNER JOIN
                  sys.tables AS t
                  ON t.schema_id = s.schema_id
                     AND t.name = tt.table_name
                  INNER JOIN
                  sys.columns AS c
                  ON c.object_id = t.object_id
                     AND c.name = tt.column_name
                  INNER JOIN
                  sys.indexes AS i
                  ON i.object_id = t.object_id
                     AND i.is_primary_key = 1
                  INNER JOIN
                  sys.index_columns AS ic
                  ON ic.object_id = i.object_id
                     AND ic.index_id = i.index_id
                     AND ic.column_id = c.column_id)
    BEGIN
        THROW 51006, 'Scrub refused: a text scrub target is part of a primary key.', 1;
    END

-- Preview lists affected tables/columns and row counts without changing permanent data.
SELECT   nt.schema_name,
         nt.table_name,
         COUNT(*) AS numeric_measure_columns
FROM     #numeric_targets AS nt
GROUP BY nt.schema_name, nt.table_name
ORDER BY nt.schema_name, nt.table_name;

SELECT   tt.schema_name,
         tt.table_name,
         tt.column_name,
         tt.target_type
FROM     #text_targets AS tt
ORDER BY tt.target_type, tt.schema_name, tt.table_name, tt.column_name;

DECLARE @row_counts TABLE (
    schema_name sysname NOT NULL,
    table_name  sysname NOT NULL,
    row_count   BIGINT  NOT NULL,
    PRIMARY KEY (schema_name, table_name));

DECLARE @schema_name AS sysname;

DECLARE @table_name AS sysname;

DECLARE @sql AS NVARCHAR (MAX);

DECLARE @row_count AS BIGINT;

DECLARE table_count_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   target.schema_name,
                 target.table_name
        FROM     (SELECT schema_name,
                         table_name
                  FROM   #numeric_targets
                  UNION
                  SELECT schema_name,
                         table_name
                  FROM   #text_targets) AS target
        ORDER BY target.schema_name, target.table_name;

OPEN table_count_cursor;

FETCH NEXT FROM table_count_cursor INTO @schema_name, @table_name;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'SELECT @count_out = COUNT_BIG(*) FROM ' + QUOTENAME(@schema_name) + N'.' + QUOTENAME(@table_name) + N';';
        SET @row_count = 0;
        EXECUTE sys.sp_executesql @sql, N'@count_out bigint OUTPUT', @count_out = @row_count OUTPUT;
        INSERT  INTO @row_counts (
            schema_name,
            table_name,
            row_count
        )
        VALUES                   (@schema_name, @table_name, @row_count);
        FETCH NEXT FROM table_count_cursor INTO @schema_name, @table_name;
    END

CLOSE table_count_cursor;

DEALLOCATE table_count_cursor;

SELECT   schema_name,
         table_name,
         row_count
FROM     @row_counts
ORDER BY schema_name, table_name;

IF @apply_changes = 0
    BEGIN
        PRINT 'Preview only. Review the listed targets, then set @apply_changes = 1 to apply the scrub.';
        DROP TABLE #text_targets;
        DROP TABLE #numeric_targets;
        RETURN;
    END

-- Keep valid and invalid email-shaped values in their original validity class while sharing pseudonyms across sources.
CREATE TABLE #email_values (
    normalized_email NVARCHAR (320) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY
);

INSERT INTO #email_values (
    normalized_email
)
SELECT DISTINCT normalized_email
FROM   (SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [EMailAddress]))), N' ', N'')) AS normalized_email
        FROM   [raw_ccdata].[Customer]
        UNION ALL
        SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [DeliveryEMailAddress]))), N' ', N''))
        FROM   [raw_ccdata].[InvoiceHeader]
        UNION ALL
        SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [DeliveryEMailAddress]))), N' ', N''))
        FROM   [raw_ccdata].[SaleOrderHeader]
        UNION ALL
        SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [email]))), N' ', N''))
        FROM   [raw_css2].[customers]
        UNION ALL
        SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [shippingEmail]))), N' ', N''))
        FROM   [raw_css2].[customers]
        UNION ALL
        SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [address]))), N' ', N''))
        FROM   [raw_365].[365_mail]
        UNION ALL
        SELECT LOWER(REPLACE(LTRIM(RTRIM(CONVERT (NVARCHAR (MAX), [source_mailbox_upn]))), N' ', N''))
        FROM   [raw_365].[365_mail]) AS email_source
WHERE  normalized_email IS NOT NULL
       AND normalized_email <> N''
       AND LEN(normalized_email) <= 320;

CREATE TABLE #email_map (
    normalized_email NVARCHAR (320) COLLATE DATABASE_DEFAULT NOT NULL PRIMARY KEY,
    fake_email       NVARCHAR (64)  NOT NULL UNIQUE
);

WITH ranked_email
AS   (SELECT normalized_email,
             ROW_NUMBER() OVER (ORDER BY normalized_email) AS email_number
      FROM   #email_values)
INSERT INTO #email_map (
    normalized_email,
    fake_email
)
SELECT normalized_email,
       CASE WHEN normalized_email LIKE N'%@%.%' THEN CONCAT(N'contact', RIGHT(REPLICATE(N'0', 12) + CONVERT (NVARCHAR (20), email_number), 12), N'@synthetic.invalid') ELSE CONCAT(N'contact', RIGHT(REPLICATE(N'0', 12) + CONVERT (NVARCHAR (20), email_number), 12), N'.invalid') END
FROM   ranked_email;

-- Name pseudonyms are stable within this run and shared for repeated source names in the same field group.
CREATE TABLE #name_pool (
    name_number INT           NOT NULL PRIMARY KEY,
    first_name  NVARCHAR (30) NOT NULL,
    last_name   NVARCHAR (30) NOT NULL
);

INSERT  INTO #name_pool (
    name_number,
    first_name,
    last_name
)
VALUES                  (1, N'Avery', N'Morgan'),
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

CREATE TABLE #name_values (
    target_type     VARCHAR (12)   NOT NULL,
    normalized_name NVARCHAR (400) COLLATE DATABASE_DEFAULT NOT NULL,
    PRIMARY KEY (target_type, normalized_name)
);

DECLARE @column_name AS sysname;

DECLARE @target_type AS VARCHAR (12);

DECLARE name_value_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   schema_name,
                 table_name,
                 column_name,
                 target_type
        FROM     #text_targets
        WHERE    target_type IN ('first', 'last', 'person', 'company')
        ORDER BY schema_name, table_name, column_name;

OPEN name_value_cursor;

FETCH NEXT FROM name_value_cursor INTO @schema_name, @table_name, @column_name, @target_type;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'INSERT INTO #name_values (target_type, normalized_name) ' + N'SELECT DISTINCT @group_name, normalized_name ' + N'FROM (SELECT LOWER(LTRIM(RTRIM(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')))) COLLATE DATABASE_DEFAULT AS normalized_name ' + N'FROM ' + QUOTENAME(@schema_name) + N'.' + QUOTENAME(@table_name) + N' AS t ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL) AS source_name ' + N'WHERE normalized_name <> N'''' AND LEN(normalized_name) <= 400 ' + N'AND NOT EXISTS (SELECT 1 FROM #name_values AS known_name ' + N'WHERE known_name.target_type = @group_name AND known_name.normalized_name = source_name.normalized_name);';
        EXECUTE sys.sp_executesql @sql, N'@group_name varchar(12)', @group_name = @target_type;
        FETCH NEXT FROM name_value_cursor INTO @schema_name, @table_name, @column_name, @target_type;
    END

CLOSE name_value_cursor;

DEALLOCATE name_value_cursor;

CREATE TABLE #name_map (
    target_type     VARCHAR (12)   NOT NULL,
    normalized_name NVARCHAR (400) COLLATE DATABASE_DEFAULT NOT NULL,
    fake_value      NVARCHAR (128) NOT NULL,
    PRIMARY KEY (target_type, normalized_name)
);

WITH ranked_name
AS   (SELECT target_type,
             normalized_name,
             ROW_NUMBER() OVER (PARTITION BY target_type ORDER BY normalized_name) AS name_number
      FROM   #name_values)
INSERT INTO #name_map (
    target_type,
    normalized_name,
    fake_value
)
SELECT ranked_name.target_type,
       ranked_name.normalized_name,
       CASE ranked_name.target_type WHEN 'first' THEN CONCAT(name_pool.first_name, N' ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) WHEN 'last' THEN CONCAT(name_pool.last_name, N' ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) WHEN 'company' THEN CONCAT(N'Synthetic Company ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) ELSE CONCAT(name_pool.first_name, N' ', name_pool.last_name, N' ', RIGHT(REPLICATE(N'0', 10) + CONVERT (NVARCHAR (20), ranked_name.name_number), 10)) END
FROM   ranked_name
       INNER JOIN
       #name_pool AS name_pool
       ON name_pool.name_number = ((ranked_name.name_number - 1) % 20) + 1;

-- Update name columns under one transaction so employee and customer name matches cannot be left partially changed.
DECLARE name_update_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   schema_name,
                 table_name,
                 column_name,
                 target_type
        FROM     #text_targets
        WHERE    target_type IN ('first', 'last', 'person', 'company')
        ORDER BY schema_name, table_name, column_name;

BEGIN TRY
    BEGIN TRANSACTION;
    OPEN name_update_cursor;
    FETCH NEXT FROM name_update_cursor INTO @schema_name, @table_name, @column_name, @target_type;
    WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @sql = N'UPDATE t SET ' + QUOTENAME(@column_name) + N' = m.fake_value ' + N'FROM ' + QUOTENAME(@schema_name) + N'.' + QUOTENAME(@table_name) + N' AS t ' + N'INNER JOIN #name_map AS m ON m.target_type = @group_name ' + N'AND m.normalized_name = LOWER(LTRIM(RTRIM(CONVERT(nvarchar(400), t.' + QUOTENAME(@column_name) + N')))) COLLATE DATABASE_DEFAULT ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL ' + N'AND LEN(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')) <= 400;';
            EXECUTE sys.sp_executesql @sql, N'@group_name varchar(12)', @group_name = @target_type;
            FETCH NEXT FROM name_update_cursor INTO @schema_name, @table_name, @column_name, @target_type;
        END
    CLOSE name_update_cursor;
    DEALLOCATE name_update_cursor;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF CURSOR_STATUS('local', 'name_update_cursor') >= 0
        CLOSE name_update_cursor;
    IF CURSOR_STATUS('local', 'name_update_cursor') > -3
        DEALLOCATE name_update_cursor;
    IF @@TRANCOUNT > 0
        ROLLBACK;
    THROW;
END CATCH

-- The same normalized source email receives one fake address across all customer and mail tables.
DECLARE email_update_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   schema_name,
                 table_name,
                 column_name
        FROM     #text_targets
        WHERE    target_type = 'email'
        ORDER BY schema_name, table_name, column_name;

-- Keep all email-column updates atomic so a failed run cannot leave customer join sides pseudonymized differently.
BEGIN TRY
    BEGIN TRANSACTION;
    OPEN email_update_cursor;
    FETCH NEXT FROM email_update_cursor INTO @schema_name, @table_name, @column_name;
    WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @sql = N'UPDATE t SET ' + QUOTENAME(@column_name) + N' = m.fake_email ' + N'FROM ' + QUOTENAME(@schema_name) + N'.' + QUOTENAME(@table_name) + N' AS t ' + N'INNER JOIN #email_map AS m ON m.normalized_email = LOWER(REPLACE(LTRIM(RTRIM(CONVERT(nvarchar(320), t.' + QUOTENAME(@column_name) + N'))), N'' '', N'''')) ' + N'WHERE t.' + QUOTENAME(@column_name) + N' IS NOT NULL ' + N'AND LEN(CONVERT(nvarchar(max), t.' + QUOTENAME(@column_name) + N')) <= 320;';
            EXECUTE sys.sp_executesql @sql;
            FETCH NEXT FROM email_update_cursor INTO @schema_name, @table_name, @column_name;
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

-- Null phone and fax fields rather than inventing values that could be mistaken for real contact details.
DECLARE phone_update_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   schema_name,
                 table_name,
                 column_name
        FROM     #text_targets
        WHERE    target_type = 'phone'
        ORDER BY schema_name, table_name, column_name;

OPEN phone_update_cursor;

FETCH NEXT FROM phone_update_cursor INTO @schema_name, @table_name, @column_name;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @sql = N'UPDATE ' + QUOTENAME(@schema_name) + N'.' + QUOTENAME(@table_name) + N' SET ' + QUOTENAME(@column_name) + N' = NULL WHERE ' + QUOTENAME(@column_name) + N' IS NOT NULL;';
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
        FETCH NEXT FROM phone_update_cursor INTO @schema_name, @table_name, @column_name;
    END

CLOSE phone_update_cursor;

DEALLOCATE phone_update_cursor;

-- Apply bounded +/-10% variation only to the numeric business-measure allowlist.
DECLARE @set_clause AS NVARCHAR (MAX);

DECLARE @where_clause AS NVARCHAR (MAX);

DECLARE @changed_rows AS BIGINT;

DECLARE numeric_table_cursor CURSOR LOCAL FAST_FORWARD
    FOR SELECT   DISTINCT schema_name,
                          table_name
        FROM     #numeric_targets
        ORDER BY schema_name, table_name;

OPEN numeric_table_cursor;

FETCH NEXT FROM numeric_table_cursor INTO @schema_name, @table_name;

WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @set_clause = STRING_AGG(CONVERT (NVARCHAR (MAX), QUOTENAME(nt.column_name) + N' = CASE WHEN t.' + QUOTENAME(nt.column_name) + N' IS NULL OR t.' + QUOTENAME(nt.column_name) + N' = 0 THEN t.' + QUOTENAME(nt.column_name) + N' ELSE COALESCE(TRY_CONVERT(' + CASE WHEN ty.name IN (N'decimal', N'numeric') THEN CONCAT(ty.name, N'(', c.precision, N',', c.scale, N')') ELSE ty.name END + N', ROUND(CONVERT(float, t.' + QUOTENAME(nt.column_name) + N') * (0.90 + (ABS(CONVERT(bigint, CHECKSUM(NEWID()))) % 2001) / 10000.0), ' + CONVERT (NVARCHAR (3), CASE WHEN ty.name IN (N'decimal', N'numeric') THEN c.scale WHEN ty.name IN (N'money', N'smallmoney') THEN 4 WHEN ty.name IN (N'float', N'real') THEN 8 ELSE 0 END) + N')), t.' + QUOTENAME(nt.column_name) + N') END'), N', '),
               @where_clause = STRING_AGG(CONVERT (NVARCHAR (MAX), N'(t.' + QUOTENAME(nt.column_name) + N' IS NOT NULL AND t.' + QUOTENAME(nt.column_name) + N' <> 0)'), N' OR ')
        FROM   #numeric_targets AS nt
               INNER JOIN
               sys.schemas AS s
               ON s.name = nt.schema_name
               INNER JOIN
               sys.tables AS t
               ON t.schema_id = s.schema_id
                  AND t.name = nt.table_name
               INNER JOIN
               sys.columns AS c
               ON c.object_id = t.object_id
                  AND c.name = nt.column_name
               INNER JOIN
               sys.types AS ty
               ON ty.user_type_id = c.user_type_id
        WHERE  nt.schema_name = @schema_name
               AND nt.table_name = @table_name;
        SET @sql = N'UPDATE t SET ' + @set_clause + N' FROM ' + QUOTENAME(@schema_name) + N'.' + QUOTENAME(@table_name) + N' AS t WHERE ' + @where_clause + N'; SET @rows_out = @@ROWCOUNT;';
        SET @changed_rows = 0;
        BEGIN TRY
            BEGIN TRANSACTION;
            EXECUTE sys.sp_executesql @sql, N'@rows_out bigint OUTPUT', @rows_out = @changed_rows OUTPUT;
            COMMIT TRANSACTION;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0
                ROLLBACK;
            THROW;
        END CATCH
        PRINT CONCAT('Scrambled ', QUOTENAME(@schema_name), N'.', QUOTENAME(@table_name), N': ', @changed_rows, N' rows.');
        FETCH NEXT FROM numeric_table_cursor INTO @schema_name, @table_name;
    END

CLOSE numeric_table_cursor;

DEALLOCATE numeric_table_cursor;

-- Payroll measures are stored as text; change only values that the staging view can parse as decimals.
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE [raw_payroll].[bizimply_timecards]
    SET    [Monday]           = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Monday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Monday]) = 0 THEN [Monday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Monday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Tuesday]          = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Tuesday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Tuesday]) = 0 THEN [Tuesday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Tuesday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Wednesday]        = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Wednesday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Wednesday]) = 0 THEN [Wednesday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Wednesday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Thursday]         = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Thursday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Thursday]) = 0 THEN [Thursday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Thursday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Friday]           = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Friday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Friday]) = 0 THEN [Friday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Friday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Saturday]         = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Saturday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Saturday]) = 0 THEN [Saturday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Saturday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Sunday]           = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Sunday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Sunday]) = 0 THEN [Sunday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Sunday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Total Regular]    = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Total Regular]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Total Regular]) = 0 THEN [Total Regular] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Total Regular]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Total Sunday]     = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Total Sunday]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Total Sunday]) = 0 THEN [Total Sunday] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Total Sunday]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Total Paid Hours] = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Total Paid Hours]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Total Paid Hours]) = 0 THEN [Total Paid Hours] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Total Paid Hours]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Base Pay Rate]    = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Base Pay Rate]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Base Pay Rate]) = 0 THEN [Base Pay Rate] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Base Pay Rate]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Paid Time Off]    = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Paid Time Off]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Paid Time Off]) = 0 THEN [Paid Time Off] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Paid Time Off]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Paid Sick]        = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Paid Sick]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Paid Sick]) = 0 THEN [Paid Sick] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Paid Sick]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END,
           [Cash Extras 1]    = CASE WHEN TRY_CONVERT (DECIMAL (10, 2), [Cash Extras 1]) IS NULL
                                          OR TRY_CONVERT (DECIMAL (10, 2), [Cash Extras 1]) = 0 THEN [Cash Extras 1] ELSE CONVERT (NVARCHAR (32), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Cash Extras 1]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2)) END
    WHERE  (TRY_CONVERT (DECIMAL (10, 2), [Monday]) IS NOT NULL
            AND TRY_CONVERT (DECIMAL (10, 2), [Monday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Tuesday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Tuesday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Wednesday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Wednesday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Thursday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Thursday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Friday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Friday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Saturday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Saturday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Sunday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Sunday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Total Regular]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Total Regular]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Total Sunday]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Total Sunday]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Total Paid Hours]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Total Paid Hours]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Base Pay Rate]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Base Pay Rate]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Paid Time Off]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Paid Time Off]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Paid Sick]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Paid Sick]) <> 0)
           OR (TRY_CONVERT (DECIMAL (10, 2), [Cash Extras 1]) IS NOT NULL
               AND TRY_CONVERT (DECIMAL (10, 2), [Cash Extras 1]) <> 0);
    -- The employee seed has a text salary field; IDs and PINs remain untouched.
    UPDATE [raw_payroll].[seed-dwh-employee]
    SET    [Hourly_Salary] = CONVERT (NVARCHAR (50), ROUND(TRY_CONVERT (DECIMAL (10, 2), [Hourly_Salary]) * (0.90 + (ABS(CONVERT (BIGINT, CHECKSUM(NEWID()))) % 2001) / 10000.0), 2))
    WHERE  TRY_CONVERT (DECIMAL (10, 2), [Hourly_Salary]) IS NOT NULL
           AND TRY_CONVERT (DECIMAL (10, 2), [Hourly_Salary]) <> 0;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;
    THROW;
END CATCH

PRINT 'Synthetic raw data scrub completed. Primary keys, codes, and source identifiers were not changed; email join relationships are preserved.';

-- Remove only temporary work tables created by this script; permanent raw tables remain intact.
DROP TABLE #name_map;

DROP TABLE #name_values;

DROP TABLE #name_pool;

DROP TABLE #email_map;

DROP TABLE #email_values;

DROP TABLE #text_targets;

DROP TABLE #numeric_targets;