CREATE VIEW [int].[vw_int_dim_date]
AS

/*
    Date dimension logic (moved from the retired dbo.vw_dim_date_base semantic view, unchanged apart from
    snake_case names and the four report flags at the end). Loaded into marts.dim_date, which the semantic
    model reads twice: as 41 - Document Date and 49 - Order Date.

    Completion flags use a shop-close threshold (shop_close_utc below).
    If the ERP refresh occurred after that UTC time, the refresh date itself
    counts as a completed day.  If the refresh occurred before that time,
    only dates strictly before the refresh date are considered complete.
    Load it after the facts: the effective refresh time includes the fact loads.

    Week calculations use Monday as the first day (ISO-style),
    DATEFIRST-independent via the 1900-01-01 anchor.
*/

WITH

/* -----------------------------------------------------------------------
   Shop-close threshold (UTC).
   4 PM UTC = effective end of trading day for completion flag purposes.
   Update this value here if the shop's close time changes.
   ----------------------------------------------------------------------- */
shop_params AS (
    SELECT CAST('16:00:00' AS time) AS shop_close_utc
),

/* -----------------------------------------------------------------------
    1. Pull the effective CCData refresh datetime.
        Source-side raw_ccdata can land before the warehouse facts finish
        loading, so freshness flags use the minimum of source and warehouse
        fact refresh times.
    ----------------------------------------------------------------------- */
last_refresh AS (
     SELECT effective_last_refresh_utc AS last_refresh_utc
     FROM   [dbo].[vw_ccdata_effective_refresh]
),

/* -----------------------------------------------------------------------
   2. Derive calendar boundaries and the last completed date.

      last_completed_date: the latest date whose data can be considered
      fully captured.
        • Refresh after shop_close_utc → the refresh date is complete.
        • Refresh before shop_close_utc → only yesterday is complete.
   ----------------------------------------------------------------------- */
params AS (
    SELECT
        CAST('20100101' AS date)                                        AS start_date,
        -- Calendar extends to end of the year in which the last refresh occurred
        DATEFROMPARTS(YEAR(CAST(r.last_refresh_utc AS date)), 12, 31)  AS end_date,
        -- Last day whose data is fully captured, per shop-close rule
        CAST(
            CASE
                WHEN CAST(r.last_refresh_utc AS time) >= s.shop_close_utc
                THEN CAST(r.last_refresh_utc AS date)
                ELSE DATEADD(DAY, -1, CAST(r.last_refresh_utc AS date))
            END
        AS date)                                                        AS last_completed_date
    FROM  last_refresh r
    CROSS JOIN shop_params s
),

/* -----------------------------------------------------------------------
   3. Generate a row sequence large enough to span start → end.
      n4 = 65,536 rows — sufficient for > 170 years.
   ----------------------------------------------------------------------- */
n0 AS (SELECT 1 AS n UNION ALL SELECT 1),
n1 AS (SELECT a.n FROM n0 a CROSS JOIN n0 b),      --       4
n2 AS (SELECT a.n FROM n1 a CROSS JOIN n1 b),      --      16
n3 AS (SELECT a.n FROM n2 a CROSS JOIN n2 b),      --     256
n4 AS (SELECT a.n FROM n3 a CROSS JOIN n3 b),      --  65,536
nums AS (
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS seq
    FROM   n4
),

/* -----------------------------------------------------------------------
   4. Expand to one row per calendar date
   ----------------------------------------------------------------------- */
date_series AS (
    SELECT
        DATEADD(DAY, nums.seq, params.start_date) AS date,
        params.last_completed_date
    FROM   nums
    CROSS JOIN params
    WHERE  DATEADD(DAY, nums.seq, params.start_date) <= params.end_date
),

/* -----------------------------------------------------------------------
   5. Pre-compute frequently reused date parts.
      dow0: DATEFIRST-independent day-of-week  0=Mon … 6=Sun
            (1900-01-01 is a Monday, so modulo-7 offset is stable)
   ----------------------------------------------------------------------- */
