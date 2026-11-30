-- Business rule: net_course_fee must equal course_fee - discount.
-- Any NULL in course_fee, discount, or net_course_fee is a violation (explicit null checks).
select enrollment_id, course_fee, discount, net_course_fee
from {{ ref('fact_enrollments') }}
where course_fee is null
   or discount is null
   or net_course_fee is null
   or net_course_fee != course_fee - discount