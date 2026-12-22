CREATE VIEW [stg].[category_map_temp]
AS
SELECT
    UPPER(LTRIM(RTRIM(ISNULL(CAST([ParentName] AS VARCHAR(100)), '')))) AS [old_category],
    UPPER(LTRIM(RTRIM(ISNULL(CAST([ChildName] AS VARCHAR(100)), ''))))  AS [old_subcategory],
    LTRIM(RTRIM([Category]))                                            AS [new_category],
    LTRIM(RTRIM([Subcategory]))                                         AS [new_subcategory]
FROM ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
    SELECT [ParentName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ParentName],
    [ChildName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ChildName],
    [Category] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Category],
    [Subcategory] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Subcategory]
    FROM [lh_bronze].[raw_ccdata].[Category_Map]) AS [Category_Map];
GO