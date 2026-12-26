-- Type 2 slowly changing dimension built straight from the change log, no snapshots needed.
-- Updates that change nothing we track (for example a touched updated_at) are collapsed away.
with changes as (
    select
        customer_id,
        customer_name,
        email,
        tier,
        changed_at,
        lag({{ dbt.concat(["customer_name", "'|'", "email", "'|'", "tier"]) }})
            over (partition by customer_id order by changed_at) as previous_attributes,
        {{ dbt.concat(["customer_name", "'|'", "email", "'|'", "tier"]) }} as attributes
    from {{ ref('stg_customer_changes') }}
    where change_op != 'd'
),

versions as (
    select * from changes
    where previous_attributes is null or previous_attributes != attributes
)

select
    {{ dbt.hash(dbt.concat(["cast(customer_id as " ~ dbt.type_string() ~ ")", "'|'", "cast(changed_at as " ~ dbt.type_string() ~ ")"])) }}
                                                                   as customer_version_key,
    customer_id,
    customer_name,
    email,
    tier,
    changed_at                                                     as valid_from,
    lead(changed_at) over (partition by customer_id order by changed_at) as valid_to,
    lead(changed_at) over (partition by customer_id order by changed_at) is null as is_current,
    row_number() over (partition by customer_id order by changed_at) = 1     as is_first_version
from versions
