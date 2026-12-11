--seeded without adding to code SECURITY RISK
CREATE TABLE [raw_payroll].[seed-dwh-employee] (
    [Id]                 INT           NOT NULL,
    [Employee_Number]    NVARCHAR (50) NULL,
    [Date_Of_Birth]      DATE          NULL,
    [Start_Date]         DATE          NOT NULL,
    [Finish_Date]        DATE          NULL,
    [Schedule_Name]      NVARCHAR (50) NOT NULL,
    [Pin]                SMALLINT      NOT NULL,
    [Payroll_Department] NVARCHAR (50) NULL,
    [Hourly_Salary]      NVARCHAR (50) NOT NULL,
    [Main_Position]      NVARCHAR (50) NULL
) ON [PRIMARY];