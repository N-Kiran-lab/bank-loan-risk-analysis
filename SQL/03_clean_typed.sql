-- 03_clean_typed.sql
-- Purpose: typed analysis table. raw_bank_loan stays unchanged.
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

-- Check: should return 38576 rows, funded 435757075, received 473070933,
-- first issue 2021-01-01, last issue 2021-12-12.
SELECT COUNT(*) AS rows_clean,
       SUM(loan_amount)   AS total_funded,
       SUM(total_payment) AS total_received,
       MIN(issue_date)    AS first_issue,
       MAX(issue_date)    AS last_issue
FROM bank_loan_clean;
