-- Fails if any two versions of the same customer are valid at the same moment.
select a.customer_id, a.customer_version_key, b.customer_version_key as overlapping_key
from {{ ref('dim_customers') }} as a
join {{ ref('dim_customers') }} as b
    on  a.customer_id = b.customer_id
    and a.customer_version_key != b.customer_version_key
    and a.valid_from < coalesce(b.valid_to, cast('9999-12-31' as {{ dbt.type_timestamp() }}))
    and b.valid_from < coalesce(a.valid_to, cast('9999-12-31' as {{ dbt.type_timestamp() }}))