date_calc AS (
    SELECT
        [date],
        last_completed_date,
        YEAR ([date])                                                   AS yr,
        MONTH([date])                                                   AS mo,
        DAY  ([date])                                                   AS dy,
        DATEPART(QUARTER, [date])                                       AS qtr,
        DATEDIFF(DAY, '19000101', [date]) % 7                          AS dow0,
        DATEFROMPARTS(YEAR([date]), 1, 1)                              AS jan1,
        DATEDIFF(DAY, '19000101', DATEFROMPARTS(YEAR([date]), 1, 1)) % 7
                                                                        AS jan1_dow0
    FROM date_series
),

/* -----------------------------------------------------------------------
   6. Derive week anchors
   ----------------------------------------------------------------------- */
week_calc AS (
    SELECT
        *,
        -- Monday on or before Jan 1 of the year (week-1 anchor)
        DATEADD(DAY, -jan1_dow0, jan1)                                 AS week1_monday,
        -- Monday of the current date's week
        DATEADD(DAY, -dow0, [date])                                    AS current_week_monday,
        -- Monday of the model's current week, based on last_completed_date
        DATEADD(DAY, -(DATEDIFF(DAY, '19000101', last_completed_date) % 7), last_completed_date)
                                                                        AS last_completed_week_monday
    FROM date_calc
),

/* -----------------------------------------------------------------------
   7. Compute week numbers (WEEKNUM type-2 equivalent: week 1 contains Jan 1,
      weeks start Monday)
   ----------------------------------------------------------------------- */
week_nums AS (
    SELECT
        *,
        DATEDIFF(DAY, week1_monday, [date]) / 7 + 1                    AS week_num
    FROM week_calc
),

/* -----------------------------------------------------------------------
   7b. "Today" for the report flags below, which were DAX calculated columns
       in the semantic model (Direct Lake models cannot have them). DAX TODAY()
       in the Power BI service is the UTC date at refresh time; this table is
       reloaded on every marts load, which is when the model now refreshes.
   ----------------------------------------------------------------------- */
today_calc AS (
    SELECT
        CAST(SYSUTCDATETIME() AS date)                                          AS today_utc,
        EOMONTH(CAST(SYSUTCDATETIME() AS date), -1)                             AS last_month_end,
        -- DAX: IF(DaysSinceMonthEnd >= 30, -1, -2): until 30 days after month end, the previous month counts as not yet complete
        EOMONTH(CAST(SYSUTCDATETIME() AS date),
                CASE WHEN DATEDIFF(DAY, EOMONTH(CAST(SYSUTCDATETIME() AS date), -1), CAST(SYSUTCDATETIME() AS date)) >= 30
                     THEN -1 ELSE -2 END)                                       AS delayed_last_month_end
)

/* -----------------------------------------------------------------------
   8. Final SELECT
   ----------------------------------------------------------------------- */
