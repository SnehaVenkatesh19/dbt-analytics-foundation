{% snapshot customers_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='timestamp',
        updated_at='updated_at',
        invalidate_hard_deletes=True
    )
}}

-- SCD Type 2 snapshot of customer attributes.
-- Tracks historical changes to plan_type and customer_status over time.
-- Each row represents a customer's state during a specific time window.
-- New rows are inserted when updated_at changes; the previous row is closed
-- by setting dbt_valid_to to the new record's effective timestamp.
--
-- Key columns added by dbt snapshot:
--   dbt_scd_id      — surrogate key for the snapshot row
--   dbt_valid_from  — when this version of the record became active
--   dbt_valid_to    — when this version was superseded (null = current)
--   dbt_updated_at  — source updated_at value that triggered the snapshot

select
    customer_id,
    first_name,
    last_name,
    email,
    plan_type,
    customer_status,
    signup_date,
    updated_at

from {{ ref('stg_customers') }}

{% endsnapshot %}
