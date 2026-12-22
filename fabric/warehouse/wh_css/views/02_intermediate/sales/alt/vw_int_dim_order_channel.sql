CREATE VIEW [int].[vw_int_dim_order_channel]
AS
-- Fixed list of order channels (the facts' order_channel values)
SELECT CAST ('Web' AS VARCHAR (20)) AS order_channel,
       CAST ('Web Order' AS VARCHAR (50)) AS order_channel_label,
       -- web_sales replaces the model's DAX calculated column 'Web Sales': IF([Order Channel] = "In-Store", "Off"), else blank
       CAST (NULL AS VARCHAR (10)) AS web_sales
UNION ALL
SELECT CAST ('In-Store' AS VARCHAR (20)) AS order_channel,
       CAST ('In-Store' AS VARCHAR (50)) AS order_channel_label,
       CAST ('Off' AS VARCHAR (10)) AS web_sales; -- In-Store -> 'Off'
