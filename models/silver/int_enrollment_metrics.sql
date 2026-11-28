{{ config(materialized='view') }}

select
    enrollment_id,
    student_id,
    student_name,
    course_id,
    course_name,
    category,
    enrollment_date,
    course_fee,
    discount,
    net_course_fee,
    progress_percentage,
    enrollment_status,
    learning_minutes,
    lessons_completed,
    updated_at,

    case
        when progress_percentage = 100 then 1
        else 0
    end as is_completed,

    case
        when progress_percentage >= 75 then 'HIGH'
        when progress_percentage >= 40 then 'MEDIUM'
        else 'LOW'
    end as engagement_level

from {{ ref('stg_course_enrollments') }}