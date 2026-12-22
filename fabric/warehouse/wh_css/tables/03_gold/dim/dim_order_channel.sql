-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_order_channel] (
    [order_channel]       VARCHAR (20) NOT NULL, -- 'Web' / 'In-Store'
    [order_channel_label] VARCHAR (50) NULL,
    [web_sales]           VARCHAR (10) NULL  -- 'Off' for In-Store, NULL for Web (formerly a DAX calculated column)
);
GO
ALTER TABLE [marts].[dim_order_channel]
    ADD CONSTRAINT [PK_dim_order_channel] PRIMARY KEY NONCLUSTERED ([order_channel]) NOT ENFORCED;
GO
