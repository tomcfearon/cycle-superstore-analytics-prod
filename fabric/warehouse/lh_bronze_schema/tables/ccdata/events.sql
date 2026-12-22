-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[Events] (
    [EventID]     INT            NULL,
    [EventType]   INT            NULL,
    [EventStatus] INT            NULL,
    [IDCode]      varchar(510) NULL,
    [StartDate]   DATETIME2(6)       NULL,
    [EndDate]     DATETIME2(6)       NULL,
    [SalesPerson] INT            NULL,
    [Urgent]      INT            NULL,
    [Event_Data1] varchar(max) NULL,
    [Event_Data2] varchar(510) NULL,
    [Event_Data3] varchar(510) NULL,
    [Event_Data4] varchar(510) NULL,
    [Event_Data5] varchar(510) NULL,
    [Event_Data6] varchar(510) NULL
);
GO
