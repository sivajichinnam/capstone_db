# Online Course Enrollment Analytics — Business KPI and Technical Validation Report

**Project:** NTT DATA Capstone — Course Enrollment Analytics Platform
**Report date:** 2026-11-30
**Data state:** Post Batch 04 (latest processed state); Batch 05 pending
**All amounts:** INR, Indian digit grouping

## 1. Executive Summary
- 135 enrollments across 5 courses by 135 students. Gross fees ₹9,77,400, discounts ₹34,000, net ₹9,43,400.
- Average progress 53.77%; status-based completion 3.70% (5 of 135); dropout 5.93% (8 of 135).
- Data flow: Bronze 176 rows → Silver 135 (5 rejected by quality rules) → Snapshot 170 versions (135 active + 35 superseded) → Gold 135. All 5 reconciliation checks PASS.
- dbt data tests: 20/20 PASS in 12.37s — historical evidence from 2026-11-30 (job run 478819295198744, Course_Enrollment_dbt_Test_Evidence); not a live execution.
- Delivery: AI/BI dashboard with 5 sections, 47 widgets, and 13 SELECT-only datasets built on 11 Gold KPI views. No pipeline object was modified.

## 2. Objectives and Scope
(1) Deliver an executive KPI dashboard from the Gold serving layer with zero pipeline modification. (2) Reconcile every displayed number to the validated Gold views — no fabricated values. (3) Demonstrate initial vs incremental loading, course performance, engagement, and data-quality transparency. (4) Preserve all existing Workflow, dbt, Bronze, Silver, snapshot, and notebook objects (enhancement-only, SELECT-only policy).

## 3. Data Architecture and Gold Serving Layer
Medallion flow: source CSVs → Bronze (idempotent raw append) → Silver (MERGE, update-only-if-newer, quality rules) → dbt snapshot (change history) → Gold marts (fact + dimensions) → 11 Gold KPI views:
kpi_enrollment_summary, kpi_enrollment_status, kpi_monthly_enrollment_trend, kpi_course_performance, kpi_category_performance, kpi_learning_engagement, kpi_snapshot_history, kpi_data_reconciliation, kpi_batch_status, plus kpi_batch_growth and kpi_snapshot_changes (both new, created and validated 2026-11-30).
Every dashboard dataset is a SELECT-only query against these views — no writes, no dbt commands, no pipeline changes.

## 4. Executive Overview KPIs (Dashboard Section A)
| KPI | Live value |
| --- | --- |
| Total enrollments | 135 |
| Total students | 135 |
| Total courses | 5 |
| Gross course fees | ₹9,77,400 |
| Total discounts | ₹34,000 |
| Net course fees | ₹9,43,400 |
| Average progress | 53.77% |
| Completion rate (status-based) | 3.70% |

Interpretation: revenue capture is healthy (discounts are only 3.48% of gross); completion is low but the cohort is young (first enrollment 2026-09-01, latest 2026-10-25) with 122 learners still ACTIVE. Note: status-based completion (5 of 135) and the dbt progress-based completion metric (8 of 135, progress = 100%) are distinct definitions; the dashboard displays them separately by design.

## 5. Initial vs Incremental Analysis (Dashboard Section B)
Stage history reconstructed from snapshot history (kpi_batch_growth):
| Stage | Enrollments | Net fees | Avg progress | Avg learning minutes | Growth vs prior |
| --- | --- | --- | --- | --- | --- |
| Batch 01 — Initial load | 100 | ₹6,99,000 | 50.50% | 1,298.50 | — |
| Batch 02 — Incremental load | 110 | ₹7,68,900 | 52.02% | 1,295.77 | +10 enrollments, +₹69,900 |
| Current — latest processed state | 135 | ₹9,43,400 | 53.77% | 1,288.41 | +25 enrollments, +₹1,74,500 |

Snapshot run evidence (kpi_snapshot_changes): 2026-11-25 — 20 versions created = 10 new + 10 updated; 2026-11-27 — 25 versions = 15 new + 10 updated; 2026-11-29 — 25 versions = 10 new + 15 updated. These dates are pipeline snapshot run dates, not ingestion batch identifiers. The "Current" stage label is dynamic — it always reflects the latest processed state, whatever batch produced it; no totals are hardcoded anywhere in the dashboard.

## 6. Course and Category Performance (Dashboard Section C)
All five courses carry 27 enrollments each. Net course fees ranking: MACHINE LEARNING ₹2,49,250 (top) > DATA ENGINEERING ₹2,22,250 > CLOUD FUNDAMENTALS ₹1,82,500 > SQL ANALYTICS ₹1,60,900 > PYTHON FOUNDATIONS ₹1,28,500. Progress leader: CLOUD FUNDAMENTALS 60.30%. Status-based completion: CLOUD FUNDAMENTALS highest at 11.11% (3 of 27); SQL ANALYTICS and DATA ENGINEERING at 0.00%. Category net fees: AI & ML ₹2,49,250; DATA PLATFORMS ₹2,22,250; ANALYTICS ₹1,60,900; UNKNOWN ₹3,11,000 (54 enrollments) — PYTHON FOUNDATIONS (C101) and CLOUD FUNDAMENTALS (C103) are not yet mapped in dim_courses; this is surfaced transparently on the dashboard rather than hidden.

