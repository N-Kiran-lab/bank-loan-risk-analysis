-- 11_risk_tier_join.sql
-- Purpose: join the loans to a small lookup table of grade risk tiers.
-- The tier grouping is an analyst-defined choice based on observed bad-loan rates.
CREATE TABLE dim_grade (
    grade      TEXT PRIMARY KEY,
    risk_tier  TEXT NOT NULL,
    tier_order INT  NOT NULL
);

INSERT INTO dim_grade VALUES
    ('A','Low',1), ('B','Low',1),
    ('C','Medium',2), ('D','Medium',2),
    ('E','High',3), ('F','High',3), ('G','High',3);

SELECT d.risk_tier,
       COUNT(*)                                                    AS loans,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2)          AS pct_of_loans,
       COUNT(*) FILTER (WHERE b.loan_status = 'Charged Off')       AS bad_loans,
       ROUND(COUNT(*) FILTER (WHERE b.loan_status = 'Charged Off')
             * 100.0 / COUNT(*), 2)                                AS bad_loan_rate_pct,
       SUM(b.loan_amount)                                          AS funded_amount,
       ROUND(AVG(b.int_rate) * 100, 2)                             AS avg_int_rate_pct
FROM bank_loan_clean b
JOIN dim_grade d ON d.grade = b.grade
GROUP BY d.risk_tier, d.tier_order
ORDER BY d.tier_order;
