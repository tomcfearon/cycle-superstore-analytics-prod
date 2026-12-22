-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
CREATE TABLE [raw_ccdata].[Makes] (
    [Make]                   VARCHAR (50)   NULL,
    [WebAddress]             VARCHAR (255)  NULL,
    [Target Markup Main RRP] DECIMAL (4, 2) NULL,
    [Target Markup Sun RRP]  DECIMAL (4, 2) NULL,
    [Distribution]           BIT            NULL,
    [Active]                 BIT            NULL,
    [Notes]                  VARCHAR (8000) NULL,
    [WinterForwardOrderDate] DATETIME2(6)       NULL,
    [SummerForwardOrderDate] DATETIME2(6)       NULL,
    [LastPurchasedDate]      DATETIME2(6)       NULL,
    [LastReviewDate]         DATETIME2(6)       NULL,
    [NextReviewDate]         DATETIME2(6)       NULL,
    [SupplierName]           VARCHAR (50)   NULL,
    [BonusVoucherExclude]    BIT            NULL,
    [TargetMarginMain]       DECIMAL (4, 2) NULL,
    [TargetMarginSundry]     DECIMAL (4, 2) NULL
);
GO
