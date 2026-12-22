CREATE VIEW -- OR ALTER
[marts].[vw_employee_timecards_hours]
AS
SELECT i.bizimply_ref_numb,
       i.bizimply_unique_id,
       i.employee_key,
       i.week_start_date,
       i.shift_date,
       i.hours,
       i.base_pay_rate,
       i.paid_amount_per_week,
       i.is_employee_unmatched
FROM   [int].[vw_int_bizimply_timecards_daily] AS i
WHERE  i.hours > 0
       AND i.department = 'Hourly'
       AND employee_key IS NULL;


--   AND         i.bizimply_ref_numb = '42'