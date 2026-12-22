CREATE VIEW -- OR ALTER
[stg].[xero_bank_transaction_header]
AS
WITH   deduped
AS     (SELECT bt.BankTransactionID,
               bt.[Type],
               bt.ContactID,
               bt.ContactName,
               bt.BankAccountCode,
               bt.BankAccountName,
               bt.[Date],
               bt.[Reference],
               bt.CurrencyCode,
               bt.CurrencyRate,
               bt.SubTotal,
               bt.TotalTax,
               bt.Total,
               bt.[Status],
               bt.UpdatedDateUTC,
               ROW_NUMBER() OVER (PARTITION BY bt.BankTransactionID ORDER BY dbo.fn_ParseXeroEpochDate(bt.UpdatedDateUTC) DESC) AS rn
        FROM   ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
            SELECT [BankTransactionID] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [BankTransactionID],
            [Type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Type],
            [ContactID] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ContactID],
            [ContactName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ContactName],
            [BankAccountCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [BankAccountCode],
            [BankAccountName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [BankAccountName],
            [Date] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Date],
            [Reference] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Reference],
            [CurrencyCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CurrencyCode],
            [CurrencyRate],
            [SubTotal],
            [TotalTax],
            [Total],
            [Status] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Status],
            [UpdatedDateUTC] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [UpdatedDateUTC],
            [LineItems] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [LineItems]
            FROM [lh_bronze].[raw_xero].[BankTransactions]) AS bt)
SELECT BankTransactionID AS bank_transaction_id,
       [Type] AS [type],
       ContactID AS contact_id,
       ContactName AS contact_name,
       BankAccountCode AS bank_account_code,
       BankAccountName AS bank_account_name,
       TRY_CAST ([Date] AS DATE) AS transaction_date, -- plain ISO date string, not the epoch format
       [Reference] AS [reference],
       CurrencyCode AS currency_code,
       CAST (CurrencyRate AS DECIMAL (18, 2)) AS currency_rate,
       CAST (SubTotal AS DECIMAL (18, 2)) AS sub_total,
       CAST (TotalTax AS DECIMAL (18, 2)) AS total_tax,
       CAST (Total AS DECIMAL (18, 2)) AS total,
       [Status] AS [status],
       dbo.fn_ParseXeroEpochDate(UpdatedDateUTC) AS updated_date_utc
FROM   deduped
WHERE  rn = 1;