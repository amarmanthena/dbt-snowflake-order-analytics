{#- Converts Debezium's epoch-millisecond timestamps to a timezone-free UTC timestamp. -#}
{% macro epoch_ms_to_timestamp(column) -%}
  {{ return(adapter.dispatch('epoch_ms_to_timestamp', 'order_analytics')(column)) }}
{%- endmacro %}

{% macro default__epoch_ms_to_timestamp(column) -%}
  cast(to_timestamp({{ column }} / 1000) as {{ dbt.type_timestamp() }})
{%- endmacro %}

{% macro snowflake__epoch_ms_to_timestamp(column) -%}
  to_timestamp_ntz({{ column }}, 3)
{%- endmacro %}

{% macro duckdb__epoch_ms_to_timestamp(column) -%}
  make_timestamp(cast({{ column }} as bigint) * 1000)
{%- endmacro %}
