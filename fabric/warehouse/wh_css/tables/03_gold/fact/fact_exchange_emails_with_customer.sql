-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_exchange_emails_with_customer] (
    [received_date] [date] NULL,
    [subject] [varchar](max) NULL,
    [body_preview] [varchar](max) NULL,
    [name] [varchar](max) NULL,
    [address] [varchar](max) NULL,
    [ingested_time] [datetime2](3) NULL,
    [source_mailbox_upn] [varchar](640) NULL,
    [conversation_id] [varchar](1024) NULL,
    [conversation_index] [varchar](max) NULL,
    [web_link] [varchar](4096) NULL,
    [body_text] [varchar](max) NULL,
    [customer_code] [varchar](12) NULL
)
GO
