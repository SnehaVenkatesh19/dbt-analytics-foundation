-- stg_orders.sql
-- Standardizes raw order data from source system.
-- One row per order. Converts amount from cents to dollars,
-- casts types, and normalizes status values.

with source as (
    select * from {{ ref('raw_orders') }}
),

cleaned as (
    select
        order_id,
        customer_id,
        order_date::date                         as order_date,
        lower(trim(status))                      as order_status,
        {{ cents_to_dollars('amount_cents') }}   as order_amount_usd,
        lower(trim(payment_method))              as payment_method
    from source
)

select * from cleaned
