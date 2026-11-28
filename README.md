# Automated Online Course Enrollment Analytics Pipeline

**Databricks · Delta Lake · Medallion Architecture · dbt · SCD Type 2 · Databricks Workflows · Git**

## 1. Project overview

This capstone builds an automated analytics pipeline for online course enrollment data. CSV batches arrive in a Databricks Unity Catalog Volume. A Databricks Workflow discovers and ingests unprocessed files, maintains Bronze and Silver Delta tables, executes dbt snapshots and analytics models when new data is available, and records completion in a file-control table.

The objective is to turn raw enrollment events into reliable, queryable reporting datasets while preserving enrollment-status history and avoiding duplicate processing on repeat runs.

### Business problem

An online learning platform needs to answer questions such as:

- How many enrollments exist, and how do they change over time?
- Which courses perform best?
- How do enrollment statuses evolve?
- Can analytics be refreshed automatically when a new CSV batch arrives?
- Can the pipeline safely recognize already-processed files and avoid unnecessary dbt work?

The pipeline addresses these needs through incremental file ingestion, curated enrollment records, historical snapshots, analytics views, and orchestrated processing.

## 2. Architecture

```mermaid
flowchart TD
    A[New enrollment CSV files] --> B[Unity Catalog Volume: input_files]
    B --> C[Databricks Workflow]
    C --> D[03_Automated_Batch_Load]
    D --> E[(Bronze Delta: raw enrollment records)]
    D --> F[(Silver Delta: curated current enrollments)]
    D --> G[(automated_file_control)]
    D --> H{run_dbt = true?}
    H -- Yes --> I[dbt deps → dbt snapshot → dbt run]
    H -- No --> N[Skip dbt refresh]
    F --> I
    I --> J[(SCD2 enrollment_snapshot)]
    I --> K[dbt Gold analytics views]
    J --> L[04_Finalize_Automated_Batch]
    K --> L
    L --> M[Mark batch COMPLETE]
```

**Separation of responsibilities:** Databricks notebooks handle file detection, ingestion, control metadata, and completion checks. Delta Lake stores the underlying tables. dbt manages historical snapshots and analytics SQL models. Databricks Workflows coordinates the sequence and branching.

## 3. Technology stack

| Tool / concept | Purpose in this project |
|---|---|
| **Databricks** | Unified environment for notebooks, SQL, compute, Unity Catalog, and orchestration. |
| **Apache Spark / PySpark** | Reads and processes enrollment batches in ingestion notebooks. |
| **Delta Lake** | Transactional storage for Bronze, Silver, snapshot, and control tables; supports table history and RESTORE. |
| **Unity Catalog** | Organizes data under catalog, schemas, tables, views, and volumes. |
| **Medallion architecture** | Separates raw, curated, and reporting-oriented data into Bronze, Silver, and Gold responsibilities. |
| **dbt** | Defines modular SQL transformations, runs analytics models, and maintains an SCD2 snapshot. |
| **Databricks Workflows / Jobs** | Runs ingestion, conditional dbt execution, and finalization in dependency order. |
| **Git** | Recommended source-control system for dbt SQL, notebooks, documentation, and change review. Actual remote repository setup is not verified in the available project record. |

## 4. Data organization

Catalog: `capstone_practice`

| Layer / purpose | Object | Type |
|---|---|---|
| Landing zone | `/Volumes/capstone_practice/source/input_files/` | Unity Catalog Volume path |
| Bronze | `capstone_practice.bronze.course_enrollments_bronze` | Delta table |
| Silver | `capstone_practice.silver.course_enrollments_silver` | Delta table |
| Ingestion control | `capstone_practice.bronze.automated_file_control` | Delta table |
| Historical snapshot | `capstone_practice.snapshot.enrollment_snapshot` | Delta table |
| Gold / dbt | `capstone_practice.dbt_dev.*` | Views (verified for the eight models below) |

### dbt views in `dbt_dev`

- `stg_course_enrollments`
- `int_enrollment_metrics`
- `dim_courses`
- `dim_date`
- `dim_students`
- `fact_enrollments`
- `mart_course_performance`
- `mart_enrollment_summary`

**Important:** These eight dbt objects were verified as **views**, not Delta tables. `DESCRIBE HISTORY` cannot be used on them. They resolve their SQL against their underlying data sources; the specific dependency chain for each view should be checked with its dbt model SQL or lineage.

