-- 10_state_risk_ranking.sql
-- Business question: which states (with enough loans) have the highest bad-loan rate?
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
