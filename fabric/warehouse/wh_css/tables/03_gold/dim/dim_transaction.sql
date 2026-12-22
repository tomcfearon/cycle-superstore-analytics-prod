-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [marts].[dim_transaction] (
    [transaction_key]       VARCHAR (20)   NOT NULL,
    [document_number]       VARCHAR (12)   NOT NULL,
    [document_type]         VARCHAR (50)   NOT NULL,
    [internal_note]         VARCHAR (8000) NULL,
    [row_modified_datetime] DATETIME2(6)       NULL,
    [transaction_type]      VARCHAR (10)   NULL -- Credit / Invoice / Order (formerly a DAX calculated column); appended last so the publish adds it in place
);
GO
ALTER TABLE [marts].[dim_transaction]
    ADD CONSTRAINT [PK_dim_transaction] PRIMARY KEY NONCLUSTERED ([transaction_key]) NOT ENFORCED;
GO
