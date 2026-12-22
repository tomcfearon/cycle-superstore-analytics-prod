-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_css2].[ItemGroupings_T] (
    [item_group_id] INT            NULL,
    [link]          varchar(400) NULL,
    [image_link]    varchar(800) NULL,
    [image_links]   varchar(max) NULL,
    [BrandName]     varchar(max) NULL,
    [idCategory]    INT            NULL,
    [product_type]  varchar(800) NULL,
    [gpc_path]      varchar(800) NULL,
    [details]       varchar(max) NULL,
    [gender_name]   varchar(200) NULL,
    [material_name] varchar(200) NULL,
    [LastRefreshed] DATETIME2 (0)  NULL
);
GO
