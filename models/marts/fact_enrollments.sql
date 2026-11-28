{{ config(materialized='view') }}

select
    enrollment_id,
    student_id,
    course_id,
    enrollment_date as date_key,

    course_fee,
    discount,
    net_course_fee,

    progress_percentage,
    learning_minutes,
    lessons_completed,

    enrollment_status,
    is_completed,
    engagement_level,

    updated_at

from {{ ref('int_enrollment_metrics') }}