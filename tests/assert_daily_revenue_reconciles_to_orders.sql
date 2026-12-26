-- The daily rollup must add up to the order-level fact, to the cent.
with daily as (select sum(revenue) as total from {{ ref('fct_daily_revenue') }}),
     orders as (select sum(amount) as total from {{ ref('fct_orders') }} where counts_as_revenue)
select daily.total as daily_total, orders.total as orders_total
from daily cross join orders
where daily.total != orders.total
