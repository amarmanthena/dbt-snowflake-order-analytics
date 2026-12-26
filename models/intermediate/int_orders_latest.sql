-- Current state of every order: the most recent change wins. Deleted orders are kept and flagged.
select
    order_id,
    customer_id,
    status,
    amount,
    created_at,
    is_deleted,
    changed_at as last_changed_at
from {{ ref('stg_order_changes') }}
qualify row_number() over (partition by order_id order by changed_at desc) = 1
