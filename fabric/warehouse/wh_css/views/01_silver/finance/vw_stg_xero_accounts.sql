CREATE VIEW -- OR ALTER
[stg].[xero_accounts]
AS
WITH   deduped
AS     (SELECT AccountID,
               Code,
               Name,
               [Type],
               Class,
               [Status],
               UpdatedDateUTC,
               ROW_NUMBER() OVER (PARTITION BY AccountID ORDER BY dbo.fn_ParseXeroEpochDate(UpdatedDateUTC) DESC) AS rn
        FROM   ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [AccountID] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [AccountID],
            [Code] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Code],
            [Name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Name],
            [Type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Type],
            [Class] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Class],
            [Status] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Status],
            [UpdatedDateUTC] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [UpdatedDateUTC]
            FROM [lh_bronze].[raw_xero].[Accounts]) AS [Accounts])
SELECT AccountID AS account_id,
       Code AS account_code,
       Name AS account_name,
       [Type] AS account_type,
       Class AS account_class,
       [Status] AS [status],
       dbo.fn_ParseXeroEpochDate(UpdatedDateUTC) AS updated_date_utc
FROM   deduped
WHERE  rn = 1;