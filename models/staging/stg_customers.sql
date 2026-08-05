-- stg_customers.sql
-- Standardizes raw customer data from source system.
-- One row per customer. Cleans strings, casts types, and renames fields
-- to match enterprise naming conventions.

with source as (
    select * from {{ ref('raw_customers') }}
),

cleaned as (
    select
        customer_id,
        {{ clean_string('first_name') }}   as first_name,
        {{ clean_string('last_name') }}    as last_name,
        lower(trim(email))                 as email,
        lower(trim(plan_type))             as plan_type,
        lower(trim(status))                as customer_status,
        signup_date::date                  as signup_date,
        updated_at::timestamp              as updated_at
    from source
)

select * from cleaned
