
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from pathlib import Path

# --------------------------------------------------
# 1. FILE LOCATION
# --------------------------------------------------

BASE_DIR = Path(__file__).resolve().parent

INPUT_FILE = BASE_DIR / "loans_clean.csv"

WATCHLIST_FILE = BASE_DIR / "high_risk_watchlist.csv"
SUMMARY_FILE = BASE_DIR / "risk_summary.txt"
CHART_FILE = BASE_DIR / "risk_by_state.png"

# --------------------------------------------------
# 2. LOAD DATA
# --------------------------------------------------

df = pd.read_csv(INPUT_FILE)

# Check required columns
required_columns = [
    "loan_id", "loan_amount", "loan_status",
    "grade", "PTI"
]

missing = [col for col in required_columns if col not in df.columns]

if missing:
    raise ValueError(f"Missing required columns: {missing}")

# Identify state column
if "state" in df.columns:
    state_col = "state"
elif "addr_state" in df.columns:
    state_col = "addr_state"
else:
    raise ValueError("No state or addr_state column found.")

# Convert numeric fields
df["PTI"] = pd.to_numeric(df["PTI"], errors="coerce")
df["loan_amount"] = pd.to_numeric(
    df["loan_amount"], errors="coerce"
)

# --------------------------------------------------
# 3. IDENTIFY HIGH-RISK LOANS
# --------------------------------------------------

late_condition = (
    df["loan_status"].astype(str).str.strip()
    == "Late (31-120 days)"
)

grade_condition = (
    df["grade"].astype(str).str.strip().str.upper()
    .isin(["E", "F", "G"])
)

pti_condition = df["PTI"] > 15

df["risk_category"] = np.select(
    [
        late_condition,
        grade_condition & pti_condition
    ],
    [
        "Critical",
        "High"
    ],
    default="Not High Risk"
)

watchlist = df[
    late_condition | (grade_condition & pti_condition)
].copy()

# Amount at risk
watchlist["amount_at_risk"] = watchlist["loan_amount"]

# Sort by severity and amount at risk
watchlist["severity_order"] = watchlist["risk_category"].map(
    {"Critical": 1, "High": 2}
)

watchlist = watchlist.sort_values(
    ["severity_order", "amount_at_risk"],
    ascending=[True, False]
)

# --------------------------------------------------
# 4. EXPORT HIGH-RISK WATCHLIST
# --------------------------------------------------

output_columns = [
    "loan_id", "loan_amount", "grade",
    "loan_status", "PTI", state_col,
    "risk_category", "amount_at_risk"
]

watchlist[output_columns].to_csv(
    WATCHLIST_FILE, index=False
)

# --------------------------------------------------
# 5. PREPARE RISK SUMMARY
# --------------------------------------------------

total_loans = len(df)
total_high_risk = len(watchlist)

total_amount_at_risk = watchlist["amount_at_risk"].sum()

state_summary = (
    watchlist.groupby(state_col)
    .agg(
        high_risk_loans=("loan_id", "count"),
        amount_at_risk=("amount_at_risk", "sum")
    )
    .sort_values("amount_at_risk", ascending=False)
)

grade_summary = (
    watchlist.groupby("grade")
    .agg(
        high_risk_loans=("loan_id", "count"),
        amount_at_risk=("amount_at_risk", "sum")
    )
    .sort_values("amount_at_risk", ascending=False)
)

status_summary = (
    watchlist.groupby("loan_status")
    .agg(
        high_risk_loans=("loan_id", "count"),
        amount_at_risk=("amount_at_risk", "sum")
    )
    .sort_values("amount_at_risk", ascending=False)
)

# --------------------------------------------------
# 6. CREATE AI-READY PROMPT
# --------------------------------------------------

ai_prompt = f"""
I have generated a high-risk loan watchlist.

Total loans analysed: {total_loans}
High-risk loans identified: {total_high_risk}
Total amount at risk: ${total_amount_at_risk:,.2f}

State-wise summary:
{state_summary.head(10).to_string()}

Grade-wise summary:
{grade_summary.to_string()}

Loan-status summary:
{status_summary.to_string()}

Please analyse these aggregated results.
Identify the major risk concentrations and suggest
three practical actions for the credit risk team.

Use only the information provided.
Do not invent figures or assume causation.
"""

# --------------------------------------------------
# 7. CREATE RISK SUMMARY TEXT FILE
# --------------------------------------------------

with open(SUMMARY_FILE, "w", encoding="utf-8") as file:

    file.write("GOLDMAN SACHS - CREDIT RISK WATCHLIST\n")
    file.write("=" * 45 + "\n\n")

    file.write(f"Total loans analysed: {total_loans:,}\n")
    file.write(f"High-risk loans: {total_high_risk:,}\n")
    file.write(
        f"Total amount at risk: ${total_amount_at_risk:,.2f}\n\n"
    )

    file.write("STATE-WISE SUMMARY\n")
    file.write(state_summary.to_string())
    file.write("\n\nGRADE-WISE SUMMARY\n")
    file.write(grade_summary.to_string())
    file.write("\n\nSTATUS-WISE SUMMARY\n")
    file.write(status_summary.to_string())

    file.write("\n\nAI-READY PROMPT\n")
    file.write("=" * 45 + "\n")
    file.write(ai_prompt)

# --------------------------------------------------
# 8. CREATE STATE-WISE RISK CHART
# --------------------------------------------------

top_states = state_summary.head(10).sort_values(
    "amount_at_risk"
)

plt.figure(figsize=(10, 6))

plt.barh(
    top_states.index.astype(str),
    top_states["amount_at_risk"]
)

plt.title("Top 10 States by High-Risk Loan Amount")
plt.xlabel("Amount at Risk ($)")
plt.ylabel("State")
plt.tight_layout()

plt.savefig(CHART_FILE, dpi=300)
plt.close()

# --------------------------------------------------
# 9. COMPLETION MESSAGE
# --------------------------------------------------

print("Risk Watchlist Automation Completed!")
print("-------------------------------------")
print(f"Total loans analysed: {total_loans:,}")
print(f"High-risk loans identified: {total_high_risk:,}")
print(f"Amount at risk: ${total_amount_at_risk:,.2f}")
print("\nFiles generated:")
print(WATCHLIST_FILE.name)
print(SUMMARY_FILE.name)
print(CHART_FILE.name)
