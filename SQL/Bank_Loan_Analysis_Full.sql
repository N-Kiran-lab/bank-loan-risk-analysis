-- Bank_Loan_Analysis_Full.sql
-- Bank Loan Risk Analysis: the full PostgreSQL workflow in one file.
-- Tools: PostgreSQL 18, pgAdmin 4.
--
-- How to run: on an EMPTY database, top to bottom, one query at a time
-- (pgAdmin's Query Tool shows only the last result grid).
-- Section 1 needs the CSV imported before section 2 (import step is described there).
--
-- Definitions used throughout:
--   Bad loan  = loan_status 'Charged Off'
--   Good loan = loan_status 'Fully Paid' or 'Current'
--
-- Contents
--   1  Staging table (raw landing, all TEXT)
--   2  Validate the raw import
--   3  Typed clean table
--   4  Data-quality checks (measured, nothing deleted)
--   5  Risk-tier lookup (dim_grade)
--   6  Reporting views (8): KPIs, good vs bad, grade, tier, term, purpose, state, monthly trend
--   7  Monthly trend with month-on-month change and running total (LAG, window SUM)
--   8  Top 10 riskiest states (RANK)
--   9  Index and EXPLAIN ANALYZE test
--
-- Repeatable refresh with new data (stop-on-mismatch checks): see 14_refresh_all.sql.


-- ============================================================
-- 1. STAGING TABLE
-- All columns TEXT so the CSV imports exactly as-is. Cleaning and typing happen later.
-- ============================================================
CREATE TABLE raw_bank_loan (
    id                    TEXT,
    address_state         TEXT,
    application_type      TEXT,
    emp_length            TEXT,
    emp_title             TEXT,
    grade                 TEXT,
    home_ownership        TEXT,
    issue_date            TEXT,
    last_credit_pull_date TEXT,
    last_payment_date     TEXT,
    loan_status           TEXT,
    next_payment_date     TEXT,
    member_id             TEXT,
    purpose               TEXT,
    sub_grade             TEXT,
    term                  TEXT,
    verification_status   TEXT,
    annual_income         TEXT,
    dti                   TEXT,
    installment           TEXT,
    int_rate              TEXT,
    loan_amount           TEXT,
    total_acc             TEXT,
    total_payment         TEXT
);

-- Import step (pgAdmin 4): right-click raw_bank_loan > Import/Export Data:
-- Import, Format csv, Encoding UTF8, Header on, Delimiter ",".
-- Equivalent command (server-side path; edit the path to your file):
-- COPY raw_bank_loan FROM 'C:/Projects/BankLoan/raw/Bank_loan_Dataset.csv'
--     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');


-- ============================================================
-- 2. VALIDATE THE RAW IMPORT
-- Confirm the import matches the source CSV before any cleaning.
-- ============================================================

-- Check A: rows, uniqueness, missing values, whitespace
SELECT 'total_rows' AS check_name, COUNT(*) AS result FROM raw_bank_loan
UNION ALL
SELECT 'distinct_id', COUNT(DISTINCT id) FROM raw_bank_loan
UNION ALL
SELECT 'distinct_member_id', COUNT(DISTINCT member_id) FROM raw_bank_loan
UNION ALL
SELECT 'missing_emp_title',
       COUNT(*) FILTER (WHERE emp_title IS NULL OR TRIM(emp_title) = '')
FROM raw_bank_loan
UNION ALL
SELECT 'rows_missing_any_other_column',
       COUNT(*) FILTER (WHERE num_nulls(id, address_state, application_type,
         emp_length, grade, home_ownership, issue_date, last_credit_pull_date,
         last_payment_date, loan_status, next_payment_date, member_id, purpose,
         sub_grade, term, verification_status, annual_income, dti, installment,
         int_rate, loan_amount, total_acc, total_payment) > 0)
FROM raw_bank_loan
UNION ALL
SELECT 'term_with_extra_spaces',
       COUNT(*) FILTER (WHERE term <> TRIM(term))
FROM raw_bank_loan;

-- Check B: loan_status values (defines good and bad loans)
-- Expected: Fully Paid 32,145 | Current 1,098 | Charged Off 5,333
SELECT loan_status, COUNT(*) AS loans
FROM raw_bank_loan
GROUP BY loan_status
ORDER BY loans DESC;


-- ============================================================
-- 3. TYPED CLEAN TABLE
-- raw_bank_loan stays unchanged. bank_loan_clean is the analysis table
-- used by Excel, Power BI and every query below.
-- ============================================================
CREATE TABLE bank_loan_clean AS
SELECT
    id::INT                                   AS id,
    member_id::INT                            AS member_id,
    TRIM(address_state)                       AS address_state,
    TRIM(application_type)                    AS application_type,
    TRIM(emp_length)                          AS emp_length,
    NULLIF(TRIM(emp_title), '')               AS emp_title,
    TRIM(grade)                               AS grade,
    TRIM(sub_grade)                           AS sub_grade,
    TRIM(home_ownership)                      AS home_ownership,
    TRIM(verification_status)                 AS verification_status,
    TRIM(purpose)                             AS purpose,
    TRIM(loan_status)                         AS loan_status,
    TRIM(REPLACE(term, 'months', ''))::INT    AS term_months,
    TO_DATE(issue_date, 'DD-MM-YYYY')              AS issue_date,
    TO_DATE(last_credit_pull_date, 'DD-MM-YYYY')   AS last_credit_pull_date,
    TO_DATE(last_payment_date, 'DD-MM-YYYY')       AS last_payment_date,
    TO_DATE(next_payment_date, 'DD-MM-YYYY')       AS next_payment_date,
    annual_income::NUMERIC(12,2)              AS annual_income,
    dti::NUMERIC(6,4)                         AS dti,
    installment::NUMERIC(10,2)                AS installment,
    int_rate::NUMERIC(6,4)                    AS int_rate,
    loan_amount::NUMERIC(12,2)                AS loan_amount,
    total_acc::INT                            AS total_acc,
    total_payment::NUMERIC(12,2)              AS total_payment
FROM raw_bank_loan;

ALTER TABLE bank_loan_clean ADD PRIMARY KEY (id);

-- Check. Expected: 38,576 rows | funded 435,757,075 | received 473,070,933
--                  first issue 2021-01-01 | last issue 2021-12-12
SELECT COUNT(*)           AS rows_clean,
       SUM(loan_amount)   AS total_funded,
       SUM(total_payment) AS total_received,
       MIN(issue_date)    AS first_issue,
       MAX(issue_date)    AS last_issue
FROM bank_loan_clean;


-- ============================================================
-- 4. DATA-QUALITY CHECKS
-- Measures known data issues. Nothing is deleted or changed.
-- ============================================================
SELECT 'term_36_months' AS check_name,
       COUNT(*) FILTER (WHERE term_months = 36) AS result
FROM bank_loan_clean
UNION ALL
SELECT 'term_60_months', COUNT(*) FILTER (WHERE term_months = 60)
FROM bank_loan_clean
UNION ALL
SELECT 'last_payment_before_issue',
       COUNT(*) FILTER (WHERE last_payment_date < issue_date)
FROM bank_loan_clean
UNION ALL
SELECT 'credit_pull_before_issue',
       COUNT(*) FILTER (WHERE last_credit_pull_date < issue_date)
FROM bank_loan_clean
UNION ALL
SELECT 'dti_equals_zero', COUNT(*) FILTER (WHERE dti = 0)
FROM bank_loan_clean
UNION ALL
SELECT 'fully_paid_received_below_funded',
       COUNT(*) FILTER (WHERE loan_status = 'Fully Paid'
                          AND total_payment < loan_amount)
FROM bank_loan_clean
UNION ALL
SELECT 'income_over_1m', COUNT(*) FILTER (WHERE annual_income > 1000000)
FROM bank_loan_clean;


-- ============================================================
-- 5. RISK-TIER LOOKUP (dim_grade)
-- The tier grouping is an analyst-defined choice based on observed bad-loan rates.
-- Safe to re-run: the table and rows are only created if missing.
-- ============================================================
CREATE TABLE IF NOT EXISTS dim_grade (
    grade      TEXT PRIMARY KEY,
    risk_tier  TEXT NOT NULL,
    tier_order INT  NOT NULL
);

INSERT INTO dim_grade VALUES
    ('A','Low',1), ('B','Low',1),
    ('C','Medium',2), ('D','Medium',2),
    ('E','High',3), ('F','High',3), ('G','High',3)
ON CONFLICT (grade) DO NOTHING;


-- ============================================================
-- 6. REPORTING VIEWS (8)
-- Read-only views on bank_loan_clean. The latest month comes from the data
-- (MAX(issue_date)), never hardcoded. Query each view with SELECT * FROM <view>.
-- ============================================================

-- 6.1 KPI summary: Total, Latest month, Previous month
-- Expected Total row: 38,576 loans | funded 435,757,075.00 | received 473,070,933.00
--                     5,333 bad loans | 13.82%
CREATE OR REPLACE VIEW vw_rpt_kpi_summary AS
WITH bounds AS (
    SELECT date_trunc('month', MAX(issue_date))::date AS latest_month
    FROM bank_loan_clean
),
periods AS (
    SELECT 1 AS sort_order, 'Total'::text AS period, NULL::date AS month_start
    UNION ALL
    SELECT 2, 'Latest month', latest_month FROM bounds
    UNION ALL
    SELECT 3, 'Previous month', (latest_month - INTERVAL '1 month')::date FROM bounds
)
SELECT p.sort_order,
       p.period,
       p.month_start,
       COUNT(l.id)                                              AS loans,
       ROUND(COALESCE(SUM(l.loan_amount), 0), 2)                AS funded_amount,
       ROUND(COALESCE(SUM(l.total_payment), 0), 2)              AS received_amount,
       COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')    AS bad_loans,
       ROUND(100.0 * COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')
             / NULLIF(COUNT(l.id), 0), 2)                       AS bad_loan_rate_pct
FROM periods p
LEFT JOIN bank_loan_clean l
       ON p.month_start IS NULL
       OR date_trunc('month', l.issue_date)::date = p.month_start
GROUP BY p.sort_order, p.period, p.month_start
ORDER BY p.sort_order;

SELECT * FROM vw_rpt_kpi_summary;

-- 6.2 Good vs bad loans (Good = Fully Paid + Current, Bad = Charged Off)
-- Expected: Good 33,243 (86.18%) | Bad 5,333 (13.82%)
--           Bad loans: funded 65,532,225 | received 37,284,763 | shortfall 28,247,462
CREATE OR REPLACE VIEW vw_rpt_good_vs_bad AS
SELECT CASE WHEN loan_status = 'Charged Off' THEN 'Bad' ELSE 'Good' END AS loan_class,
       COUNT(*)                                          AS loans,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_loans,
       ROUND(SUM(loan_amount), 2)                        AS funded_amount,
       ROUND(SUM(total_payment), 2)                      AS received_amount,
       ROUND(SUM(total_payment) - SUM(loan_amount), 2)   AS received_minus_funded
FROM bank_loan_clean
GROUP BY 1
ORDER BY 1 DESC;

SELECT * FROM vw_rpt_good_vs_bad;

-- 6.3 Risk by grade (joined to dim_grade for the risk tier)
-- Expected: grade A 5.70% | grade G 31.31%
--           grades D to G = 24.13% of loans and 40.73% of bad loans
CREATE OR REPLACE VIEW vw_rpt_risk_by_grade AS
SELECT l.grade,
       d.risk_tier,
       COUNT(*)                                               AS loans,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)     AS pct_of_loans,
       COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')  AS bad_loans,
       ROUND(100.0 * COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')
             / COUNT(*), 2)                                   AS bad_loan_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')
             / SUM(COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')) OVER (), 2)
                                                              AS pct_of_bad_loans
FROM bank_loan_clean l
LEFT JOIN dim_grade d ON d.grade = l.grade
GROUP BY l.grade, d.risk_tier
ORDER BY l.grade;

SELECT * FROM vw_rpt_risk_by_grade;

-- 6.4 Risk by tier (Low / Medium / High from dim_grade)
-- Expected: Low 8.87% | Medium 17.87% | High 26.65%
CREATE OR REPLACE VIEW vw_rpt_risk_by_tier AS
SELECT d.risk_tier,
       d.tier_order,
       COUNT(*)                                               AS loans,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)     AS pct_of_loans,
       COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')  AS bad_loans,
       ROUND(100.0 * COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')
             / COUNT(*), 2)                                   AS bad_loan_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')
             / SUM(COUNT(*) FILTER (WHERE l.loan_status = 'Charged Off')) OVER (), 2)
                                                              AS pct_of_bad_loans
