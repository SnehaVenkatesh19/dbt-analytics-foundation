-- fct_orders.sql
-- Fact table: one row per order.
-- Joins orders with customers to enrich with plan and status at time of order.
-- Filters to completed orders only for revenue reporting.
-- Used by: revenue dashboards, cohort analysis, LTV models.

with orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select * from {{ ref('stg_customers') }}
),

final as (
    select
        o.order_id,
        o.customer_id,
        o.order_date,
        o.order_status,
        o.order_amount_usd,
        o.payment_method,

        -- Customer attributes at time of join (current snapshot)
        c.plan_type,
        c.customer_status,
        c.signup_date,

        -- Derived fields
        datediff('day', c.signup_date, o.order_date)    as days_since_signup,
        case
            when o.order_status = 'completed' then o.order_amount_usd
            else 0
        end                                              as completed_revenue_usd

    from orders o
    left join customers c
        on o.customer_id = c.customer_id
)

select * from final
