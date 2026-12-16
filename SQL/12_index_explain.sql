-- 12_index_explain.sql
-- Purpose: compare the query plan before and after adding an index.
-- Run each statement separately in pgAdmin (it shows only the last result).

-- Step 1: BEFORE (no index on grade)
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(loan_amount) FROM bank_loan_clean WHERE grade = 'G';

-- Step 2: create the index and refresh statistics
CREATE INDEX idx_bank_loan_clean_grade ON bank_loan_clean (grade);
ANALYZE bank_loan_clean;

-- Step 3: AFTER (same query)
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(loan_amount) FROM bank_loan_clean WHERE grade = 'G';
