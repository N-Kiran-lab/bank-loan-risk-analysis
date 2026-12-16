-- 02_validate_raw.sql
-- Purpose: confirm the import matches the source CSV before any cleaning.

-- Check A: row, uniqueness, missing-value and whitespace checks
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

-- Check B: loan_status values
SELECT loan_status, COUNT(*) AS loans
FROM raw_bank_loan
GROUP BY loan_status
ORDER BY loans DESC;