## 7. Engagement and Completion (Dashboard Section D)
Status mix: ACTIVE 122 (90.37%), DROPPED 8 (5.93%), COMPLETED 5 (3.70%). Learning totals: 1,73,935 minutes; average 1,288.41 minutes and 10.17 lessons completed per enrollment.
Engagement buckets: LOW 49 enrollments (36.30% of total; avg progress 21.27%; 1,377.45 min); MEDIUM 46 (34.07%; 57.85%; 1,289.50 min); HIGH 40 (29.63%; 88.90%; 1,178.08 min).
Interpretation: HIGH-engagement learners reach the highest progress with the fewest learning minutes — a time-efficiency signal. The LOW bucket (over a third of enrollments at ~21% progress) is the coaching-risk segment.

## 8. Data Quality and Reconciliation (Dashboard Section E)
Row counts: Bronze 176; Silver 135 current (135 distinct IDs; 5 rejected by quality rules); Snapshot 170 total versions (135 active + 35 superseded historical); Gold 135 (135 distinct IDs). Financial totals identical Silver ↔ Gold: gross ₹9,77,400, discounts ₹34,000, net ₹9,43,400. Zero net-fee formula violations; zero ID mismatches in either direction. All five checks PASS: row count (Silver = Gold), financial totals, net fee formula (net = gross − discount), ID alignment, and snapshot currency (active = Silver). Superseded snapshot versions are change history of the same enrollments and are kept separate from current counts. dbt test evidence (20/20 PASS, 2026-11-30) is displayed on the dashboard as labeled historical evidence, not as a live test run.

## 9. Validation and Pipeline Safety Audit
Dashboard validation (2026-11-30): all 13 datasets execute live and every returned value matches the independently verified Gold baseline exactly (summary, batch growth, snapshot changes, course, category, status, engagement, reconciliation, batch status). All 47 widgets were created with zero failures; INR counters render Indian-grouped values (₹9,77,400 / ₹34,000 / ₹9,43,400); all three filters are healthy. All current-state metrics are dynamic — every figure is a live query result, with no hardcoded values or literals.
Design note: the approved Section B design allowed a donut or stacked bar for the new-vs-updated chart; the implementation uses a grouped bar (snapshot run date on the x-axis, color = new vs updated). This was an intentional readability choice: grouped bars keep the 10/10, 15/10, and 10/15 counts separately readable per run date, whereas stacked bars visually merge the two series and a donut cannot show the per-run split without faceting. It remains unchanged pending approval.
Pipeline safety (read-only audit): Workflow Course_Enrollment_Automation_Pipeline (114408909698251) verified unchanged — four tasks in the same order (automated_batch_load → check_run_dbt → dbt_snapshot_gold with commands dbt deps, dbt snapshot, dbt run → finalize_automated_batch), 2-minute periodic schedule still PAUSED, and the latest of its 7 runs completed successfully on 2026-11-28 20:39 UTC with zero runs since. Control table shows Batch 03 and Batch 04 COMPLETE; Batch 05 has not been processed. Gold views returning baseline values confirms Bronze, Silver, snapshot, and Gold objects are unchanged. The dbt project remains at its validated state (20 data tests per the parsed manifest). The original business_kpi notebook is untouched; business_kpi_gold_demo is an additive companion notebook. No pipeline object was modified or executed during this work.

## 10. Business Recommendations and Manager Presentation Guidance
Recommendations: (1) Map C101 (PYTHON FOUNDATIONS) and C103 (CLOUD FUNDAMENTALS) categories in dim_courses to eliminate the UNKNOWN category (₹3,11,000 of net fees currently unclassified). (2) Prioritize coaching outreach for the 49 LOW-engagement learners. (3) Investigate 0.00% status-based completion in SQL ANALYTICS and DATA ENGINEERING. (4) Process Batch 05 and refresh — every dashboard figure updates automatically because all metrics are dynamic. (5) Pending approval: add dbt test to the pipeline's dbt task and publish the dashboard for stakeholders.
Manager presentation (5 minutes): Section A (60s) — headline enrollment and revenue KPIs, note the completion-definition caption. Section B (60s) — incremental growth story: 100 → 110 → 135 enrollments and ₹6,99,000 → ₹7,68,900 → ₹9,43,400 net fees, with the new-vs-updated snapshot evidence. Section C (75s) — course and category leaders; call out the UNKNOWN-category transparency note. Section D (60s) — engagement risk (LOW bucket) and the HIGH time-efficiency insight. Section E (45s) — data quality: every reconciliation check PASS, plus the labeled 20/20 dbt test evidence. Close (15s): the analytics run entirely on governed Gold views with zero pipeline risk, and the next data drop updates the dashboard automatically.
