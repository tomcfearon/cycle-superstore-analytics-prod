-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_service_type] (
    [service_type_key] INT          NOT NULL,
    [service_category] VARCHAR (20) NULL,
    [sort_order]       INT          NULL
);
GO
ALTER TABLE [marts].[dim_service_type]
    ADD CONSTRAINT [PK_dim_service_type] PRIMARY KEY NONCLUSTERED ([service_type_key]) NOT ENFORCED;
GO
