CREATE VIEW --OR ALTER
[stg].[emails]
AS
SELECT [receivedDateTime] AS recieved_utc,
       [subject] AS email_subject,
       [name] AS emailer_name,
       [address] AS sender_address,
       [source_mailbox_upn] AS received_address,
       [conversation_id] AS thread_id,
       [message_id] AS email_id,
       [webLink] AS email_link,
       [body_content_type],
       [body_text]
FROM   ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
    SELECT [receivedDateTime] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [receivedDateTime],
    [subject] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [subject],
    [bodyPreview] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [bodyPreview],
    [name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [name],
    [address] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [address],
    [ingested_time],
    [source_mailbox_upn] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [source_mailbox_upn],
    [conversation_id] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [conversation_id],
    [message_id] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [message_id],
    [conversation_index] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [conversation_index],
    [webLink] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [webLink],
    [body_content_type] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [body_content_type],
    [body_text] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [body_text]
    FROM [lh_bronze].[raw_365].[365_mail]) AS [365_mail];