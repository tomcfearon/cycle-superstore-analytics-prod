CREATE VIEW --OR ALTER
[marts].[vw_dim_employee]
AS
SELECT e.employee_key,
       e.customer_code,
       e.main_position,
       e.payroll_start_date,
       e.payroll_finish_date,
       (SELECT title_case_text FROM dbo.fn_TitleCase(e.employee_name)) AS employee_name, -- inline TVF: Fabric cannot run the old loop-based scalar UDF
       CAST (e.is_active AS BIT) AS is_active,
       CAST (e.is_engineer AS BIT) AS is_engineer,
       CAST (e.start_date AS DATE) AS start_date,
       e.bonus,
       e.bonus_from_collections,
       e.employee_reference_number
FROM   [int].[employees] AS e;