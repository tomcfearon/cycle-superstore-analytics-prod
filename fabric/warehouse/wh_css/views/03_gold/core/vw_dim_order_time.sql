-- Thin mart projection of the time-of-day dimension (types cast to the table's).
CREATE VIEW [marts].[vw_dim_order_time]
AS
SELECT CAST ([second_of_day] AS INT) AS [second_of_day],
       CAST ([hour_number] AS INT) AS [hour_number],
       CAST ([minute_of_hour] AS INT) AS [minute_of_hour],
       CAST ([second_of_minute] AS INT) AS [second_of_minute],
       CAST ([time] AS TIME (0)) AS [time],
       CAST ([hour] AS VARCHAR (5)) AS [hour],
       CAST ([store_hours_category] AS VARCHAR (30)) AS [store_hours_category],
       CAST ([store_hours_sort] AS INT) AS [store_hours_sort]
FROM   [int].[vw_int_dim_order_time];
