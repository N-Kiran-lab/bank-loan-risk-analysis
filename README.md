# Bank Loan Risk Analysis: PostgreSQL, Excel and Power BI

**Where does lending risk hide? I analysed 38,576 bank loans from start to finish. The surprise: 24% of the loans cause 41% of the defaults.**

![Power BI summary page](Power%20BI/Screenshots/01_summary.png)

## The problem

A lender wants to know which loans are the risky ones, so it can approve and price them better. Managers also want one place to check how the portfolio is doing, without asking an analyst every time.

## What I found

|Finding|Result|
|-|-|
|Loans analysed|38,576 (issued 1 Jan to 12 Dec 2021)|
|Funded / received|$435.8M / $473.1M|
|Bad-loan rate (charged off)|13.82% (5,333 loans)|
|Risk climbs with every grade|5.70% (grade A) to 31.31% (grade G)|
|A small group does the damage|Grades D to G are 24.13% of loans but 40.73% of bad loans|
|Longer loans are riskier|22.34% (60 months) vs 10.71% (36 months)|
|Riskiest / safest purpose|Small business 25.62% / wedding 9.27%|
|Riskiest states (200+ loans)|Nevada 20.95%, Florida 17.27%, Missouri 15.76%|
|What bad loans cost|Funded $65.5M, got back $37.3M: a $28.2M gap|

**What I'd do:** be stricter on grades D to G and on 60-month loans, and look at small business lending first.

## The dashboard

|Summary|Overview|
|-|-|
|![Summary](Power%20BI/Screenshots/01_summary.png)|![Overview](Power%20BI/Screenshots/02_overview.png)|

|Risk|Details|
|-|-|
|![Risk](Power%20BI/Screenshots/04_risk.png)|![Details](Power%20BI/Screenshots/03_details.png)|

## How I built it

Three tools, one pipeline: raw CSV to a checked dashboard.

1. **PostgreSQL:** loaded the raw CSV into a staging table, checked it, and moved it into a clean, typed table without losing a single record. Then wrote the SQL for KPIs and risk, and checked record counts, unique loan IDs, missing values and loan statuses against the original data.
2. **Excel:** built a workbook with a KPI summary, PivotTable analysis and five charts, using COUNTIFS, SUMIFS and VLOOKUP. A 71-point validation sheet compares Excel to PostgreSQL. All 71 matched.
3. **Power BI:** connected to PostgreSQL and built a four-page interactive dashboard, with date and grade tables, DAX measures and a separate Risk Analysis page. Key figures were checked against the SQL results.

### Behind the scenes

**PostgreSQL: cleaned table output**

![PostgreSQL cleaning output](Clean/Output%20of%20the%20PostgreSQL%20cleaning%20step.png)

|Excel: KPI summary|Excel: validation check (all 71 checks pass)|
|-|-|
|![Excel summary](Excel/01_bank_summary_excel.png)|![Excel validation check](Excel/02_validation_check_excel.png)|

## Skills I used

* **PostgreSQL:** table design, CSV import, validation and cleaning, joins, GROUP BY / HAVING, CASE, CTEs, window functions (RANK, LAG, running totals), date and string functions, indexes and EXPLAIN ANALYZE.
* **Excel:** IF, SUMIFS, COUNTIFS, AVERAGEIFS, VLOOKUP, pivot tables, charts, conditional formatting, validation checks.
* **Power BI:** Power Query, data modelling (date table, dimension table, relationships), DAX measures (month-to-date, month-on-month, good and bad loan splits), KPI cards, slicers, page navigation, formatting.

## What is in this repository

```
Clean/      bank_loan_clean.csv, output of the PostgreSQL cleaning step
Data/       Bank_loan_Dataset.csv, the original raw file (the starting point)
SQL/        Bank_Loan_Analysis_Full.sql (the whole analysis, run top to bottom)
            14_refresh_all.sql (reload new data, with built-in checks)
Excel/      Bank_Loan_Analysis.xlsx
Power BI/   Bank_Loan_Dashboard.pbix and Screenshots/
```

