# Parliamentary Data Cleaning and Audit

An independent R workflow for harmonizing historical parliamentary voting records and assessing data quality.

## Workflow

1. `01_data_cleaning.R` — Clean identifiers and labels, fill names using unambiguous matches and apply a party-label crosswalk and optional verified corrections.
2. `02_rollcall_audit.R` — Count party affiliations at the first and last observed roll-call in each chamber and year.
3. `03_roster_comparison.R` — Compare member records at those two roll-calls.

## Local inputs

- `data/raw/rollcalls.csv`: one row per observed member and roll-call, with columns `member_id`, `member_name`, `chamber`, `year`, `vote_date`, `rollcall_id`, `party_label`.
- `data/raw/party_crosswalk.csv`: `raw_label`, `standard_label`.
- Optional `data/raw/party_corrections.csv`: `member_id`, `chamber`, `year`, `vote_date`, `rollcall_id`, `corrected_party`.

Dates use YYYY-MM-DD. The roll-call ID resolves ordering within a date and should be sortable in the intended voting sequence. Roster differences describe observed voting participation rather than confirmed changes in parliamentary membership.

Install `readr`, `dplyr` and `stringr`, then run the scripts in order from the project directory. Inputs and generated outputs remain local.
