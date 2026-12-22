-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_till_credits] (
    [transaction_key]           VARCHAR (20)    NULL,
    [credit_date]               DATE            NULL,
    [customer_code]             VARCHAR (12)    NULL,
    [employee_key]              INT             NULL,
    [creditor_key]              INT             NULL,
    [product_key]               VARCHAR (52)    NOT NULL,
    [quantity]                  INT             NOT NULL,
    [price]                     DECIMAL (19, 2) NOT NULL,
    [vat_amount]                DECIMAL (19, 2) NOT NULL,
    [cost]                      DECIMAL (30, 2) NOT NULL,
    [price_before_discount]     DECIMAL (30, 2) NULL,
    [approver_key]              INT             NULL,
    [order_date]                DATE            NULL,
    [order_time]                TIME (0)        NULL,
    [is_dispatched]             BIT             NULL,
    [invoice_connection_number] VARCHAR (50)    NULL,
    [line_sequence_number]      INT             NULL,
    [description]               VARCHAR (255)   NULL,
    [last_modified_datetime]    DATETIME2(6)        NULL,
    [order_channel]             VARCHAR (50)    NULL,
    [is_from_invoice_note]      BIT             NULL
);
GO
