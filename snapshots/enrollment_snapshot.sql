{% snapshot enrollment_snapshot %}

{{
    config(
        target_schema='snapshot',
        unique_key='enrollment_id',
        strategy='timestamp',
        updated_at='updated_at'
    )
}}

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
    updated_at
from {{ source('silver', 'course_enrollments_silver') }}

{% endsnapshot %}