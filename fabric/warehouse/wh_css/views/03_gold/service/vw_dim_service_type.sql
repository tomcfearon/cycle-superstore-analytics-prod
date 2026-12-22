-- Thin mart projection of the service type dimension.
CREATE VIEW [marts].[vw_dim_service_type]
AS
SELECT [service_type_key],
       CAST ([service_category] AS VARCHAR (20)) AS [service_category],
       [sort_order]
FROM   [int].[vw_int_dim_service_type];
