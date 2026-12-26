select
    order_date,
    coalesce(customer_tier_at_order, 'UNKNOWN') as customer_tier,
    count(*)                                    as order_count,
    sum(amount)                                 as revenue
from {{ ref('fct_orders') }}
where counts_as_revenue
group by 1, 2