## 5. Medallion architecture in this project

### Bronze — source ingestion and traceability

The Bronze table holds ingested enrollment records from source CSV batches. It provides the foundation for traceability and replay. The automated loader discovers files in the input Volume and processes eligible files into the data pipeline.

Bronze is not the primary business-reporting layer. It is the durable ingestion layer from which downstream curation is performed.

### Silver — cleaned, current enrollment state

The Silver table holds curated enrollment records. The observed Batch 03 `MERGE` inserted **15** new enrollment records and updated **10** existing records, taking Silver from **110** to **125** rows.

That distinction matters: a batch of 25 input rows does not necessarily mean 25 new business entities. Some rows represent changes to enrollments already present.

### Gold — analytics-ready business models

The dbt Gold models expose dimensions, a fact view, intermediate metrics, and reporting marts for course/enrollment analysis. The `fact_enrollments` view matched the current Silver enrollment count during testing.

Gold is a **logical analytics layer**, not necessarily a physical table layer. In this project the verified Gold models are views.

### Historical snapshot — changes over time

The `enrollment_snapshot` table preserves historical versions of enrollment records using dbt snapshots. A current version has `dbt_valid_to IS NULL`; a historical version has a non-null `dbt_valid_to`.

After Batch 03, the snapshot contained **145 total versions: 125 active and 20 historical**. This allows analysis of past states without treating historical rows as extra current enrollments.

## 6. Business key, technical keys, and change detection

### Enrollment business key

The pipeline's record-matching identifier is **`enrollment_id`**. It identifies the enrollment business entity across batches and is used to compare Silver enrollment IDs with active snapshot enrollment IDs during final validation.

For example, if an enrollment appears in an earlier batch and arrives again with a changed status, the new row updates that enrollment's current Silver state instead of creating a second current enrollment. The snapshot can preserve the older version as history.

**Business key vs. batch key:**

- `enrollment_id` identifies a business enrollment.
- `source_file` identifies an ingested file in the control table.
- `batch_id` identifies the processing batch, such as `Batch 03`.

These keys serve different purposes. File/batch identity should not be used as a substitute for the enrollment business key.

### SCD Type 2 (SCD2)

SCD2 retains old values as historical versions when tracked attributes change. Instead of overwriting all history, the snapshot closes the old version and records a new active version.

Conceptual example:

| enrollment_id | enrollment_status | dbt_valid_to | Interpretation |
|---|---|---|---|
| E0001 | PENDING | populated timestamp | Historical version |
| E0001 | ACTIVE | NULL | Current version |

*Illustrative values only; not a copied row from the actual project data.*

The exact snapshot `unique_key`, `strategy`, and `check_cols` or `updated_at` configuration should be documented from the dbt snapshot source file before claiming a particular change-detection strategy.

## 7. dbt in the pipeline

The Databricks native dbt task executes these commands in order:

```bash
dbt deps
dbt snapshot
dbt run
```

1. **`dbt deps`** installs declared dbt package dependencies, if any.
2. **`dbt snapshot`** updates the enrollment history table with changed versions.
3. **`dbt run`** creates or refreshes the dbt SQL models, including staging, intermediate, dimension, fact, and mart views.

Project location used by the Job:

```text
/Workspace/Users/sivajichinnam2459@gmail.com/Capstone Project/capstone_db
```

The dbt task is configured with catalog `capstone_practice`, schema `dbt_dev`, and a Serverless Starter Warehouse.

### Why use dbt instead of putting every SQL query in a notebook?

- Models are individually named, modular SQL assets.
- Dependencies between transformations are easier to understand.
- The same definitions can be reviewed and versioned in Git.
- Snapshots provide an established mechanism for historical change tracking.
- Staging, intermediate, and reporting responsibilities remain separated.

The available execution record verifies `dbt snapshot` and `dbt run`; it does **not** independently establish that `dbt test` is part of the scheduled Job. Adding `dbt test` is a recommended enhancement.

## 8. Databricks Job orchestration

Job: **`Course_Enrollment_Automation_Pipeline`**

