-- 08_risk_by_term_purpose.sql
-- Business question: which loan terms and purposes carry the highest bad-loan rate?
SELECT segment_type, segment, loans, bad_loan_rate_pct, avg_int_rate_pct
FROM (
    SELECT 'term' AS segment_type,
           term_months::TEXT || ' months' AS segment,
           COUNT(*) AS loans,
           ROUND(COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
                 * 100.0 / COUNT(*), 2) AS bad_loan_rate_pct,
           ROUND(AVG(int_rate) * 100, 2) AS avg_int_rate_pct
    FROM bank_loan_clean
    GROUP BY term_months
    UNION ALL
    SELECT 'purpose', purpose, COUNT(*),
           ROUND(COUNT(*) FILTER (WHERE loan_status = 'Charged Off')
                 * 100.0 / COUNT(*), 2),
           ROUND(AVG(int_rate) * 100, 2)
    FROM bank_loan_clean
    GROUP BY purpose
) t
ORDER BY segment_type DESC, bad_loan_rate_pct DESC;
