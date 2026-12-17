-- 14_refresh_all.sql
-- Rebuilds bank_loan_clean from raw_bank_loan with the same cleaning as 03_clean_typed.sql.
-- Keeps dim_grade, the primary key, the grade index and the reporting views.
-- Any failed check rolls back everything; the old bank_loan_clean is left untouched.
-- Repeatable manual refresh, NOT scheduled. Power BI is refreshed separately, by you.
-- Before running: raw_bank_loan must hold the new CSV only (TRUNCATE raw_bank_loan; then import).

DO $refresh$
DECLARE
    -- EDIT THESE THREE when loading a new file (totals from the source file).
    -- NULL = skip that expectation. Defaults below are the Project 1 baseline.
    exp_rows     BIGINT  := 38576;
    exp_funded   NUMERIC := 435757075;
    exp_received NUMERIC := 473070933;

    raw_rows BIGINT;  raw_funded NUMERIC;  raw_received NUMERIC;  dim_rows BIGINT;
    new_rows BIGINT;  new_ids BIGINT;  new_funded NUMERIC;  new_received NUMERIC;
    unknown_status BIGINT;  unmapped_grade BIGINT;  bad_loans BIGINT;
BEGIN
    -- Step 1: inspect raw before changing anything
    SELECT COUNT(*), SUM(TRIM(loan_amount)::NUMERIC), SUM(TRIM(total_payment)::NUMERIC)
    INTO raw_rows, raw_funded, raw_received
    FROM raw_bank_loan;
    IF raw_rows = 0 THEN
        RAISE EXCEPTION 'STOP: raw_bank_loan is empty. Import the CSV first.';
    END IF;
    SELECT COUNT(*) INTO dim_rows FROM dim_grade;
    IF dim_rows = 0 THEN
        RAISE EXCEPTION 'STOP: dim_grade is empty. It must be kept, not rebuilt here.';
    END IF;

    -- Step 2: rebuild (same expressions and column order as 03_clean_typed.sql)
    TRUNCATE bank_loan_clean;
    INSERT INTO bank_loan_clean (id, member_id, address_state, application_type, emp_length,
        emp_title, grade, sub_grade, home_ownership, verification_status, purpose, loan_status,
        term_months, issue_date, last_credit_pull_date, last_payment_date, next_payment_date,
        annual_income, dti, installment, int_rate, loan_amount, total_acc, total_payment)
    SELECT
        id::INT, member_id::INT, TRIM(address_state), TRIM(application_type), TRIM(emp_length),
        NULLIF(TRIM(emp_title), ''), TRIM(grade), TRIM(sub_grade), TRIM(home_ownership),
        TRIM(verification_status), TRIM(purpose), TRIM(loan_status),
        TRIM(REPLACE(term, 'months', ''))::INT,
        TO_DATE(issue_date, 'DD-MM-YYYY'), TO_DATE(last_credit_pull_date, 'DD-MM-YYYY'),
        TO_DATE(last_payment_date, 'DD-MM-YYYY'), TO_DATE(next_payment_date, 'DD-MM-YYYY'),
        annual_income::NUMERIC(12,2), dti::NUMERIC(6,4), installment::NUMERIC(10,2),
        int_rate::NUMERIC(6,4), loan_amount::NUMERIC(12,2), total_acc::INT,
        total_payment::NUMERIC(12,2)
    FROM raw_bank_loan;

    -- Step 3: checks on the rebuilt table
    SELECT COUNT(*), COUNT(DISTINCT id), SUM(loan_amount), SUM(total_payment),
           COUNT(*) FILTER (WHERE loan_status IS NULL
                               OR loan_status NOT IN ('Fully Paid','Current','Charged Off')),
           COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
    INTO new_rows, new_ids, new_funded, new_received, unknown_status, bad_loans
    FROM bank_loan_clean;

    SELECT COUNT(*) INTO unmapped_grade
    FROM bank_loan_clean c LEFT JOIN dim_grade d ON d.grade = c.grade
    WHERE d.grade IS NULL;

    IF new_rows <> raw_rows THEN
        RAISE EXCEPTION 'STOP: clean rows % <> raw rows %', new_rows, raw_rows;
    END IF;
    IF new_ids <> new_rows THEN
        RAISE EXCEPTION 'STOP: duplicate ids (% distinct of % rows)', new_ids, new_rows;
    END IF;
    IF new_funded <> raw_funded OR new_received <> raw_received THEN
        RAISE EXCEPTION 'STOP: clean totals (funded %, received %) <> raw totals (funded %, received %)',
            new_funded, new_received, raw_funded, raw_received;
    END IF;
    IF unknown_status > 0 THEN
        RAISE EXCEPTION 'STOP: % loans have a status other than Fully Paid / Current / Charged Off. Review before reporting.', unknown_status;
    END IF;
    IF unmapped_grade > 0 THEN
        RAISE EXCEPTION 'STOP: % loans have a grade missing from dim_grade.', unmapped_grade;
    END IF;
    IF exp_rows IS NOT NULL AND new_rows <> exp_rows THEN
        RAISE EXCEPTION 'STOP: rows % <> expected %', new_rows, exp_rows;
    END IF;
    IF exp_funded IS NOT NULL AND new_funded <> exp_funded THEN
        RAISE EXCEPTION 'STOP: funded % <> expected %', new_funded, exp_funded;
    END IF;
    IF exp_received IS NOT NULL AND new_received <> exp_received THEN
        RAISE EXCEPTION 'STOP: received % <> expected %', new_received, exp_received;
    END IF;

    RAISE NOTICE 'REFRESH OK: rows %, funded %, received %, bad loans %',
        new_rows, new_funded, new_received, bad_loans;
END
$refresh$;

ANALYZE bank_loan_clean;

-- Data-quality checks (same as 04_data_quality_checks.sql; measured, nothing changed)
SELECT 'term_36_months' AS check_name,
       COUNT(*) FILTER (WHERE term_months = 36) AS result
FROM bank_loan_clean
UNION ALL
SELECT 'term_60_months', COUNT(*) FILTER (WHERE term_months = 60) FROM bank_loan_clean
UNION ALL
SELECT 'last_payment_before_issue', COUNT(*) FILTER (WHERE last_payment_date < issue_date) FROM bank_loan_clean
UNION ALL
SELECT 'credit_pull_before_issue', COUNT(*) FILTER (WHERE last_credit_pull_date < issue_date) FROM bank_loan_clean
UNION ALL
SELECT 'dti_equals_zero', COUNT(*) FILTER (WHERE dti = 0) FROM bank_loan_clean
UNION ALL
SELECT 'fully_paid_received_below_funded',
       COUNT(*) FILTER (WHERE loan_status = 'Fully Paid' AND total_payment < loan_amount)
FROM bank_loan_clean
UNION ALL
SELECT 'income_over_1m', COUNT(*) FILTER (WHERE annual_income > 1000000) FROM bank_loan_clean;