FROM bank_loan_clean l
LEFT JOIN dim_grade d ON d.grade = l.grade
GROUP BY d.risk_tier, d.tier_order
ORDER BY d.tier_order;

SELECT * FROM vw_rpt_risk_by_tier;

-- 6.5 Risk by term (36 vs 60 months)
-- Expected: 36 months 10.71% | 60 months 22.34%
CREATE OR REPLACE VIEW vw_rpt_risk_by_term AS
SELECT term_months,
       COUNT(*)                                               AS loans,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)     AS pct_of_loans,
       COUNT(*) FILTER (WHERE loan_status = 'Charged Off')    AS bad_loans,
       ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
             / COUNT(*), 2)                                   AS bad_loan_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
             / SUM(COUNT(*) FILTER (WHERE loan_status = 'Charged Off')) OVER (), 2)
                                                              AS pct_of_bad_loans
FROM bank_loan_clean
GROUP BY term_months
ORDER BY term_months;

SELECT * FROM vw_rpt_risk_by_term;

-- 6.6 Risk by loan purpose (largest first)
CREATE OR REPLACE VIEW vw_rpt_risk_by_purpose AS
SELECT purpose,
       COUNT(*)                                               AS loans,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)     AS pct_of_loans,
       COUNT(*) FILTER (WHERE loan_status = 'Charged Off')    AS bad_loans,
       ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
             / COUNT(*), 2)                                   AS bad_loan_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
             / SUM(COUNT(*) FILTER (WHERE loan_status = 'Charged Off')) OVER (), 2)
                                                              AS pct_of_bad_loans
