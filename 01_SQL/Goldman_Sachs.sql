CREATE DATABASE goldman_sachs;

USE goldman_sachs;

USE goldman_sachs;

DESCRIBE loan;
DESCRIBE customer;
DESCRIBE state_region;
DESCRIBE loan_purposes;

USE goldman_sachs;

-- Check 1: Loan ID uniqueness
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT loan_id) AS unique_loan_ids
FROM loan;

-- Check 2: Customer ID uniqueness in loan
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS unique_customer_ids
FROM loan;

-- Check 3: Customer ID uniqueness in customer
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS unique_customer_ids
FROM customer;

                                                       -- Check NULLs and unmatched records -- 

-- Check 1: Missing key values

SELECT
    'loan.loan_id' AS column_name,
    SUM(loan_id IS NULL OR TRIM(loan_id) = '') AS missing_values
FROM loan

UNION ALL

SELECT
    'loan.customer_id',
    SUM(customer_id IS NULL OR TRIM(customer_id) = '')
FROM loan

UNION ALL

SELECT
    'customer.customer_id',
    SUM(customer_id IS NULL OR TRIM(customer_id) = '')
FROM customer;

-- Check 2: Loan records without matching customers

SELECT COUNT(*) AS unmatched_customer_records
FROM loan l
LEFT JOIN customer c
    ON l.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

-- Check 3: Loan records without matching state information

SELECT COUNT(*) AS unmatched_state_records
FROM loan l
LEFT JOIN state_region s
    ON l.state = s.state
WHERE s.state IS NULL;

-- Check 4: Loan records without matching purpose information

SELECT COUNT(*) AS unmatched_purpose_records
FROM loan l
LEFT JOIN loan_purposes p
    ON l.purpose = p.purpose
WHERE p.purpose IS NULL;


														-- Validate numeric columns before conversion -- 

-- Check 1 — Loan table

