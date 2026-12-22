CREATE
-- OR ALTER
VIEW [stg].[xero_invoice_details] AS
SELECT
    inv.InvoiceID AS invoice_id,
    li.LineItemID AS line_item_id,
    li.[Description] AS [description],
    CAST(li.Quantity AS DECIMAL(18, 4)) AS quantity,
    CAST(li.UnitAmount AS DECIMAL(18, 4)) AS unit_amount,
    li.TaxType AS tax_type,
    CAST(li.TaxAmount AS DECIMAL(18, 2)) AS tax_amount,
    CAST(li.LineAmount AS DECIMAL(18, 2)) AS line_amount,
    li.AccountCode AS account_code
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT [InvoiceID] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [InvoiceID],
        [InvoiceNumber] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [InvoiceNumber],
        [Reference] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Reference],
        [Type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Type],
        [Status] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Status],
        [InvoiceDate] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [InvoiceDate],
        [DueDate] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [DueDate],
        [SubTotal],
        [TotalTax],
        [Total],
        [AmountDue],
        [AmountPaid],
        [AmountCredited],
        [CurrencyCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CurrencyCode],
        [CurrencyRate],
        [UpdatedDateUTC] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [UpdatedDateUTC],
        [ContactID] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ContactID],
        [ContactName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ContactName],
        [LineItems] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [LineItems]
        FROM [lh_bronze].[raw_xero].[Invoices]) AS inv
    CROSS APPLY OPENJSON(inv.LineItems)
        WITH (
            LineItemID    VARCHAR(50)     '$.LineItemID',
            [Description] NVARCHAR(MAX)   '$.Description',
            Quantity      DECIMAL(18, 4)  '$.Quantity',
            UnitAmount    DECIMAL(18, 4)  '$.UnitAmount',
            TaxType       VARCHAR(50)     '$.TaxType',
            TaxAmount     DECIMAL(18, 2)  '$.TaxAmount',
            LineAmount    DECIMAL(18, 2)  '$.LineAmount',
            AccountCode   VARCHAR(50)     '$.AccountCode'
        ) AS li;