FROM bank_loan_clean
GROUP BY purpose
ORDER BY loans DESC;

SELECT * FROM vw_rpt_risk_by_purpose;

-- 6.7 Risk by state (states with at least 200 loans; % shares use ALL loans as the base)
-- Expected: 32 states shown, covering 37,172 loans (1,404 loans sit in smaller states)
CREATE OR REPLACE VIEW vw_rpt_risk_by_state AS
WITH s AS (
    SELECT address_state,
           COUNT(*)                                               AS loans,
           ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)     AS pct_of_loans,
           COUNT(*) FILTER (WHERE loan_status = 'Charged Off')    AS bad_loans,
           ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
                 / COUNT(*), 2)                                   AS bad_loan_rate_pct,
           ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
                 / SUM(COUNT(*) FILTER (WHERE loan_status = 'Charged Off')) OVER (), 2)
                                                                  AS pct_of_bad_loans
    FROM bank_loan_clean
    GROUP BY address_state
)
SELECT * FROM s
WHERE loans >= 200
ORDER BY bad_loan_rate_pct DESC, loans DESC;

SELECT * FROM vw_rpt_risk_by_state;

-- 6.8 Monthly trend (one row per issue month; last_issue_date shows how far each month runs)
-- Expected: 12 months, 2021-01 to 2021-12 | loans add to 38,576 | bad loans add to 5,333
CREATE OR REPLACE VIEW vw_rpt_monthly_trend AS
SELECT date_trunc('month', issue_date)::date                  AS month_start,
       COUNT(*)                                               AS loans,
       ROUND(SUM(loan_amount), 2)                             AS funded_amount,
       ROUND(SUM(total_payment), 2)                           AS received_amount,
       COUNT(*) FILTER (WHERE loan_status = 'Charged Off')    AS bad_loans,
       ROUND(100.0 * COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
             / COUNT(*), 2)                                   AS bad_loan_rate_pct,
       MAX(issue_date)                                        AS last_issue_date
