{{ config(materialized='view') }}

select
    student_id,
    max(student_name) as student_name,
    count(distinct enrollment_id) as total_enrollments,
    count(distinct course_id) as total_courses,
    min(enrollment_date) as first_enrollment_date,
    max(enrollment_date) as latest_enrollment_date

from {{ ref('int_enrollment_metrics') }}

group by student_id