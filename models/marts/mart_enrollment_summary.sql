{{ config(materialized='view') }}

select
    count(*) as total_enrollments,

    count(distinct student_id) as total_students,
    count(distinct course_id) as total_courses,

    sum(course_fee) as gross_course_fees,
    sum(discount) as total_discounts,
    sum(net_course_fee) as total_net_course_fees,

    round(avg(progress_percentage), 2) as avg_progress,
    round(avg(learning_minutes), 2) as avg_learning_minutes,

    sum(lessons_completed) as total_lessons_completed,

    sum(
        case
            when is_completed = 1 then 1
            else 0
        end
    ) as completed_enrollments,

    round(
        100.0 * sum(
            case
                when is_completed = 1 then 1
                else 0
            end
        ) / nullif(count(*), 0),
        2
    ) as completion_rate_percentage

from {{ ref('fact_enrollments') }}