SELECT
    /* ---- Date ---- */
    [date]                                                              AS date,
    DATEDIFF(DAY, '20100101', [date]) + 1                              AS date_number,

    /* ---- Year ---- */
    yr                                                                  AS year,

    /* ---- Quarter ---- */
    qtr                                                                 AS quarter_number,
    'Q' + CAST(qtr AS varchar(1))                                      AS quarter,
    DATEDIFF(
        DAY,
        DATEFROMPARTS(yr, (qtr - 1) * 3 + 1, 1),
        [date]
    ) + 1                                                               AS day_of_quarter_number,
    yr * 4 + qtr - 1                                                   AS year_quarter_number,
    'Q' + CAST(qtr AS varchar(1)) + '-' + CAST(yr AS char(4))         AS year_quarter,

    /* ---- Week ---- */
    week_num                                                            AS week_number,
    'W' + RIGHT('0' + CAST(week_num AS varchar(2)), 2)                AS week,
    yr * 53 + week_num - 1                                             AS year_week_number,
    CAST(yr AS char(4)) + ' - W' + RIGHT('0' + CAST(week_num AS varchar(2)), 2)
                                                                        AS year_week,

    /* ---- Month ---- */
    mo                                                                  AS month_number,
    LEFT(DATENAME(MONTH, [date]), 3)                                   AS month,
    dy                                                                  AS day_of_month_number,
    yr * 12 + mo - 1                                                   AS year_month_number,
    LEFT(DATENAME(MONTH, [date]), 3) + ' ' + CAST(yr AS char(4))      AS year_month,
    CAST(DATEFROMPARTS(yr, mo, 1) AS date)                             AS start_of_month,
    CAST(EOMONTH([date]) AS date)                                      AS end_of_month,
    mo - 3 * (qtr - 1)                                                 AS month_in_quarter_number,

    /* ---- Day ---- */
    dow0 + 1                                                            AS day_of_week_number,   -- 1=Mon, 7=Sun
    DATEDIFF(DAY, jan1, [date]) + 1                                    AS day_of_year_number,
    CASE dow0
        WHEN 0 THEN 'Mon'
        WHEN 1 THEN 'Tue'
        WHEN 2 THEN 'Wed'
        WHEN 3 THEN 'Thu'
        WHEN 4 THEN 'Fri'
        WHEN 5 THEN 'Sat'
        WHEN 6 THEN 'Sun'
    END                                                                 AS day_of_week,

    -- Day number within the week (1 = first calendar day of that week).
    -- Week 1 is anchored on Jan 1 itself, not the Monday before it.
    DATEDIFF(
        DAY,
        CASE WHEN week_num = 1 THEN jan1 ELSE current_week_monday END,
        [date]
    ) + 1                                                               AS weekday_number,

    /* ---- Flags ---- */
    CAST(CASE WHEN dow0 < 5 THEN 1 ELSE 0 END AS bit)                 AS is_working_day,

    CASE
        WHEN mo IN (1, 2, 9, 10, 11, 12) THEN 'Irish Winter'
        ELSE 'Irish Summer'
    END                                                                 AS irish_seasons,

    /* ---- Completed period flags (driven by last_completed_date) ---- */
    -- A day is complete when the shop-close-adjusted last_completed_date >= that date.
    CAST(CASE WHEN [date] <= last_completed_date THEN 1 ELSE 0 END AS bit)
                                                                        AS is_completed_day,

    -- Week is complete when last_completed_date has passed the Sunday of that week.
    CAST(CASE
        WHEN last_completed_date >= DATEADD(DAY, 6 - dow0, [date]) THEN 1
        ELSE 0
    END AS bit)                                                         AS is_completed_week,

    -- Is Current Week is the Monday-start week containing the model's last_completed_date.
    CAST(CASE
        WHEN current_week_monday = last_completed_week_monday THEN 1
        ELSE 0
    END AS bit)                                                         AS is_current_week,

    CAST(CASE
        WHEN last_completed_date >= CAST(EOMONTH([date]) AS date) THEN 1
        ELSE 0
    END AS bit)                                                         AS is_completed_month,

    -- Quarter end = last day of the third month of the quarter
    CAST(CASE
        WHEN last_completed_date >= CAST(EOMONTH([date], 3 - (mo - 3 * (qtr - 1))) AS date) THEN 1
        ELSE 0
    END AS bit)                                                         AS is_completed_quarter,

    CAST(CASE
        WHEN last_completed_date >= DATEFROMPARTS(yr, 12, 31) THEN 1
        ELSE 0
    END AS bit)                                                         AS is_completed_year,

    /* ---- Report flags, formerly DAX calculated columns in the semantic model (same logic, see 7b) ---- */
    -- DAX 'Current Week': IF([Is Current Week] = TRUE(), "Show Current Week Only", BLANK())
    CASE WHEN current_week_monday = last_completed_week_monday THEN 'Show Current Week Only' END
                                                                        AS current_week,
    -- DAX 'Is Last 12 Completed Months': from EOMONTH(TODAY(), -13) + 1 to EOMONTH(TODAY(), -1)
    CAST(CASE
        WHEN [date] >= DATEADD(DAY, 1, EOMONTH(t.today_utc, -13)) AND [date] <= t.last_month_end THEN 1
        ELSE 0
    END AS bit)                                                         AS is_last_12_completed_months,
    -- DAX 'Is Last 12 Completed Months 30Day Delay': the same 12 months, ending at the delayed month end
    CAST(CASE
        WHEN [date] >= DATEADD(DAY, 1, EOMONTH(t.delayed_last_month_end, -12)) AND [date] <= t.delayed_last_month_end THEN 1
        ELSE 0
    END AS bit)                                                         AS is_last_12_completed_months_30_day_delay,
    -- DAX 'Is Current Year': YEAR([Date]) = YEAR(TODAY())
    CAST(CASE WHEN yr = YEAR(t.today_utc) THEN 1 ELSE 0 END AS bit)     AS is_current_year

FROM week_nums
CROSS JOIN today_calc AS t;
