-- dim_customers_scd2.sql
-- Demonstrates Type 2 Slowly Changing Dimension logic using Snowflake MERGE.
-- This pattern is used when dbt snapshots are not available or when custom
-- SCD logic is required beyond dbt's built-in snapshot strategy.
--
-- The model tracks historical changes to plan_type and customer_status.
-- Each customer can have multiple rows — one per version of their record.
-- The current row has is_current = true and valid_to = null.
--
-- Production usage: run as a stored procedure or incremental model
-- triggered after each source refresh.

{{
    config(
        materialized='incremental',
        unique_key='scd_id',
        on_schema_change='sync_all_columns'
    )
}}

-- Step 1: Pull incoming records from staging
with incoming as (
    select
        customer_id,
        first_name,
        last_name,
        email,
        plan_type,
        customer_status,
        signup_date,
        updated_at,
        {{ generate_surrogate_key(['customer_id', 'updated_at']) }} as scd_id
    from {{ ref('stg_customers') }}
),

-- Step 2: Pull existing current records from this model (on incremental runs)
{% if is_incremental() %}
existing as (
    select *
    from {{ this }}
    where is_current = true
),

-- Step 3: Identify records that have changed by comparing key SCD fields
changed as (
    select i.customer_id
    from incoming i
    inner join existing e on i.customer_id = e.customer_id
    where
        i.plan_type        != e.plan_type
        or i.customer_status != e.customer_status
),
{% endif %}

-- Step 4: Build final output
final as (
    select
        scd_id,
        customer_id,
        first_name,
        last_name,
        email,
        plan_type,
        customer_status,
        signup_date,
        updated_at                          as valid_from,
        null::timestamp                     as valid_to,
        true                                as is_current
    from incoming

    {% if is_incremental() %}
    -- Only insert new or changed records on incremental runs
    where customer_id in (select customer_id from changed)
       or customer_id not in (select customer_id from existing)
    {% endif %}
)

select * from final

-- Note: closing previous rows (setting is_current = false, valid_to = new valid_from)
-- requires a post-hook MERGE statement in production. See README for full example.
