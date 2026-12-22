-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_payroll].[bizimply_timecards] (
    [Bizimply Unique ID] varchar(max) NULL,
    [First Name]         varchar(max) NULL,
    [Last Name]          varchar(max) NULL,
    [Employee Number]    varchar(max) NULL,
    [Department]         varchar(max) NULL,
    [Monday]             varchar(max) NULL,
    [Tuesday]            varchar(max) NULL,
    [Wednesday]          varchar(max) NULL,
    [Thursday]           varchar(max) NULL,
    [Friday]             varchar(max) NULL,
    [Saturday]           varchar(max) NULL,
    [Sunday]             varchar(max) NULL,
    [Total Regular]      varchar(max) NULL,
    [Total Sunday]       varchar(max) NULL,
    [Total Paid Hours]   varchar(max) NULL,
    [Base Pay Rate]      varchar(max) NULL,
    [Column6]            varchar(max) NULL, -- source CSV has an unnamed/blank header between Base Pay Rate and Paid Time Off
    [Paid Time Off]      varchar(max) NULL,
    [Paid Sick]          varchar(max) NULL,
    [Cash Extras 1]      varchar(max) NULL,
    [ingested_time]      DATETIME2 (3)  NULL
);
GO
