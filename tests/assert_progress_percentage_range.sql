-- Business rule: progress_percentage must be between 0 and 100.
-- A null progress_percentage is treated as a violation (explicit null check).
select enrollment_id, progress_percentage
from {{ ref('int_enrollment_metrics') }}
where progress_percentage is null
   or progress_percentage < 0
   or progress_percentage > 100