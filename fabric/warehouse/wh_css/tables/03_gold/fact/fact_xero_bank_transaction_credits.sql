-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_xero_bank_transaction_credits] (
    [bank_transaction_id] varchar(200)  NOT NULL,
    [transaction_date]    DATE            NULL,
    [contact_name]        varchar(510)  NULL,
    [contact_type]        VARCHAR (20)    NULL,
    [account_code]        VARCHAR (50)    NULL,
    [amount]              DECIMAL (18, 2) NULL,
    [tax_amount]          DECIMAL (18, 2) NULL,
    [description]         varchar(max)  NULL,
    [currency_code]       VARCHAR (10)    NULL,
    [updated_date_utc]    DATETIME2 (3)   NULL
);
GO
