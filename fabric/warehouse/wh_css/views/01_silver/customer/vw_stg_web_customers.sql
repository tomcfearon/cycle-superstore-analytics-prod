CREATE
-- OR ALTER
VIEW [stg].[web_customers] AS
WITH base AS (
        SELECT
            [idcustomer] AS customer_id,
            [ERCode] AS cp_connection,
            [name] AS first_name,
            [lastName] AS last_name,
            [customerCompany] AS company,
            [phone] AS phone,
            [email] AS email,
            [address] AS address_line_1,
            [address2] AS address_line_2,
            [zip] AS postal_code,
            [stateCode] AS state_code,
            [state] AS state,
            [city] AS city,
            [countryCode] AS country_code,
            [customerType] AS customer_type,
            [pcCust_DateCreated] AS created_at,
            lower(ltrim(rtrim([email]))) AS email_normalized
        FROM
            ( -- lh_bronze is case-sensitive: text columns converted to the warehouse's case-insensitive collation
                SELECT [idcustomer],
                [name] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [name],
                [lastName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [lastName],
                [customerCompany] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [customerCompany],
                [phone] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [phone],
                [email] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [email],
                [password] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [password],
                [address] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [address],
                [zip] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [zip],
                [stateCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [stateCode],
                [state] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [state],
                [city] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [city],
                [countryCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [countryCode],
                [shippingaddress] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingaddress],
                [shippingcity] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingcity],
                [shippingStateCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingStateCode],
                [shippingState] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingState],
                [shippingCountryCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingCountryCode],
                [shippingZip] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingZip],
                [customerType],
                [TotalOrders],
                [TotalSales],
                [iRewardPointsAccrued],
                [iRewardPointsUsed],
                [dtRewardsStarted],
                [iRewardPointsHistory],
                [iRewardPointsHistoryUsed],
                [IDRefer],
                [CI1] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CI1],
                [CI2] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CI2],
                [address2] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [address2],
                [shippingCompany] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingCompany],
                [shippingAddress2] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingAddress2],
                [RecvNews],
                [suspend],
                [idCustomerCategory],
                [fax] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [fax],
                [pcCust_DateCreated],
                [pcCust_Locked],
                [pcCust_SSN] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [pcCust_SSN],
                [shippingEmail] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingEmail],
                [pcCust_VATID] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [pcCust_VATID],
                [shippingPhone] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [shippingPhone],
                [CorporateAdministrator],
                [CorporateName] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CorporateName],
                [CorporateEmpRefNo] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [CorporateEmpRefNo],
                [ERCode] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ERCode],
                [RecvNewsCSD],
                [RecvNewsMOB],
                [B2WPartner],
                [ExludeBrands] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [ExludeBrands],
                [passwordHash] COLLATE Latin1_General_100_CI_AS_KS_WS_SC_UTF8 AS [passwordHash],
                [SiteNo],
                [GuestAccount]
                FROM [lh_bronze].[raw_css2].[customers]) AS [customers]
    ),
    ranked AS (
        SELECT
            b.*,
            row_number() over (
                PARTITION by b.email_normalized
                ORDER BY
                    b.customer_id DESC
            ) AS rn
        FROM
            base b
        WHERE
            b.email_normalized IS NOT NULL
            AND b.email_normalized <> ''
    ),
    dedup AS (
        -- keep all rows with NULL/blank email (cannot dedupe those by email),
        -- plus exactly 1 row per nonblank email (largest customer_id wins)
        SELECT
            *
        FROM
            base
        WHERE
            email_normalized IS NULL
            OR email_normalized = ''
        UNION
        ALL
        SELECT
            customer_id,
            cp_connection,
            first_name,
            last_name,
            company,
            phone,
            email,
            address_line_1,
            address_line_2,
            postal_code,
            state_code,
            state,
            city,
            country_code,
            customer_type,
            created_at,
            email_normalized
        FROM
            ranked
        WHERE
            rn = 1
    )
SELECT
    customer_id,
    cp_connection,
    first_name,
    last_name,
    company,
    phone,
    email,
    address_line_1,
    address_line_2,
    postal_code,
    state_code,
    state,
    city,
    country_code,
    customer_type,
    created_at
FROM
    dedup;

;
