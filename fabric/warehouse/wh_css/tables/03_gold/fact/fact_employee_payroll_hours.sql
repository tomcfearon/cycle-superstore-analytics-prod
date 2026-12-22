-- Fabric Warehouse: indexes removed (unsupported; Fabric manages storage), keys declared NOT ENFORCED.
CREATE TABLE [marts].[fct_employee_payroll_hours] (
    [bizimply_ref_numb]     VARCHAR (8000)  NULL,
    [bizimply_unique_id]    VARCHAR (8000)  NULL,
    [employee_key]          INT             NULL,
    [week_start_date]       DATE            NULL,
    [shift_date]            DATE            NULL,
    [hours]                 DECIMAL (10, 2) NULL,
    [base_pay_rate]         DECIMAL (10, 2) NULL,
    [paid_amount_per_week]  DECIMAL (21, 4) NULL,
    [is_employee_unmatched] INT             NULL
);
GO
