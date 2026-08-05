-- dim_customers.sql
-- Customer dimension table enriched with order summary metrics.
-- One row per current customer. Joins staged customers with
-- aggregated order history for LTV and engagement analysis.
-- For historical tracking (SCD Type 2), see snapshots/customers_snapshot.sql

with customers as (
    select * from {{ ref('stg_customers') }}
),

order_summary as (
    select
        customer_id,
        count(order_id)                                      as total_orders,
        sum(completed_revenue_usd)                           as lifetime_value_usd,
        min(order_date)                                      as first_order_date,
        max(order_date)                                      as most_recent_order_date,
        count(case when order_status = 'completed' then 1 end) as completed_orders,
        count(case when order_status = 'failed' then 1 end)    as failed_orders,
        count(case when order_status = 'refunded' then 1 end)  as refunded_orders
    from {{ ref('fct_orders') }}
    group by 1
),

final as (
    select
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.plan_type,
        c.customer_status,
        c.signup_date,
        c.updated_at,

        -- Order history
        coalesce(o.total_orders, 0)          as total_orders,
        coalesce(o.lifetime_value_usd, 0)    as lifetime_value_usd,
        o.first_order_date,
        o.most_recent_order_date,
        coalesce(o.completed_orders, 0)      as completed_orders,
        coalesce(o.failed_orders, 0)         as failed_orders,
        coalesce(o.refunded_orders, 0)       as refunded_orders,

        -- Derived segments
        case
            when coalesce(o.lifetime_value_usd, 0) >= 1000 then 'high_value'
            when coalesce(o.lifetime_value_usd, 0) >= 100  then 'mid_value'
            else 'low_value'
        end                                  as value_segment

    from customers c
    left join order_summary o
        on c.customer_id = o.customer_id
)

select * from final
