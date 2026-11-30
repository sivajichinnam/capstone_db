-- Business rule: the Gold fact must contain exactly the same enrollment IDs as Silver.
-- A FULL OUTER JOIN catches records missing on either side; null keys on either side surface as failures.
with silver as (
    select enrollment_id
    from {{ source('silver', 'course_enrollments_silver') }}
),
gold as (
    select enrollment_id
    from {{ ref('fact_enrollments') }}
)
select coalesce(s.enrollment_id, g.enrollment_id) as enrollment_id,
       s.enrollment_id as in_silver,
       g.enrollment_id as in_gold
from gold g
full outer join silver s on g.enrollment_id = s.enrollment_id
where s.enrollment_id is null or g.enrollment_id is null