| Order | Task | What it does |
|---|---|---|
| 1 | `automated_batch_load` | Runs notebook `03_Automated_Batch_Load` to discover and process eligible CSV files, and sets a task value named `run_dbt`. |
| 2 | `check_run_dbt` | If/else task compares `run_dbt` with `true`. |
| 3 | `dbt_snapshot_gold` | Runs dbt commands on the true branch to refresh history and analytics models. |
| 4 | `finalize_automated_batch` | Runs notebook `04_Finalize_Automated_Batch` after dbt and validates consistency before marking the batch complete. |

The Job was configured with **maximum concurrent runs = 1** and **queueing enabled** to reduce overlapping runs. A **2-minute recurring schedule** was enabled for testing. The Databricks Job Runs UI confirmed a successful run with trigger **By scheduler** (duration **1m 35s**).

### Control table and batch states

Control table: `capstone_practice.bronze.automated_file_control`

Known columns:

```text
source_file
batch_id
row_count
status
ingested_at
completed_at
file_size
modification_time
```

The flow uses `INGESTED` while a batch awaits downstream completion, and `COMPLETE` after the finalizer validates it. The loader also recognizes a pending `INGESTED` batch and can trigger dbt/finalization without reingesting the file.

The finalizer checks:

- The number of active snapshot rows equals the number of Silver rows.
- The Gold fact view count equals the Silver count.
- The set of active snapshot `enrollment_id` values matches the Silver IDs.

Only after these checks pass does it update the control record to `COMPLETE` and populate `completed_at`.

### No-new-file behavior

When there is no eligible new file and no pending batch, the loader sets `run_dbt = false`. **This behavior was verified in a subsequent scheduled run:** `automated_batch_load` succeeded (17s), `check_run_dbt` evaluated **False**, and both `dbt_snapshot_gold` and `finalize_automated_batch` were skipped. The screenshot verifies task branching; it does not independently provide a new post-skip table-count query.

## 9. Batch 03 end-to-end validation

Test source:

```text
/Volumes/capstone_practice/source/input_files/batch_03_automation.csv
```

The corrected CSV contained **25 valid rows** and zero duplicates. One test correction changed enrollment `E0130` from an invalid status to `ACTIVE` before the successful rerun.

### Verified before and after counts

| Dataset | Before Batch 03 | After Batch 03 | Interpretation |
|---|---:|---:|---|
| Bronze | 126 | 151 | 25 new raw rows |
| Silver | 110 | 125 | 15 new current enrollments; 10 updated |
| Snapshot total | 120 | 145 | 25 new historical/current snapshot versions |
| Snapshot active | 110 | 125 | One current version per enrollment |
| Snapshot historical | 10 | 20 | 10 additional closed versions |
| Gold fact view | 110 | 125 | Aligned with Silver current enrollments |
| Control records | 0 | 1 | Batch 03 tracking record |

### Successful finalization

The end-to-end Job run showed all four tasks succeeded. The control-table verification returned:

```text
batch_id:     Batch 03
row_count:    25
status:       COMPLETE
completed_at: 2026-11-28T19:58:10.411Z
```

This is important because an earlier run reported task success but left the control row `INGESTED`. The finalizer notebook's indentation/control-flow bug was corrected, the data was restored to a verified pre-Batch-03 baseline, and the pipeline was rerun successfully.

### Recovery and Delta time travel

During testing, the team inspected Delta histories and verified these pre-Batch-03 restore points:

| Table | Baseline version |
|---|---:|
| Bronze | 3 |
| Silver | 2 |
| Snapshot | 1 |
| Control | 1 |

Delta `RESTORE TABLE ... TO VERSION AS OF ...` was used to return the tables to the baseline before the successful retest. The Gold objects were views, so no separate Gold Delta restore was required. **These version numbers are historical facts about this particular test, not reusable recovery targets for future runs.** Always inspect current history before any restore.

### Repeat-run / idempotency evidence

After a repeat-run check, these counts were unchanged:

| Dataset | Count |
|---|---:|
| Bronze | 151 |
| Silver | 125 |
| Snapshot total | 145 |
| Gold fact | 125 |
| Control | 1 |

This verifies that no additional rows appeared in those datasets during the check. A later scheduled no-new-file run independently confirmed that the conditional task took its false branch and both downstream tasks were skipped.

## 10. Batch 04 scheduled-run validation

