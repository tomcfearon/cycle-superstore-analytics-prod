-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [int].[dim_product_size_gender] (
    [product_key] [varchar](100) NOT NULL,
    [size] [varchar](100) NULL,
    [gender] [varchar](40) NULL
    )
GO
ALTER TABLE [int].[dim_product_size_gender] ADD CONSTRAINT [PK_dim_product_size_gender] PRIMARY KEY NONCLUSTERED ([product_key]) NOT ENFORCED
GO
