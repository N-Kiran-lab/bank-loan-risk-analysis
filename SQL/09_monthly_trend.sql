-- 09_monthly_trend.sql
-- Business question: how is monthly lending volume trending through 2021?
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
