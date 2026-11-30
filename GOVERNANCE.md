# Data Governance & PII Classification — Course Enrollment Analytics

Catalog: `capstone_practice` | Schemas: `source`, `bronze`, `silver`, `snapshot`, `dbt_dev`

## 1. PII classification (actual fields in this project)

| Field | Location | Classification | Rationale |
|---|---|---|---|
| `student_name` | Silver, stg/int dbt models, snapshot, `dim_students` | **Direct PII** | Names a natural person |
| `student_id` | Silver, all dbt models, snapshot, `fact_enrollments` | **PII-adjacent (indirect identifier)** | Pseudonymous key linkable to a person |
| `enrollment_id` | all layers | Business key (non-PII) | Transaction identifier |
| `course_id`, `course_name`, `category`, fees, dates, progress metrics | all layers | Non-sensitive business data | — |

No emails, phone numbers, addresses, or payment identifiers exist in this dataset.

**PII minimization applied in this project:** `student_name` is not propagated to `fact_enrollments` or the marts; it exists only in staging/intermediate models, `dim_students`, and the snapshot.

## 2. Implemented permissions (verified via Unity Catalog Permissions API on 2026-11-30)

* Catalog `capstone_practice`: group `account users` → `BROWSE` only.
* Schemas `source`, `bronze`, `silver`, `snapshot`, `dbt_dev`: **no explicit grants** (owner-only default).
* Net effect: only the project owner can read or write data. Deny-by-default is active, but there is no role differentiation between layers yet.

## 3. Proposed access-control matrix (NOT yet implemented — future policy)

| Layer | Data Engineer (owner) | Analyst | Viewer / Evaluator |
|---|---|---|---|
| Source volume (`input_files`) | READ VOLUME + WRITE VOLUME (ingestion only) | none | none |
| Bronze (raw + control tables) | SELECT, MODIFY | none | none |
| Silver (curated, contains PII) | SELECT, MODIFY | SELECT | none |
| Snapshot (history, contains PII) | SELECT, MODIFY | SELECT | none |
| `dbt_dev` (Gold views, PII-minimized) | SELECT, CREATE | SELECT | SELECT |

Rationale: raw and ingestion-control layers stay engineering-only; PII-bearing Silver/Snapshot are read-only for analysts; Gold analytics views are open to read-only consumers because they exclude `student_name`.

## 4. Implementation commands (proposed only — do NOT run without approval)

```sql
GRANT USE CATALOG ON CATALOG capstone_practice TO `analysts`;
GRANT USE SCHEMA ON SCHEMA capstone_practice.silver TO `analysts`;
GRANT SELECT ON SCHEMA capstone_practice.silver TO `analysts`;
GRANT USE SCHEMA ON SCHEMA capstone_practice.snapshot TO `analysts`;
GRANT SELECT ON SCHEMA capstone_practice.snapshot TO `analysts`;
GRANT USE SCHEMA ON SCHEMA capstone_practice.dbt_dev TO `analysts`;
GRANT SELECT ON SCHEMA capstone_practice.dbt_dev TO `analysts`;
GRANT USE SCHEMA ON SCHEMA capstone_practice.dbt_dev TO `viewers`;
GRANT SELECT ON SCHEMA capstone_practice.dbt_dev TO `viewers`;
```

## 5. Privacy controls & recommendations

* Keep `student_name` out of fact/mart models (already the case — verify on every model change).
* Consider a column mask on `silver.student_name` before sharing beyond the analytics team.
* Bronze/Silver retention and recovery: rely on Delta time travel; document restore baselines before demonstrations.
* Access reviews: list grants quarterly via `SHOW GRANTS ON CATALOG capstone_practice` and per schema.
* Never commit credentials, tokens, or raw CSV data to Git (see README.md, section 11).