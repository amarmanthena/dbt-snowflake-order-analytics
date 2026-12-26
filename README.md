# dbt-snowflake-order-analytics

[![ci](https://github.com/amarmanthena/dbt-snowflake-order-analytics/actions/workflows/ci.yml/badge.svg)](https://github.com/amarmanthena/dbt-snowflake-order-analytics/actions/workflows/ci.yml)
[![docs](https://img.shields.io/badge/dbt%20docs-live-orange)](https://amarmanthena.github.io/dbt-snowflake-order-analytics/)
[![release](https://img.shields.io/github/v/release/amarmanthena/dbt-snowflake-order-analytics)](https://github.com/amarmanthena/dbt-snowflake-order-analytics/releases)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Turn raw change-data-capture logs into tested, analytics-ready tables in Snowflake with dbt: current order state,
customer history as a type 2 dimension, and revenue that reconciles to the cent.

It's the warehouse half of [cdc-order-pipeline](../cdc-order-pipeline): Debezium streams SQL Server changes into
Kafka, the Snowflake Kafka connector lands them in `RAW.CDC`, and this project models them.

```mermaid
flowchart LR
    A[RAW.CDC<br/>change logs] --> B[staging<br/>typed, renamed]
    B --> C[int_orders_latest<br/>latest change wins]
    B --> D[dim_customers<br/>SCD type 2]
    C --> E[fct_orders<br/>incremental merge]
    D --> E
    E --> F[fct_daily_revenue]
    E --> G[customer_lifetime_value]
    D --> G
```

**Browse the models:** the [dbt docs site](https://amarmanthena.github.io/dbt-snowflake-order-analytics/) is rebuilt
from `main` on every push, with column descriptions, tests and the lineage graph.

**See it run on live data:** the [end-to-end demo](https://github.com/amarmanthena/cdc-order-pipeline/tree/main/e2e)
feeds this project from a running Debezium pipeline instead of seeds.

## What it shows

| Concern | How it's handled |
|---|---|
| CDC to current state | `qualify row_number()` keeps the latest change per order; source deletes stay as flagged rows |
| History without snapshots | `dim_customers` builds SCD2 windows from the change log with `lead()`, and collapses updates that change nothing tracked |
| Point-in-time joins | Each order gets the customer's tier at the moment it was placed, not today's tier |
| Late-arriving dimensions | An order that lands before its customer row falls back to the customer's first version |
| Cost on Snowflake | `fct_orders` is an incremental `merge` clustered by date; models are transient; warehouses auto-suspend under a resource monitor |
| Correctness | 22 data tests and 2 unit tests, including checks for SCD2 overlaps, one current version per customer, and revenue that reconciles to the order fact |
| Security | Separate `LOADER`, `TRANSFORMER` and `REPORTER` roles; key-pair auth; no secrets in the repo |
| Portability | Cross-database macros and a dispatched timestamp macro, so CI runs on DuckDB and production runs on Snowflake |

## Run it locally (no Snowflake account needed)

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
mkdir -p ~/.dbt && cp profiles.example.yml ~/.dbt/profiles.yml

dbt seed                                 # sample change logs stand in for RAW.CDC
dbt build --exclude resource_type:seed   # models, data tests and unit tests
```

## Run it on Snowflake

1. Run `snowflake/setup.sql` once to create the warehouses, databases, roles and resource monitor.
2. Point the Kafka connector at `RAW.CDC` (see `snowflake/kafka-connector.properties.example`), or load the seeds with
   `dbt seed --target snowflake --vars '{cdc_schema: CDC}'` for a quick demo.
3. Set `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER` and `SNOWFLAKE_PRIVATE_KEY_PATH`, then:

```bash
dbt build --target snowflake --vars '{cdc_schema: CDC}'
dbt source freshness --target snowflake --vars '{cdc_schema: CDC}'
```

## Models

| Model | Grain | Notes |
|---|---|---|
| `stg_customer_changes`, `stg_order_changes` | one row per source change | typed, renamed, timestamps converted from epoch ms |
| `int_orders_latest` | one row per order | latest change wins |
| `dim_customers` | one row per customer version | SCD2 with `valid_from`, `valid_to`, `is_current` |
| `fct_orders` | one row per order | incremental; tier at order time; `counts_as_revenue` flag |
| `fct_daily_revenue` | day by customer tier | excludes cancelled and deleted orders |
| `customer_lifetime_value` | one row per current customer | lifetime orders and revenue |

## What I'd add next

- Source freshness alerts wired to Slack
- Slim CI with `state:modified+` and deferral against production artifacts
- Data contracts (`contract: enforced`) on the marts that dashboards depend on
- A semantic layer metric for revenue so every tool computes it the same way
