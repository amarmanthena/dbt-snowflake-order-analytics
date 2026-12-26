select
    cast(id as bigint)                                   as customer_id,
    name                                                 as customer_name,
    lower(email)                                         as email,
    upper(tier)                                          as tier,
    __op                                                 as change_op,
    {{ epoch_ms_to_timestamp('__source_ts_ms') }}        as changed_at
from {{ source('cdc', 'raw_customers_cdc') }}
