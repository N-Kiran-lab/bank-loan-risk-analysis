-- 07_risk_by_grade.sql
-- Business question: how does the bad-loan (charged-off) rate change by grade?
SELECT
    grade,
    COUNT(*)                                                    AS loans,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)          AS pct_of_loans,
    COUNT(*) FILTER (WHERE loan_status = 'Charged Off')         AS bad_loans,
    ROUND(COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
          * 100.0 / COUNT(*), 2)                                AS bad_loan_rate_pct,
    ROUND(AVG(int_rate) * 100, 2)                               AS avg_int_rate_pct,
    SUM(loan_amount)                                            AS funded_amount
FROM bank_loan_clean
GROUP BY grade
ORDER BY grade;
