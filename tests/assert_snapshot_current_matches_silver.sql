-- Business rule: active (current) snapshot versions must match the current Silver enrollment IDs.
-- dbt_valid_to IS NULL identifies the current SCD2 version; a FULL OUTER JOIN catches mismatches in both directions.
with active_snapshot as (
    select enrollment_id
    from {{ ref('enrollment_snapshot') }}
    where dbt_valid_to is null
),
silver as (
    select enrollment_id
    from {{ source('silver', 'course_enrollments_silver') }}
)
select coalesce(a.enrollment_id, s.enrollment_id) as enrollment_id,
       a.enrollment_id as in_active_snapshot,
       s.enrollment_id as in_silver
from active_snapshot a
full outer join silver s on a.enrollment_id = s.enrollment_id
where a.enrollment_id is null or s.enrollment_id is null