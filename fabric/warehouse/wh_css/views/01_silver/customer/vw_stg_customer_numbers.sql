CREATE
-- OR ALTER
VIEW [stg].[customer_numbers] AS
SELECT --test
    ph.[PhoneNo] AS phone_number,
    ph.[PhoneNoType] AS phone_type,
    ph.[CustomerCode] AS customer_code
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT [PhoneNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [PhoneNo],
        [PhoneNoType] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [PhoneNoType],
        [CustomerCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CustomerCode]
        FROM [lh_bronze].[raw_ccdata].[CustomerPhoneNo]) AS ph;
