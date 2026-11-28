{{ config(materialized='view') }}

select distinct
    enrollment_date as date_key,
    year(enrollment_date) as year,
    quarter(enrollment_date) as quarter,
    month(enrollment_date) as month,
    date_format(enrollment_date, 'MMMM') as month_name,
    day(enrollment_date) as day,
    dayofweek(enrollment_date) as day_of_week,
    date_format(enrollment_date, 'EEEE') as day_name

from {{ ref('int_enrollment_metrics') }}

where enrollment_date is not null