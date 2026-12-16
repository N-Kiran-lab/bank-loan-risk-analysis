# Bank Loan Risk Analysis: PostgreSQL, Excel and Power BI

**Where does lending risk hide? I analysed 38,576 bank loans end to end and found that 24% of the loans produce 41% of the defaults.**

![Power BI summary page](Power%20BI/Screenshots/01_summary.png)

## Business problem

A lender needs to know which loans carry the most risk so it can adjust approval and pricing decisions, and managers need one place to monitor portfolio size, performance and risk without asking an analyst for every new report.

## Key findings

|Finding|Result|
|-|-|
|Loans analysed|38,576 (issued 1 Jan to 12 Dec 2021)|
|Total funded/received|$435.8M / $473.1M|
|Overall bad-loan rate (charged off)|13.82% (5,333 loans)|
|Risk rises with every grade|5.70% (grade A) to 31.31% (grade G)|
|Risk is concentrated|Grades D to G are 24.13% of loans but 40.73% of bad loans|
|Longer terms are riskier|22.34% (60 months) vs 10.71% (36 months)|
|Riskiest purpose / lowest|Small business 25.62% / wedding 9.27%|
|Highest-risk states (at least 200 loans)|Nevada 20.95%, Florida 17.27%, Missouri 15.76%|
|Cost of bad loans|Funded $65.5M, returned $37.3M: a $28.2M shortfall|

**Recommendation:** tighten approval and pricing for grades D to G and for 60-month loans, and review small business lending first.

## Dashboard

|Summary|Overview|
|-|-|
|![Summary](Power%20BI/Screenshots/01_summary.png)|![Overview](Power%20BI/Screenshots/02_overview.png)|

|Risk|Details|
|-|-|
|![Risk](Power%20BI/Screenshots/04_risk.png)|![Details](Power%20BI/Screenshots/03_details.png)|

A PDF export of all four pages: [Bank_Loan_Dashboard.pdf](Power%20BI/Bank_Loan_Dashboard.pdf)

## How I Worked: PostgreSQL, Excel and Power BI

I used three tools to take the project from raw loan data to a validated, interactive dashboard.

1. **PostgreSQL:** Started by importing the raw CSV into a staging table, checking the data, and moving it into a properly structured table without losing any records. Wrote SQL queries to analyse loan performance, calculate KPIs, and examine loan risk. Also checked record counts, unique loan IDs, missing values, and loan statuses against the original dataset.
2. **Excel:** Used the cleaned data to build a workbook with a KPI summary, PivotTable analysis, and five charts. Added formulas using COUNTIFS, SUMIFS, and VLOOKUP to calculate metrics and classify loan risk. I also created a 71-point validation sheet to compare the Excel figures with PostgreSQL results. All 71 checks matched.
3. **Power BI:** Connected the PostgreSQL data and built a four-page interactive dashboard. Added date and grade tables to the data model, created DAX measures, and developed a separate Risk Analysis page. I also worked on the dashboard layout and colour scheme, and checked the key figures against my SQL results.

### Supporting screenshots

**PostgreSQL: cleaned table output**

![PostgreSQL cleaning output](Clean/Output%20of%20the%20PostgreSQL%20cleaning%20step.png)

|Excel: KPI summary|Excel: validation check (all 71 checks pass)|
|-|-|
|![Excel summary](Excel/01_bank_summary_excel.png)|![Excel validation check](Excel/02_validation_check_excel.png)|

### Skills demonstrated

* **PostgreSQL:** table design, CSV import, validation and cleaning, joins, GROUP BY / HAVING, CASE, CTEs, window functions (RANK, LAG, running totals), date and string functions, indexes and EXPLAIN ANALYZE.
* **Excel:** IF, SUMIFS, COUNTIFS, AVERAGEIFS, VLOOKUP, pivot tables, charts, conditional formatting, validation checks.
* **Power BI:** Power Query, data modelling (date table, dimension table, relationships), DAX measures (month-to-date, month-on-month, good and bad loan splits), KPI cards, slicers, page navigation, formatting.

## What is in this repository

```
Clean/      bank_loan_clean.csv, output of the PostgreSQL cleaning step
SQL/        01_create_staging.sql ... 12_index_explain.sql (run in order)
Excel/      Bank_Loan_Analysis.xlsx
Power BI/   Bank_Loan_Dashboard.pbix, Bank_Loan_Dashboard.pdf and Screenshots/
```

|SQL script|Purpose|
|-|-|
|01 to 03|Staging table, raw validation, typed clean table|
|04|Data-quality checks|
|05 to 06|KPIs, good vs bad loans|
|07 to 08|Risk by grade, term and purpose|
|09 to 10|Monthly trend, state risk ranking|
|11 to 12|Risk-tier join, index and EXPLAIN ANALYZE test|

## Data

The project uses a bank loan dataset containing **38,576 loan records across 24 columns**, covering loans issued between **1 January and 12 December 2021**.

The dataset provides information on loan applications, borrower profiles, loan characteristics, repayment performance, and credit risk. It includes key attributes such as:

* **Loan details:** Loan amount, term, purpose, issue date, and loan status.
* **Borrower profile:** Employment length, home ownership, annual income, and geographical location.
* **Credit indicators:** Interest rate, debt-to-income (DTI) ratio, total accounts, and last credit pull date.
* **Loan performance:** Funded amounts, amounts received, and repayment status.

The data was used to examine lending activity and portfolio performance, identify patterns across borrower and loan segments, and assess the distribution of good and bad loans.

The original CSV was imported into PostgreSQL for data preparation and analysis, with the cleaned data subsequently used in Excel and Power BI for KPI calculations, validation, and interactive reporting.

The raw CSV appears to come from the Kaggle dataset "Comprehensive Loan Information for Credit Risk". I could not confirm its licence or original source.

## Contact

N Kiran | www.linkedin.com/in/n-kiran-81b9ba2ab | kirankandaalam@gmail.com

