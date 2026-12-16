-- 04_data_quality_checks.sql
-- Purpose: measure known data issues. Nothing is deleted or changed.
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
