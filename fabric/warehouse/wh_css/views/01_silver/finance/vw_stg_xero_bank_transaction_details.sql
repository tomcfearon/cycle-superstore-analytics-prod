CREATE VIEW -- OR ALTER
[stg].[xero_bank_transaction_details]
AS
WITH   deduped
AS     (SELECT bt.BankTransactionID,
               bt.LineItems,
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
SELECT bt.BankTransactionID AS bank_transaction_id,
       li.[Description] AS [description],
       CAST (li.Quantity AS DECIMAL (18, 4)) AS quantity,
       CAST (li.UnitAmount AS DECIMAL (18, 4)) AS unit_amount,
       li.TaxType AS tax_type,
       CAST (li.TaxAmount AS DECIMAL (18, 2)) AS tax_amount,
       CAST (li.LineAmount AS DECIMAL (18, 2)) AS line_amount,
       li.AccountCode AS account_code
FROM   deduped AS bt CROSS APPLY OPENJSON (bt.LineItems) WITH ([Description] NVARCHAR (MAX) '$.Description', Quantity DECIMAL (18, 4) '$.Quantity', UnitAmount DECIMAL (18, 4) '$.UnitAmount', TaxType VARCHAR (50) '$.TaxType', TaxAmount DECIMAL (18, 2) '$.TaxAmount', LineAmount DECIMAL (18, 2) '$.LineAmount', AccountCode VARCHAR (50) '$.AccountCode') AS li
WHERE  bt.rn = 1;