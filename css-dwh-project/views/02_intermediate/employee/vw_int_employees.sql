CREATE VIEW --OR ALTER
[int].[employees]
AS
SELECT e.employee_key,
       e.employee_name,
       e.is_active,
       e.employee_reference_number,
       e.start_date,
       CASE WHEN p.employee_reference_number IS NULL THEN 0 ELSE 1 END AS is_bizimply_connected,
       p.main_position,
       p.payroll_start_date,
       p.payroll_finish_date,
       e.customer_code,
       e.is_engineer,
       ISNULL(ROUND(e.bonus / 100.0, 4), 0) AS bonus,
       ISNULL(ROUND(e.bonus_from_collections / 100, 4), 0) AS bonus_from_collections
FROM   [stg].[employees] AS e
       -- The payroll reference is populated only when the left join finds a matching employee.
       -- Payroll dates are separate from the ERP start_date already exposed above.
       LEFT OUTER JOIN
       [stg].[payroll_employees] AS p
       ON e.employee_reference_number = p.employee_reference_number
UNION ALL
SELECT -1 AS employee_key,
       'Shop' AS employee_name,
       0 AS is_active,
       NULL AS employee_reference_number,
       CAST (NULL AS DATETIME) AS start_date,
       0 AS is_bizimply_connected,
       CAST (NULL AS NVARCHAR (50)) AS main_position,
       CAST (NULL AS DATE) AS payroll_start_date,
       CAST (NULL AS DATE) AS payroll_finish_date,
       CAST (NULL AS VARCHAR (255)) AS customer_code,
       0 AS is_engineer,
       CAST (NULL AS FLOAT) AS bonus,
       CAST (NULL AS FLOAT) AS bonus_from_collections;