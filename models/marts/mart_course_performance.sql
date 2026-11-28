{{ config(materialized='view') }}

select
    c.course_id,
    c.course_name,
    c.category,

    count(f.enrollment_id) as total_enrollments,

    sum(f.course_fee) as gross_course_fees,
    sum(f.discount) as total_discounts,
    sum(f.net_course_fee) as total_net_course_fees,

    round(avg(f.progress_percentage), 2) as avg_progress,
    round(avg(f.learning_minutes), 2) as avg_learning_minutes,

    sum(f.lessons_completed) as total_lessons_completed,

    sum(
        case
            when f.is_completed = 1 then 1
            else 0
        end
    ) as completed_enrollments

from {{ ref('fact_enrollments') }} f

left join {{ ref('dim_courses') }} c
    on f.course_id = c.course_id

group by
    c.course_id,
    c.course_name,
    c.category