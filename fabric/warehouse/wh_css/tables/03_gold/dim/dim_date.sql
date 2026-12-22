-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_date] (
    [date]                                    DATE         NOT NULL,
    [date_number]                             INT          NULL,
    [year]                                    INT          NULL,
    [quarter_number]                          INT          NULL,
    [quarter]                                 VARCHAR (2)  NULL,
    [day_of_quarter_number]                   INT          NULL,
    [year_quarter_number]                     INT          NULL,
    [year_quarter]                            VARCHAR (7)  NULL,
    [week_number]                             INT          NULL,
    [week]                                    VARCHAR (4)  NULL,
    [year_week_number]                        INT          NULL,
    [year_week]                               VARCHAR (11) NULL,
    [month_number]                            INT          NULL,
    [month]                                   VARCHAR (3)  NULL,
    [day_of_month_number]                     INT          NULL,
    [year_month_number]                       INT          NULL,
    [year_month]                              VARCHAR (8)  NULL,
    [start_of_month]                          DATE         NULL,
    [end_of_month]                            DATE         NULL,
    [month_in_quarter_number]                 INT          NULL,
    [day_of_week_number]                      INT          NULL, -- 1 = Mon, 7 = Sun
    [day_of_year_number]                      INT          NULL,
    [day_of_week]                             VARCHAR (3)  NULL,
    [weekday_number]                          INT          NULL,
    [is_working_day]                          BIT          NULL,
    [irish_seasons]                           VARCHAR (12) NULL,
    [is_completed_day]                        BIT          NULL, -- completion flags follow the shop-close rule in int.vw_int_dim_date
    [is_completed_week]                       BIT          NULL,
    [is_current_week]                         BIT          NULL,
    [is_completed_month]                      BIT          NULL,
    [is_completed_quarter]                    BIT          NULL,
    [is_completed_year]                       BIT          NULL,
    -- Report flags, formerly DAX calculated columns in the semantic model
    [current_week]                            VARCHAR (25) NULL, -- 'Show Current Week Only' or NULL
    [is_last_12_completed_months]             BIT          NULL,
    [is_last_12_completed_months_30_day_delay] BIT         NULL,
    [is_current_year]                         BIT          NULL
);
GO
ALTER TABLE [marts].[dim_date]
    ADD CONSTRAINT [PK_dim_date] PRIMARY KEY NONCLUSTERED ([date]) NOT ENFORCED;
GO
