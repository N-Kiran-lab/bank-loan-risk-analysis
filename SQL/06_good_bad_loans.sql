-- 06_good_bad_loans.sql
-- Purpose: split the portfolio into good and bad loans.
-- Definition (kept from the original project): Good = Fully Paid or Current,
-- Bad = Charged Off.
SELECT
    CASE WHEN loan_status IN ('Fully Paid', 'Current')
         THEN 'Good' ELSE 'Bad' END                        AS loan_class,
    COUNT(*)                                               AS loans,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)     AS pct_of_loans,
    SUM(loan_amount)                                       AS funded_amount,
    SUM(total_payment)                                     AS amount_received,
    ROUND(AVG(int_rate) * 100, 2)                          AS avg_int_rate_pct
FROM bank_loan_clean
GROUP BY 1
ORDER BY 1 DESC;
