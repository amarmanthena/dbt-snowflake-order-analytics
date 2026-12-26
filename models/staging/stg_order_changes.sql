select
    cast(id as bigint)                                   as order_id,
    cast(customer_id as bigint)                          as customer_id,
    upper(status)                                        as status,
    cast(amount as decimal(12, 2))                       as amount,
    {{ epoch_ms_to_timestamp('created_at_ms') }}         as created_at,
    __op                                                 as change_op,
    __op = 'd'                                           as is_deleted,
    {{ epoch_ms_to_timestamp('__source_ts_ms') }}        as changed_at
from {{ source('cdc', 'raw_orders_cdc') }}
