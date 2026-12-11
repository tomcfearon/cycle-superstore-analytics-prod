CREATE VIEW -- OR ALTER
[dbo].[19 - Employee Payroll Hours]
AS
SELECT i.bizimply_ref_numb AS [Bizimply Reference Number],
       i.employee_key AS [Employee Key],
       i.week_start_date AS [Week Start Date],
       i.shift_date AS [Shift Date],
       i.hours AS [Hours],
       i.base_pay_rate AS [Base Pay Rate],
       i.paid_amount_per_week AS [Paid Amount Per Week],
       i.is_employee_unmatched AS [Is Employee Unmatched]
FROM   [marts].[vw_employee_timecards_hours] AS i;