Test source: `/Volumes/capstone_practice/source/input_files/batch_04_enrollments.csv`

Batch 04 completed successfully with **25 source rows and 25 distinct enrollment IDs**. The Silver Delta history `MERGE` at version 8 reported `numSourceRows = 25`, `numTargetRowsInserted = 10`, and `numTargetRowsUpdated = 15`. Therefore the net increase of 10 Silver records is expected: the other 15 source rows updated existing enrollment entities.

| Dataset | After Batch 03 | After Batch 04 | Change |
|---|---:|---:|---:|
| Bronze | 151 | 176 | +25 |
| Silver | 125 | 135 | +10 |
| Snapshot total | 145 | 170 | +25 |
| Snapshot active | 125 | 135 | +10 |
| Snapshot historical | 20 | 35 | +15 |
| Gold fact view | 125 | 135 | +10 |

The Batch 04 finalizer returned `COMPLETE: Batch 04 /Volumes/capstone_practice/source/input_files/batch_04_enrollments.csv`.

### Scheduler and no-new-file evidence

- The Databricks Job Runs UI showed **By scheduler**, **Success**, and a **1m 35s** duration, confirming a scheduled run while the Job was configured to recur every **2 minutes**.
- In a later no-new-file workflow screenshot, `automated_batch_load` succeeded (17s), `check_run_dbt` succeeded with the **False** branch, and `dbt_snapshot_gold` and `finalize_automated_batch` were both **Skipped**.
- This confirms conditional avoidance of dbt work when no eligible new file is present. For a separate data-level idempotency assertion after that specific run, rerun the count query in Section 13.
- The Delta history record for the Batch 04 Silver MERGE itself lists `triggerType = manual`; the Job Runs UI is the direct evidence of a scheduler-triggered run. These should not be conflated into proof that the MERGE history row belongs to the same scheduler-triggered run.

## 11. Git and project version control

**Git is the recommended source-control layer** for this project. The available project record identifies a dbt project in the Databricks workspace, but does not verify a Git remote, branch strategy, or push history. Do not describe GitHub deployment or CI as completed until they are demonstrated.

A suggested repository structure is:

```text
course-enrollment-analytics/
├── README.md
├── notebooks/
│   ├── 03_Automated_Batch_Load.py
│   └── 04_Finalize_Automated_Batch.py
├── capstone_db/
│   ├── dbt_project.yml
│   ├── models/
│   │   ├── staging/
│   │   ├── intermediate/
│   │   └── marts/
│   ├── snapshots/
│   ├── packages.yml
│   └── ...
├── docs/
│   ├── architecture.md
│   └── validation.md
└── .gitignore
```

*Illustrative organization; the actual dbt file tree and exported notebook filenames should be checked before committing.*

Recommended Git workflow:

1. Export or sync the Databricks notebooks and dbt project into a Git-backed repository.
2. Work on a feature branch for changes to ingestion, snapshots, or marts.
3. Commit SQL, notebooks, configuration, and documentation together with descriptive messages.
4. Review changes via a pull request, run appropriate dbt validation, and merge into the main branch.
5. Point the production Job at an intentional, tested code revision where supported.

Do **not** commit credentials, access tokens, personal connection profiles, large CSV data, or generated `target/` and `dbt_packages/` directories. Store secrets in approved secret-management facilities.

## 12. Reproducing the workflow

The following is a high-level setup guide, not a copy-paste deployment script. It assumes the actual notebook code, dbt project, Unity Catalog permissions, and source data are available.

1. Create or select a Databricks workspace and Unity Catalog catalog named `capstone_practice`.
2. Create the `source`, `bronze`, `silver`, `snapshot`, and `dbt_dev` schemas as required.
3. Set up the `source.input_files` Volume and upload an enrollment CSV.
4. Create the Bronze, Silver, and control Delta tables with the schemas expected by the ingestion notebooks.
5. Add the dbt project and configure the catalog, target schema, model SQL, and snapshot definitions.
6. Configure the four Workflow tasks and their dependencies, including the `run_dbt` conditional branch.
7. Keep the schedule disabled while testing with a known batch.
8. Verify control-table completion, Bronze/Silver counts, active/historical snapshot counts, and Gold fact alignment.
9. Run again without adding a file; verify the false branch, skipped dbt task, and unchanged counts.
10. Enable the intended schedule and monitor scheduled executions. During capstone testing, a **2-minute schedule** was enabled and verified; adjust or pause it after testing to manage compute usage.

