
-- Question 1: Portfolio Health
-- AI Prompt Version: V1

WITH Portfolio_Summary AS (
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
),

Status_Analysis AS (
    SELECT
        loan_status,
        COUNT(*) AS loan_count
    FROM loan
    GROUP BY loan_status
)

SELECT
    s.loan_status,

    s.loan_count,

    ROUND(
        s.loan_count * 100.0 / p.total_loans, 2
    ) AS status_percentage,

    p.total_loans,
    p.bad_loans,
    p.resolved_loans,

    ROUND(
        p.bad_loans * 100.0 / p.total_loans, 2
    ) AS overall_bad_loan_rate,

    ROUND(
        p.bad_loans * 100.0 / NULLIF(p.resolved_loans, 0), 2
    ) AS resolved_bad_loan_rate

FROM Status_Analysis s
CROSS JOIN Portfolio_Summary p
ORDER BY s.loan_count DESC;

-- Question 2: High-Risk Identification
-- AI Prompt Version: V1
 
SELECT
    loan_id,
    loan_amount,
    grade,
    loan_status,
    annual_inc,
    installment,
    ROUND(installment * 12.0 / NULLIF(annual_inc, 0) * 100, 2) AS PTI
FROM loan
WHERE loan_status = 'Late (31-120 days)';
    
    
    -- Question 3: Loan Purpose Analysis
-- AI Prompt Version: V1

SELECT
    purpose,

    COUNT(*) AS total_loans,

    ROUND(AVG(loan_amount), 2) AS avg_loan_amount,

    SUM(CASE
        WHEN loan_status IN ('Charged Off', 'Default')
        THEN 1 ELSE 0
    END) AS bad_loans,

    ROUND(
        SUM(CASE
            WHEN loan_status IN ('Charged Off', 'Default')
            THEN 1 ELSE 0
        END) * 100.0 / COUNT(*),
        2
    ) AS bad_loan_rate,

    ROUND(SUM(funded_amount), 2) AS total_funded_amount

FROM loan

GROUP BY purpose

ORDER BY bad_loan_rate DESC;