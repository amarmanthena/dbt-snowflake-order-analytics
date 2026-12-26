-- One-time Snowflake setup for this project. Run as a user with SECURITYADMIN and SYSADMIN.
-- Separate roles for loading and transforming, so dbt can never write to raw data.

use role sysadmin;
create warehouse if not exists load_wh      warehouse_size = xsmall auto_suspend = 60 auto_resume = true initially_suspended = true;
create warehouse if not exists transform_wh warehouse_size = xsmall auto_suspend = 60 auto_resume = true initially_suspended = true;

create database if not exists raw;
create schema   if not exists raw.cdc;          -- landing zone for the Snowflake Kafka connector
create database if not exists analytics;        -- dbt builds everything here

use role securityadmin;
create role if not exists loader;
create role if not exists transformer;
create role if not exists reporter;

grant usage on warehouse load_wh to role loader;
grant usage on database raw to role loader;
grant all on schema raw.cdc to role loader;

grant usage on warehouse transform_wh to role transformer;
grant usage on database raw to role transformer;
grant usage on schema raw.cdc to role transformer;
grant select on all tables in schema raw.cdc to role transformer;
grant select on future tables in schema raw.cdc to role transformer;
grant all on database analytics to role transformer;

grant usage on warehouse transform_wh to role reporter;
grant usage on database analytics to role reporter;
grant usage on future schemas in database analytics to role reporter;
grant select on future tables in database analytics to role reporter;
grant select on future views in database analytics to role reporter;

-- Service users authenticate with key pairs, not passwords:
-- create user dbt_ci default_role = transformer rsa_public_key = '<public key>';
-- grant role transformer to user dbt_ci;

-- Keep spend predictable while experimenting.
use role accountadmin;
create resource monitor if not exists portfolio_monitor with credit_quota = 10
  triggers on 80 percent do notify on 100 percent do suspend;
alter warehouse transform_wh set resource_monitor = portfolio_monitor;
alter warehouse load_wh      set resource_monitor = portfolio_monitor;