SELECT
    COUNT(*) AS total_rows,

    SUM(loan_id IS NOT NULL
        AND TRIM(loan_id) <> ''
        AND TRIM(loan_id) NOT REGEXP '^[0-9]+$')
        AS invalid_loan_id,

    SUM(loan_amount IS NOT NULL
        AND TRIM(loan_amount) <> ''
        AND TRIM(loan_amount) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_loan_amount,

    SUM(funded_amount IS NOT NULL
        AND TRIM(funded_amount) <> ''
        AND TRIM(funded_amount) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_funded_amount,

    SUM(int_rate IS NOT NULL
        AND TRIM(int_rate) <> ''
        AND TRIM(int_rate) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_int_rate,

    SUM(installment IS NOT NULL
        AND TRIM(installment) <> ''
        AND TRIM(installment) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_installment,

    SUM(issue_year IS NOT NULL
        AND TRIM(issue_year) <> ''
        AND TRIM(issue_year) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_issue_year

FROM loan;

-- Check 2 — Customer table

SELECT
    COUNT(*) AS total_rows,

    SUM(annual_inc IS NOT NULL
        AND TRIM(annual_inc) <> ''
        AND TRIM(annual_inc) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_annual_inc,

    SUM(annual_inc_joint IS NOT NULL
        AND TRIM(annual_inc_joint) <> ''
        AND TRIM(annual_inc_joint) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_annual_inc_joint,

    SUM(avg_cur_bal IS NOT NULL
        AND TRIM(avg_cur_bal) <> ''
        AND TRIM(avg_cur_bal) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_avg_cur_bal,

    SUM(Tot_cur_bal IS NOT NULL
        AND TRIM(Tot_cur_bal) <> ''
        AND TRIM(Tot_cur_bal) NOT REGEXP '^[0-9]+([.][0-9]+)?$')
        AS invalid_Tot_cur_bal

FROM customer;

-- Loan status distribution

SELECT
    loan_status,
    COUNT(*) AS total_loans,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM loan), 2
    ) AS percentage
FROM loan
GROUP BY loan_status
ORDER BY total_loans DESC;

-- 2. Financial value ranges

SELECT
    MIN(CAST(loan_amount AS DECIMAL(15,2))) AS min_loan_amount,
    MAX(CAST(loan_amount AS DECIMAL(15,2))) AS max_loan_amount,

    MIN(CAST(funded_amount AS DECIMAL(15,2))) AS min_funded_amount,
    MAX(CAST(funded_amount AS DECIMAL(15,2))) AS max_funded_amount,

    MIN(CAST(int_rate AS DECIMAL(10,4))) AS min_interest_rate,
    MAX(CAST(int_rate AS DECIMAL(10,4))) AS max_interest_rate,

    MIN(CAST(installment AS DECIMAL(15,2))) AS min_installment,
    MAX(CAST(installment AS DECIMAL(15,2))) AS max_installment
FROM loan;

-- 3. Date consistency

SELECT
    COUNT(*) AS total_records,
    SUM(
        CAST(issue_year AS UNSIGNED)
        <> YEAR(STR_TO_DATE(issue_date, '%M %Y'))
    ) AS mismatched_years
FROM loan;

SELECT
    COUNT(*) AS total_records,

    SUM(
        issue_date IS NULL
        OR STR_TO_DATE(issue_date, '%M %Y') IS NULL
    ) AS invalid_issue_dates,

    SUM(
        issue_year IS NULL
        OR TRIM(issue_year) = ''
    ) AS missing_issue_years,

    SUM(
        STR_TO_DATE(issue_date, '%M %Y') IS NOT NULL
        AND issue_year IS NOT NULL
        AND CAST(issue_year AS UNSIGNED)
            <> YEAR(STR_TO_DATE(issue_date, '%M %Y'))
    ) AS mismatched_years

FROM loan;


								                                 -- Part 1 — SQL Business Analysis --

-- Q1. Customer demographics by region. 
-- For each region, return the number of unique customers, their average annual income, and the share of their loans 
-- graded A–B (prime) and E–G (sub-prime). Rank the regions by prime share. 

WITH Regional_Analysis AS (
    SELECT
        sr.region,
        COUNT(DISTINCT l.customer_id) AS total_customers,
        ROUND(AVG(c.annual_inc), 2) AS avg_annual_income,

        ROUND(
            100.0 * SUM(CASE
                WHEN l.grade IN ('A', 'B') THEN 1
                ELSE 0
            END) / COUNT(*), 2
        ) AS prime_share,

        ROUND(
            100.0 * SUM(CASE
                WHEN l.grade IN ('E', 'F', 'G') THEN 1
                ELSE 0
            END) / COUNT(*), 2
        ) AS subprime_share

    FROM loan l
    JOIN customer c
        ON l.customer_id = c.customer_id
    JOIN state_region sr
        ON l.state = sr.state

    GROUP BY sr.region
)

SELECT *,
    RANK() OVER (ORDER BY prime_share DESC) AS region_rank
FROM Regional_Analysis
ORDER BY region_rank;

-- **Note:** 
-- Grades A–B are classified as Prime and E–G as Sub-prime, as specified in the project brief. 
-- Grades C and D are not classified under either category but are included in the total regional loan count used as the denominator. 

-- Q2. Portfolio Health
-- Return the count and percentage of loans in each loan_status. 
-- Then calculate the bad-loan rate on all loans and on resolved loans, and explain in one line why the two numbers differ. 

-- Q2:Loan status distribution
SELECT
    loan_status,
    COUNT(*) AS total_loans,

    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM loan),
        2
    ) AS percentage

FROM loan
GROUP BY loan_status
ORDER BY total_loans DESC;

						       -- Bad-loan rates
WITH Portfolio_Metrics AS (
    SELECT
        COUNT(*) AS total_loans,

        SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END) AS bad_loans,

        SUM(CASE
            WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END) AS resolved_loans

    FROM loan
)

SELECT
    total_loans,
    bad_loans,
    resolved_loans,

    ROUND(
        bad_loans * 100.0 / total_loans,
        2
    ) AS bad_loan_rate_all_loans,

    ROUND(
        bad_loans * 100.0 / resolved_loans,
        2
    ) AS bad_loan_rate_resolved_loans

FROM Portfolio_Metrics;

-- Notes:

-- 1. Charged Off classification: Charged Off loans are included in both categories because they represent a bad credit outcome and have reached a final recorded status. 
-- A charge-off does not necessarily mean the debt has been recovered or legally settled.

-- 2. Resolved-loan denominator: Only Fully Paid, Charged Off and Default loans are considered resolved, as per the project definition. 
-- Current and delinquent loans are excluded because their final outcomes are unknown.

-- 3. Rounding: Percentages may not total exactly 100% due to rounding.


-- Q3: High-risk loan identification

SELECT
    l.loan_id,
    l.grade,
    l.loan_amount,
    l.funded_amount,
    l.installment,
    c.annual_inc,

    ROUND(
        (l.installment * 12) / NULLIF(c.annual_inc, 0) * 100,
        2
    ) AS PTI,

    CASE
        WHEN l.grade IN ('E', 'F', 'G')
             AND c.annual_inc < 45000
             AND (
                 l.loan_amount > 20000
                 OR (l.installment * 12 / NULLIF(c.annual_inc, 0)) * 100 > 15
             )
        THEN 'High Risk'

        WHEN l.grade IN ('E', 'F', 'G')
             OR c.annual_inc < 45000
             OR l.loan_amount > 20000
             OR (l.installment * 12 / NULLIF(c.annual_inc, 0)) * 100 > 15
        THEN 'Medium Risk'

        ELSE 'Low Risk'
    END AS risk_category

FROM loan l
JOIN customer c
    ON l.customer_id = c.customer_id;


WITH Risk_Classification AS (

    SELECT
        l.loan_id,
        l.funded_amount,
        l.loan_status,

        CASE
            WHEN l.grade IN ('E', 'F', 'G')
                 AND c.annual_inc < 45000
                 AND (
                     l.loan_amount > 20000
                     OR (l.installment * 12 / NULLIF(c.annual_inc, 0)) * 100 > 15
                 )
            THEN 'High Risk'

            WHEN l.grade IN ('E', 'F', 'G')
                 OR c.annual_inc < 45000
                 OR l.loan_amount > 20000
                 OR (l.installment * 12 / NULLIF(c.annual_inc, 0)) * 100 > 15
            THEN 'Medium Risk'

            ELSE 'Low Risk'
        END AS risk_category

    FROM loan l
    JOIN customer c
        ON l.customer_id = c.customer_id
)

SELECT
    risk_category,

    COUNT(*) AS total_loans,

    SUM(funded_amount) AS total_funded_amount,

    SUM(CASE
        WHEN loan_status IN ('Charged Off', 'Default')
        THEN 1 ELSE 0
    END) AS bad_loans,

    SUM(CASE
        WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
        THEN 1 ELSE 0
    END) AS resolved_loans,

    ROUND(
        100.0 * SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS actual_bad_loan_rate

FROM Risk_Classification

GROUP BY risk_category
ORDER BY actual_bad_loan_rate DESC;

-- Disclaimer Note:
-- Income Benchmark: ₹45,000 is used as the threshold for the lowest income band, as specified in the project’s income segmentation. 
				   -- It is a project-defined benchmark, not a universal lending standard.
-- High-Risk Criteria: High Risk requires all three conditions: Grade E–G, annual income below ₹45,000, and either loan amount above ₹20,000 or PTI above 15%.
-- Actual Bad-Loan Rate: Calculated as Bad Loans (Charged Off + Default) divided by Resolved Loans (Fully Paid + Charged Off + Default), following the project definition. 
-- Current and delinquent loans are excluded because their final outcomes are not yet known.


-- Q4: Loan performance by state
-- Among states with at least 500 loans, find the 5 with the lowest bad-loan rate and the 5 with the highest. 
-- Compare their average loan amount and average interest rate, and say whether riskier states are being charged more.

WITH State_Performance AS (
    SELECT
        state,
        COUNT(*) AS total_loans,
        ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
        ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate,

        SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END) AS bad_loans,

        SUM(CASE
            WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END) AS resolved_loans,

        ROUND(
            100.0 * SUM(CASE
                WHEN loan_status IN ('Charged Off', 'Default')
                THEN 1 ELSE 0
            END)
            /
            NULLIF(SUM(CASE
                WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
                THEN 1 ELSE 0
            END), 0),
            2
        ) AS bad_loan_rate

    FROM loan
    GROUP BY state
    HAVING COUNT(*) >= 500
),

Ranked_States AS (
    SELECT *,
        ROW_NUMBER() OVER (
            ORDER BY bad_loan_rate ASC, state
        ) AS best_rank,

        ROW_NUMBER() OVER (
            ORDER BY bad_loan_rate DESC, state
        ) AS worst_rank

    FROM State_Performance
)

SELECT
    state,
    total_loans,
    avg_loan_amount,
    avg_interest_rate,
    bad_loan_rate,

    CASE
        WHEN best_rank <= 5 THEN 'Lowest Risk'
        WHEN worst_rank <= 5 THEN 'Highest Risk'
    END AS state_category

FROM Ranked_States
WHERE best_rank <= 5 OR worst_rank <= 5
ORDER BY bad_loan_rate;


-- Q5: Yearly loan growth
-- Return total loans and total funded amount per issue year, with year-over-year growth % from a window function (LAG). 
-- Then find the loan purposes with the fastest growth in funded amount between 2015 and 2019. 

-- Part A – Yearly loan count, funded amount and YoY growth

WITH Yearly_Analysis AS (
    SELECT
        issue_year,
        COUNT(*) AS total_loans,
        SUM(funded_amount) AS total_funded_amount
    FROM loan
    GROUP BY issue_year
),

Yearly_Growth AS (
    SELECT
        issue_year,
        total_loans,
        total_funded_amount,

        LAG(total_loans) OVER (
            ORDER BY issue_year
        ) AS previous_year_loans,

        LAG(total_funded_amount) OVER (
            ORDER BY issue_year
        ) AS previous_year_funded_amount

    FROM Yearly_Analysis
)

SELECT
    issue_year,
    total_loans,
    total_funded_amount,

    ROUND(
        100.0 * (total_loans - previous_year_loans)
        / NULLIF(previous_year_loans, 0),
        2
    ) AS loan_growth_pct,

    ROUND(
        100.0 * (total_funded_amount - previous_year_funded_amount)
        / NULLIF(previous_year_funded_amount, 0),
        2
    ) AS funded_amount_growth_pct

FROM Yearly_Growth
ORDER BY issue_year;

-- Part B – Fastest-growing loan purposes between 2015 and 2019

WITH Purpose_Growth AS (
    SELECT
        purpose,

        SUM(CASE
            WHEN issue_year = 2015 THEN funded_amount
            ELSE 0
        END) AS funded_2015,

        SUM(CASE
            WHEN issue_year = 2019 THEN funded_amount
            ELSE 0
        END) AS funded_2019

    FROM loan
    WHERE issue_year IN (2015, 2019)
    GROUP BY purpose
)

SELECT
    purpose,
    funded_2015,
    funded_2019,

    funded_2019 - funded_2015 AS absolute_growth,

    ROUND(
        100.0 * (funded_2019 - funded_2015)
        / NULLIF(funded_2015, 0),
        2
    ) AS growth_percentage

FROM Purpose_Growth
WHERE funded_2015 > 0
ORDER BY growth_percentage DESC;


-- Q6: Borrower profile and repayment
-- Since each customer has only one loan, profile borrowers instead: by home_ownership and by verification_status, return loan count, average loan amount, repayment rate and bad-loan rate. 
-- Explain why verified-income borrowers show a higher bad-loan rate than unverified ones. 

-- Part A – By home ownership

SELECT
    c.home_ownership,
    COUNT(*) AS total_loans,
    ROUND(AVG(l.loan_amount), 2) AS avg_loan_amount,

    ROUND(
        100.0 * SUM(CASE
            WHEN l.loan_status = 'Fully Paid'
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS repayment_rate,

    ROUND(
        100.0 * SUM(CASE
            WHEN l.loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS bad_loan_rate

FROM loan l
JOIN customer c
    ON l.customer_id = c.customer_id

GROUP BY c.home_ownership
ORDER BY bad_loan_rate DESC;

-- Part B – By verification status

SELECT
    c.verification_status,
    COUNT(*) AS total_loans,
    ROUND(AVG(l.loan_amount), 2) AS avg_loan_amount,

    ROUND(
        100.0 * SUM(CASE
            WHEN l.loan_status = 'Fully Paid'
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS repayment_rate,

    ROUND(
        100.0 * SUM(CASE
            WHEN l.loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN l.loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS bad_loan_rate

FROM loan l
JOIN customer c
    ON l.customer_id = c.customer_id

GROUP BY c.verification_status
ORDER BY bad_loan_rate DESC;


-- Q7: Interest rate analysis
-- Calculate the average interest rate by grade, by purpose and by region. 
-- Then put average interest rate next to bad-loan rate for each grade, and say whether pricing rises in line with risk. 

-- Part A – Average interest rate by grade

SELECT
    grade,
    COUNT(*) AS total_loans,
    ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate
FROM loan
GROUP BY grade
ORDER BY grade;

-- Part B – Average interest rate by purpose

SELECT
    purpose,
    COUNT(*) AS total_loans,
    ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate
FROM loan
GROUP BY purpose
ORDER BY avg_interest_rate DESC;

-- Part C – Average interest rate by region

SELECT
    sr.region,
    COUNT(*) AS total_loans,
    ROUND(AVG(l.int_rate) * 100, 2) AS avg_interest_rate
FROM loan l
JOIN state_region sr
    ON l.state = sr.state
GROUP BY sr.region
ORDER BY avg_interest_rate DESC;

-- Part D – Interest rate versus bad-loan rate by grade

SELECT
    grade,
    COUNT(*) AS total_loans,
    ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate,

    SUM(CASE
        WHEN loan_status IN ('Charged Off', 'Default')
        THEN 1 ELSE 0
    END) AS bad_loans,

    SUM(CASE
        WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
        THEN 1 ELSE 0
    END) AS resolved_loans,

    ROUND(
        100.0 * SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS bad_loan_rate

FROM loan
GROUP BY grade
ORDER BY grade;

-- Q8: Loan purpose trends
-- Rank loan purposes by number of loans and by funded amount, with each purpose's bad-loan rate and share of total principal lost. 
-- Name the purposes Goldman Sachs should grow and the ones it should tighten. 

WITH Purpose_Analysis AS (
    SELECT
        purpose,
        COUNT(*) AS total_loans,
        SUM(funded_amount) AS total_funded_amount,

        SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN funded_amount ELSE 0
        END) AS principal_lost,

        SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END) AS bad_loans,

        SUM(CASE
            WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END) AS resolved_loans

    FROM loan
    GROUP BY purpose
),

Portfolio_Loss AS (
    SELECT SUM(funded_amount) AS total_principal_lost
    FROM loan
    WHERE loan_status IN ('Charged Off', 'Default')
)

SELECT
    p.purpose,
    p.total_loans,
    p.total_funded_amount,
    p.principal_lost,

    ROUND(
        100.0 * p.bad_loans / NULLIF(p.resolved_loans, 0),
        2
    ) AS bad_loan_rate,

    ROUND(
        100.0 * p.principal_lost
        / NULLIF(pl.total_principal_lost, 0),
        2
    ) AS share_of_total_principal_lost,

    RANK() OVER (
        ORDER BY p.total_loans DESC
    ) AS volume_rank,

    RANK() OVER (
        ORDER BY p.total_funded_amount DESC
    ) AS funded_amount_rank

FROM Purpose_Analysis p
CROSS JOIN Portfolio_Loss pl
ORDER BY funded_amount_rank;


-- Q9. Income versus default
-- Group borrowers into the five income bands and return, for each band, loan count, average loan amount, average interest rate, average PTI and bad-loan rate. 
-- Describe how risk changes as income rises. 

WITH Income_Analysis AS (
    SELECT
        l.loan_id,
        l.loan_amount,
        l.int_rate,
        l.installment,
        l.loan_status,
        c.annual_inc,

        CASE
            WHEN c.annual_inc < 45000 THEN 'Below 45K'
            WHEN c.annual_inc < 60000 THEN '45K-60K'
            WHEN c.annual_inc < 75000 THEN '60K-75K'
            WHEN c.annual_inc < 100000 THEN '75K-100K'
            ELSE '100K and Above'
        END AS income_band,

        (l.installment * 12)
        / NULLIF(c.annual_inc, 0) * 100 AS PTI

    FROM loan l
    JOIN customer c
        ON l.customer_id = c.customer_id
)

SELECT
    income_band,
    COUNT(*) AS total_loans,
    ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
    ROUND(AVG(int_rate) * 100, 2) AS avg_interest_rate,
    ROUND(AVG(PTI), 2) AS avg_PTI,

    ROUND(
        100.0 * SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END)
        /
        NULLIF(SUM(CASE
            WHEN loan_status IN ('Fully Paid', 'Charged Off', 'Default')
            THEN 1 ELSE 0
        END), 0),
        2
    ) AS bad_loan_rate

FROM Income_Analysis
GROUP BY income_band
ORDER BY
    CASE income_band
        WHEN 'Below 45K' THEN 1
        WHEN '45K-60K' THEN 2
        WHEN '60K-75K' THEN 3
        WHEN '75K-100K' THEN 4
        ELSE 5
    END;
    
    
-- Q10: Delinquent loan monitoring
-- List every currently delinquent loan (In Grace Period, Late 16–30, Late 31–120), with customer_id, state, grade, loan amount, installment, PTI and status. 
-- Rank them within each state by severity (Late 31–120 first) and then by funded amount (DENSE_RANK), and return the top 10 per state plus the total amount at risk by status. 


-- Part A – Top 10 delinquent loans per state

WITH Delinquent_Loans AS (
    SELECT
        l.loan_id,
        l.customer_id,
        l.state,
        l.grade,
        l.loan_amount,
        l.funded_amount,
        l.installment,
        l.loan_status,

        ROUND(
            (l.installment * 12)
            / NULLIF(c.annual_inc, 0) * 100,
            2
        ) AS PTI,

        CASE
            WHEN l.loan_status = 'Late (31-120 days)' THEN 1
            WHEN l.loan_status = 'Late (16-30 days)' THEN 2
            WHEN l.loan_status = 'In Grace Period' THEN 3
        END AS severity_rank

    FROM loan l
    JOIN customer c
        ON l.customer_id = c.customer_id

    WHERE l.loan_status IN (
        'In Grace Period',
        'Late (16-30 days)',
        'Late (31-120 days)'
    )
),

Ranked_Delinquent_Loans AS (
    SELECT *,
        DENSE_RANK() OVER (
            PARTITION BY state
            ORDER BY severity_rank ASC, funded_amount DESC
        ) AS state_rank

    FROM Delinquent_Loans
)

SELECT
    loan_id,
    customer_id,
    state,
    grade,
    loan_amount,
    funded_amount,
    installment,
    PTI,
    loan_status,
    state_rank

FROM Ranked_Delinquent_Loans
WHERE state_rank <= 10
ORDER BY state, state_rank;

-- Part B – Total amount at risk by delinquency status

SELECT
    loan_status,
    COUNT(*) AS total_loans,
    SUM(funded_amount) AS total_amount_at_risk

FROM loan

WHERE loan_status IN (
    'In Grace Period',
    'Late (16-30 days)',
    'Late (31-120 days)'
)

GROUP BY loan_status
ORDER BY
    CASE loan_status
        WHEN 'Late (31-120 days)' THEN 1
        WHEN 'Late (16-30 days)' THEN 2
        WHEN 'In Grace Period' THEN 3
    END;