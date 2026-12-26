select
    c.customer_id,
    c.customer_name,
    c.tier                                                        as current_tier,
    count(o.order_id)                                             as order_count,
    coalesce(sum(o.amount), 0)                                    as lifetime_revenue,
    min(o.order_date)                                             as first_order_date,
    max(o.order_date)                                             as last_order_date
from {{ ref('dim_customers') }} as c
left join {{ ref('fct_orders') }} as o
    on o.customer_id = c.customer_id and o.counts_as_revenue
where c.is_current
group by 1, 2, 3
