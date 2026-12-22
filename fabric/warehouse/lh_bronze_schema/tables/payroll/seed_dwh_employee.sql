-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), types mapped to Fabric-supported equivalents, keys declared NOT ENFORCED.
--seeded without adding to code SECURITY RISK
-- Named seed_dwh_employee in Fabric (was seed-dwh-employee in Azure): Lakehouse table names cannot contain hyphens
CREATE TABLE [raw_payroll].[seed_dwh_employee] (
    [Id]                 INT           NOT NULL,
    [Employee_Number]    varchar(100) NULL,
    [Date_Of_Birth]      DATE          NULL,
    [Start_Date]         DATE          NOT NULL,
    [Finish_Date]        DATE          NULL,
    [Schedule_Name]      varchar(100) NOT NULL,
    [Pin]                SMALLINT      NOT NULL,
    [Payroll_Department] varchar(100) NULL,
    [Hourly_Salary]      varchar(100) NOT NULL,
    [Main_Position]      varchar(100) NULL
);
GO
