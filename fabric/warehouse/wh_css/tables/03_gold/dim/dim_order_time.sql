-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_order_time] (
    [second_of_day]        INT          NOT NULL,
    [hour_number]          INT          NULL,
    [minute_of_hour]       INT          NULL,
    [second_of_minute]     INT          NULL,
    [time]                 TIME (0)     NULL, -- same type as the facts' order_time / credit_time, which the model relates to it
    [hour]                 VARCHAR (5)  NULL,
    [store_hours_category] VARCHAR (30) NULL, -- e.g. '09:00-10:15' (en dash) or 'Closed Hours'
    [store_hours_sort]     INT          NULL
);
GO
ALTER TABLE [marts].[dim_order_time]
    ADD CONSTRAINT [PK_dim_order_time] PRIMARY KEY NONCLUSTERED ([second_of_day]) NOT ENFORCED;
GO
