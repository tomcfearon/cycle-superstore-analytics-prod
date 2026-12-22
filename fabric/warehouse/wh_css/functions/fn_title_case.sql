-- Fabric Warehouse: rewritten as an inline table-valued function (no WHILE loop).
-- Fabric only runs scalar UDFs it can inline; the old loop-based version could not be.
-- Same rule as before: lower-case everything, then capitalise the first character
-- and any character that follows a space, hyphen or slash.
-- Usage: (SELECT title_case_text FROM dbo.fn_TitleCase(<column>))
CREATE FUNCTION dbo.fn_TitleCase (@input varchar(4000))
RETURNS TABLE
AS
RETURN
    WITH digits AS (
        SELECT v FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS t (v)
    ),
    positions AS (
        -- 1..10000 character positions, enough for varchar(4000)
        SELECT a.v * 1000 + b.v * 100 + c.v * 10 + d.v + 1 AS pos
        FROM digits AS a CROSS JOIN digits AS b CROSS JOIN digits AS c CROSS JOIN digits AS d
    ),
    characters AS (
        -- One row per character with the character before it. Joined here, not in a correlated
        -- subquery: Fabric rejects STRING_AGG over an expression mixing outer and inner columns (Msg 8124)
        SELECT p.pos,
               SUBSTRING(s.txt, p.pos, 1)     AS ch,
               SUBSTRING(s.txt, p.pos - 1, 1) AS prev_ch
        FROM (SELECT LOWER(LTRIM(RTRIM(@input))) AS txt) AS s
        INNER JOIN positions AS p ON p.pos <= LEN(s.txt)
    )
    -- Scalar aggregate: always one row; NULL when the input is NULL or empty (same as before)
    SELECT CAST(STRING_AGG(
               CASE WHEN pos = 1 OR prev_ch IN (' ', '-', '/')
                    THEN UPPER(ch)
                    ELSE ch
               END, '') WITHIN GROUP (ORDER BY pos) AS varchar(4000)) AS title_case_text
    FROM characters;
