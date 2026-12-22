CREATE VIEW [marts].[vw_dim_order_channel]
AS
-- Thin mart projection; the channel list and the web_sales label live in int.vw_int_dim_order_channel
SELECT [order_channel],
       [order_channel_label],
       [web_sales]
FROM   [int].[vw_int_dim_order_channel];
