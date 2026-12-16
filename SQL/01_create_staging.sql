-- 01_create_staging.sql
-- Purpose: raw landing table. All columns TEXT so the CSV imports
-- exactly as-is. Cleaning and typing happen later in a separate table.
CREATE TABLE raw_bank_loan (
    id                    TEXT,
    address_state         TEXT,
    application_type      TEXT,
    emp_length            TEXT,
    emp_title             TEXT,
    grade                 TEXT,
    home_ownership        TEXT,
    issue_date            TEXT,
    last_credit_pull_date TEXT,
    last_payment_date     TEXT,
    loan_status           TEXT,
    next_payment_date     TEXT,
    member_id             TEXT,
    purpose               TEXT,
    sub_grade             TEXT,
    term                  TEXT,
    verification_status   TEXT,
    annual_income         TEXT,
    dti                   TEXT,
    installment           TEXT,
    int_rate              TEXT,
    loan_amount           TEXT,
    total_acc             TEXT,
    total_payment         TEXT
);

-- Import step: done in pgAdmin 4 (right-click raw_bank_loan > Import/Export Data:
-- Import, Format csv, Encoding UTF8, Header on, Delimiter ",").
-- Equivalent command (server-side path; edit the path to your file):
-- COPY raw_bank_loan FROM 'C:/Projects/BankLoan/raw/Bank_loan_Dataset.csv'
--     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

SELECT COUNT(*) AS columns_created
FROM information_schema.columns
WHERE table_name = 'raw_bank_loan';
