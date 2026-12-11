-- Show every staging employee row whose nonblank reference occurs more than once.
WITH duplicate_references AS
(
    SELECT employee_reference_number
    FROM [stg].[employees]
    WHERE employee_reference_number IS NOT NULL
    GROUP BY employee_reference_number
    HAVING COUNT(*) > 1
)
SELECT e.employee_key,
       e.employee_name,
       e.employee_reference_number,
       e.is_active,
       e.start_date,
       e.customer_code
FROM [stg].[employees] AS e
INNER JOIN duplicate_references AS d
    ON e.employee_reference_number = d.employee_reference_number
ORDER BY e.employee_reference_number,
         e.employee_key DESC;
