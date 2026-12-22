-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_365].[365_mail] (
    [receivedDateTime]   varchar(max)  NULL,
    [subject]            varchar(max)  NULL,
    [bodyPreview]        varchar(max)  NULL,
    [name]               varchar(max)  NULL,
    [address]            varchar(max)  NULL,
    [ingested_time]      DATETIME2 (3)   NULL,
    [source_mailbox_upn] varchar(640)  NULL,
    [conversation_id]    varchar(1024)  NULL,
    [message_id]         varchar(1024)  NULL,
    [conversation_index] varchar(max)  NULL,
    [webLink]            varchar(4096) NULL,
    [body_content_type]  varchar(40)   NULL,
    [body_text]          varchar(max)  NULL
);
GO
