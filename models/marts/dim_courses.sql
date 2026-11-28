{{ config(materialized='view') }}

select
    course_id,
    max(course_name) as course_name,
    max(category) as category,
    max(course_fee) as course_fee

from {{ ref('int_enrollment_metrics') }}

group by course_id