FROM bank_loan_clean
GROUP BY date_trunc('month', issue_date)::date
ORDER BY month_start;

SELECT * FROM vw_rpt_monthly_trend;


-- ============================================================
-- 7. MONTHLY TREND: MONTH-ON-MONTH CHANGE AND RUNNING TOTAL
-- Window functions: LAG and a running SUM.
-- ============================================================
WITH monthly AS (
    SELECT DATE_TRUNC('month', issue_date)::DATE AS month_start,
           COUNT(*)                              AS loans,
           SUM(loan_amount)                      AS funded_amount
    FROM bank_loan_clean
    GROUP BY 1
)
SELECT
    TO_CHAR(month_start, 'YYYY-MM')                                  AS month,
    loans,
    funded_amount,
    ROUND((funded_amount - LAG(funded_amount) OVER (ORDER BY month_start))
          * 100.0 / LAG(funded_amount) OVER (ORDER BY month_start), 2) AS funded_mom_pct,
    SUM(funded_amount) OVER (ORDER BY month_start)                   AS running_funded
FROM monthly
ORDER BY month_start;


-- ============================================================
-- 8. TOP 10 RISKIEST STATES (states with at least 200 loans)
-- Window function: RANK.
-- ============================================================
WITH state_stats AS (
    SELECT address_state,
           COUNT(*)                                            AS loans,
           COUNT(*) FILTER (WHERE loan_status = 'Charged Off') AS bad_loans,
           SUM(loan_amount)                                    AS funded_amount
    FROM bank_loan_clean
    GROUP BY address_state
    HAVING COUNT(*) >= 200
)
SELECT RANK() OVER (ORDER BY bad_loans * 1.0 / loans DESC) AS risk_rank,
       address_state,
       loans,
       bad_loans,
       ROUND(bad_loans * 100.0 / loans, 2)                 AS bad_loan_rate_pct,
       funded_amount
FROM state_stats
ORDER BY risk_rank
LIMIT 10;


-- ============================================================
-- 9. INDEX AND EXPLAIN ANALYZE TEST
-- Compare the query plan before and after adding an index on grade.
-- Run each statement separately.
-- ============================================================

-- Step 1: BEFORE (shows a full table scan only if the index does not exist yet)
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(loan_amount) FROM bank_loan_clean WHERE grade = 'G';

-- Step 2: create the index and refresh statistics
CREATE INDEX IF NOT EXISTS idx_bank_loan_clean_grade ON bank_loan_clean (grade);
ANALYZE bank_loan_clean;

-- Step 3: AFTER (same query)
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(loan_amount) FROM bank_loan_clean WHERE grade = 'G';
