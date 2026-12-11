CREATE VIEW --OR ALTER
[stg].[payroll_employees]
AS
-- Keep only the payroll employee attributes used to enrich int.employees.
WITH   payroll_source
AS     (SELECT [Id] AS bizimply_employee_id,
               NULLIF (TRIM([Employee_Number]), '') AS employee_reference_number,
               [Main_Position] AS main_position,
               [Start_Date] AS payroll_start_date,
               [Finish_Date] AS payroll_finish_date
        FROM   [raw_payroll].[seed-dwh-employee]),
       ranked_payroll_source
AS     (SELECT payroll_source.*,
               -- Retain a duplicated payroll reference on the row with the highest employee key.
               ROW_NUMBER() OVER (PARTITION BY employee_reference_number ORDER BY bizimply_employee_id DESC) AS employee_reference_rank
        FROM   payroll_source)
SELECT bizimply_employee_id,
       CASE WHEN employee_reference_number IS NOT NULL
                 AND employee_reference_rank > 1 THEN NULL ELSE employee_reference_number END AS employee_reference_number,
       main_position,
       payroll_start_date,
       payroll_finish_date
FROM   ranked_payroll_source;