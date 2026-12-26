# Changelog

All notable changes to this project are written down here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-26

### Added
- Staging, intermediate and mart models over Debezium change logs: latest order state, SCD2 customer history,
  incremental order fact with the customer's tier at order time, daily revenue and lifetime value.
- 22 data tests and 2 unit tests, run on DuckDB in CI; Snowflake setup with separate roles and a resource monitor.
- `docs` workflow that publishes the dbt docs site to GitHub Pages on every push to `main`.

### Changed
- `PAID` is an accepted order status, for orders paid through the new payments service in the
  [end-to-end demo](https://github.com/amarmanthena/cdc-order-pipeline/tree/main/e2e).

[1.0.0]: https://github.com/amarmanthena/dbt-snowflake-order-analytics/releases/tag/v1.0.0
