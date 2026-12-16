-- 05_kpis_summary.sql
-- Purpose: headline KPIs for Total, latest month (MTD) and previous month (PMTD).
-- Original T-SQL used MONTH(issue_date)=12 / 11; this finds the months from the data.
WITH m AS (
    SELECT DATE_TRUNC('month', MAX(issue_date)) AS cur_month
    FROM bank_loan_clean
)
SELECT 'Total' AS period,
       COUNT(*)                          AS loans,
       SUM(loan_amount)                  AS funded_amount,
       SUM(total_payment)                AS amount_received,
       ROUND(AVG(int_rate) * 100, 2)     AS avg_int_rate_pct,
       ROUND(AVG(dti) * 100, 2)          AS avg_dti_pct
FROM bank_loan_clean
UNION ALL
SELECT 'MTD (latest month)',
       COUNT(*), SUM(loan_amount), SUM(total_payment),
       ROUND(AVG(int_rate) * 100, 2), ROUND(AVG(dti) * 100, 2)
FROM bank_loan_clean, m
WHERE DATE_TRUNC('month', issue_date) = m.cur_month
UNION ALL
SELECT 'PMTD (previous month)',
       COUNT(*), SUM(loan_amount), SUM(total_payment),
       ROUND(AVG(int_rate) * 100, 2), ROUND(AVG(dti) * 100, 2)
FROM bank_loan_clean, m
WHERE DATE_TRUNC('month', issue_date) = m.cur_month - INTERVAL '1 month';
