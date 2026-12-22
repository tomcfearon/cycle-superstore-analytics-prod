CREATE
-- OR ALTER
VIEW [stg].[events] AS
SELECT
    e.EventID AS event_id,
    e.EventType AS event_type,
    e.EventStatus AS event_status,
    e.IDCode AS id_code,
    e.StartDate AS start_date,
    e.EndDate AS end_date,
    e.SalesPerson AS employee_key,
    e.Urgent AS urgent,
    e.Event_Data1 AS event_data_1,
    e.Event_Data2 AS event_data_2,
    e.Event_Data3 AS event_data_3,
    e.Event_Data4 AS event_data_4,
    e.Event_Data5 AS event_data_5,
    e.Event_Data6 AS event_data_6
FROM
    ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
        SELECT [EventID],
        [EventType],
        [EventStatus],
        [IDCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [IDCode],
        [StartDate],
        [EndDate],
        [SalesPerson],
        [Urgent],
        [Event_Data1] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Event_Data1],
        [Event_Data2] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Event_Data2],
        [Event_Data3] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Event_Data3],
        [Event_Data4] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Event_Data4],
        [Event_Data5] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Event_Data5],
        [Event_Data6] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [Event_Data6]
        FROM [lh_bronze].[raw_ccdata].[Events]) AS e