## 13. Example verification SQL

### Current row counts

```sql
SELECT 'Bronze' AS layer, COUNT(*) AS records
FROM capstone_practice.bronze.course_enrollments_bronze
UNION ALL
SELECT 'Silver', COUNT(*)
FROM capstone_practice.silver.course_enrollments_silver
UNION ALL
SELECT 'Snapshot Total', COUNT(*)
FROM capstone_practice.snapshot.enrollment_snapshot
UNION ALL
SELECT 'Snapshot Active', COUNT(*)
FROM capstone_practice.snapshot.enrollment_snapshot
WHERE dbt_valid_to IS NULL
UNION ALL
SELECT 'Gold Fact', COUNT(*)
FROM capstone_practice.dbt_dev.fact_enrollments
UNION ALL
SELECT 'Control', COUNT(*)
FROM capstone_practice.bronze.automated_file_control;
```

### Snapshot current versus historical

```sql
SELECT
    COUNT(*) AS total_versions,
    COUNT_IF(dbt_valid_to IS NULL) AS active_versions,
    COUNT_IF(dbt_valid_to IS NOT NULL) AS historical_versions
FROM capstone_practice.snapshot.enrollment_snapshot;
```

### File-processing status

```sql
SELECT batch_id, source_file, row_count, status, ingested_at, completed_at
FROM capstone_practice.bronze.automated_file_control
ORDER BY ingested_at DESC;
```

### Gold object types

```sql
SELECT table_name, table_type
FROM capstone_practice.information_schema.tables
WHERE table_schema = 'dbt_dev'
ORDER BY table_name;
```

## 14. Operational safeguards and limitations

- **Avoid concurrent runs:** Max concurrency is set to one, with queueing enabled.
- **Preserve recoverability:** Inspect Delta history and validate baseline versions before using RESTORE.
- **Do not delete Silver records just because they appeared in a new batch:** A batch can update previously existing business entities.
- **Validate before completion:** The finalizer checks snapshot/Gold alignment before updating control status.
- **Keep control status meaningful:** `COMPLETE` means the validated downstream processing finished, not merely that a CSV was read.
- **Views are not Delta tables:** Gold views have no independent Delta history to restore.
- **A row-count check is necessary but not sufficient:** Also validate business-key uniqueness, field quality, referential consistency, and expected status values.
- **Schedule management:** A 2-minute schedule was verified for testing. For ongoing operation, choose a practical cadence or pause the schedule to avoid unnecessary runs.

## 15. Future enhancements

- Add `dbt test` to the Job and define uniqueness, non-null, relationship, and accepted-value tests.
- Add a clear data contract for CSV columns and accepted enrollment statuses.
- Document the exact snapshot strategy and dbt model lineage from source code.
- Add Job failure alerts, retries, and operational dashboards.
- Record batch-level audit metrics and rejected-row details.
- Formalize Git-backed deployment and environment-specific configuration.
- Verify that file modification and reprocessing policies meet the business requirement.
- Add reporting dashboards using the Gold marts.

## 16. Current project status

| Capability | Status |
|---|---|
| Bronze and Silver ingestion | Verified with Batches 03 and 04 |
| Silver MERGE inserts and updates | Batch 04: 10 inserted, 15 updated (Delta history) |
| dbt snapshot and Gold model execution | Verified with Batch 04 counts |
| SCD2 active/historical history | Verified: 170 total, 135 active, 35 historical after Batch 04 |
| Batch control finalization | Verified: Batch 03 and Batch 04 `COMPLETE` |
| Repeat-run row counts unchanged | Verified after Batch 03 |
| No-new-file dbt skip branch | Verified in workflow task screenshot |
| 2-minute scheduled execution | Verified: By scheduler, Success, 1m 35s |
| Git remote and repository integration | Confirmed — connected and pushed to GitHub |

---

**Project takeaway:** This capstone demonstrates how Databricks, Delta Lake, the Medallion pattern, dbt, and Workflow orchestration can work together to ingest new enrollment batches, preserve business history, expose analytics models, and validate processing before declaring a batch complete.
