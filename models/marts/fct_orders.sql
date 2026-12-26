{{
  config(
    materialized='incremental',
    unique_key='order_id',
    incremental_strategy=('merge' if target.type == 'snowflake' else 'delete+insert'),
    cluster_by=['order_date'],
    on_schema_change='append_new_columns'
  )
}}

-- One row per order with the customer's tier at the time the order was placed.
-- Incremental runs only reprocess orders that changed since the last run.
with changed_orders as (
    select distinct order_id
    from {{ ref('stg_order_changes') }}
    {% if is_incremental() %}
    where changed_at > (select max(last_changed_at) from {{ this }})
    {% endif %}
),

latest as (
    select l.*
    from {{ ref('int_orders_latest') }} as l
    inner join changed_orders as c on c.order_id = l.order_id
),

customer_versions as (
    select * from {{ ref('dim_customers') }}
)

select
    o.order_id,
    o.customer_id,
    v.customer_version_key,
    v.tier                                   as customer_tier_at_order,
    o.status,
    o.amount,
    o.created_at,
    cast(o.created_at as date)               as order_date,
    o.is_deleted,
    (o.status != 'CANCELLED' and not o.is_deleted) as counts_as_revenue,
    o.last_changed_at
from latest as o
left join customer_versions as v
    on  v.customer_id = o.customer_id
    -- An order placed before the customer row arrived (late-arriving dimension) uses the first version.
    and (o.created_at >= v.valid_from or v.is_first_version)
    and (o.created_at <  v.valid_to   or v.valid_to is null)