|Where|What it does|
|-|-|
|`Bank_Loan_Analysis_Full.sql`, sections 1 to 3|Staging table, raw validation, typed clean table|
|Section 4|Data-quality checks|
|Section 5|Risk-tier lookup (`dim_grade`)|
|Section 6|The 8 reporting views: KPIs, good vs bad, grade, tier, term, purpose, state, monthly trend|
|Sections 7 to 8|Monthly trend (month-on-month, running total), top 10 riskiest states|
|Section 9|Index and EXPLAIN ANALYZE test|
|`14_refresh_all.sql`|Reloads the clean table from new raw data and stops if a check fails (see below)|

## The data

**38,576 loan records, 24 columns**, for loans issued between **1 January and 12 December 2021**. It covers applications, borrower profiles, loan details, repayment and credit risk:

* **Loan details:** loan amount, term, purpose, issue date, loan status.
* **Borrower profile:** employment length, home ownership, annual income, location.
* **Credit indicators:** interest rate, debt-to-income (DTI) ratio, total accounts, last credit pull date.
* **Loan performance:** funded amounts, amounts received, repayment status.

I used it to look at lending activity and portfolio performance, find patterns across borrower and loan groups, and compare good and bad loans. The original CSV went into PostgreSQL for preparation and analysis. The cleaned data then fed Excel and Power BI for KPIs, validation and interactive reporting.

## Refresh the report in 5 steps

New loan data arrives? You don't have to start over. Reload, check, read.

> **Repeatable, not scheduled.** You press the button yourself. Nothing runs on its own, and you refresh Power BI yourself too.

1. **Empty and reload.** Run `TRUNCATE raw_bank_loan;` then import the new CSV.
2. **Tell it what to expect.** In `14_refresh_all.sql`, type in the new file's row count and totals at the top.
3. **Run it.** Press F5. If you see `REFRESH OK`, the numbers added up. If you see `STOP:`, something was off and your old data is safe.
4. **Read the report.** Run `SELECT * FROM vw_rpt_kpi_summary;` and the other 7 views.
5. **Refresh Power BI** in Power BI Desktop.

### What the script is checking

It rebuilds the clean table and then asks: do the rows match, are any loan IDs repeated, do the totals match, is there a new loan status, is a grade missing? One "no" and everything is put back as it was.

### The 8 report views

`vw_rpt_kpi_summary` (total, latest month, previous month), `vw_rpt_good_vs_bad`, `vw_rpt_risk_by_grade`, `vw_rpt_risk_by_tier`, `vw_rpt_risk_by_term`, `vw_rpt_risk_by_purpose`, `vw_rpt_risk_by_state` (states with 200+ loans), `vw_rpt_monthly_trend`.

### Does it work?

Yes. I tested it in a separate scratch database so the real one stayed safe:

* **Built from scratch** from the raw CSV: the key figures matched (38,576 loans, 13.82% bad, grade A 5.70%, grade G 31.31%).
* **Older file:** loaded January to November only. The refresh printed `REFRESH OK` and the latest month moved to November by itself.
* **New data arrives:** emptied the raw table, loaded the full file again and refreshed. The numbers were back to the published ones, with December as the latest month.
* **Bad data:** a made-up loan status stopped the refresh with a `STOP:` message, and the clean table stayed exactly as it was.
* **Power BI:** refreshed the dashboard after the database refresh, with no errors. The Summary page matched the published numbers (38,576 loans, $435.8M funded, $473.1M received, 13.82% bad).

A successful refresh on the original data:

![Refresh finished with REFRESH OK](Clean/Refresh.png)

### Good to know

* Bad loan = Charged Off. Current loans count as good.
* The 1,404 loans in states with under 200 loans are left out of the state view.
* In 9 of 12 months the last issue date is the 11th or 12th, so read month-on-month changes with that in mind.

## Contact

N Kiran | www.linkedin.com/in/n-kiran-81b9ba2ab | kirankandaalam@gmail.com
