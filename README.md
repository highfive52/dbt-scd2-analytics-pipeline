# analytics_dbt_scd2_airflow

## Overview
This dbt project builds an analytics warehouse with SCD2 customer history and incremental fact models.

The seed data in this repository is synthetic and intended for CI/testing and model validation.

The pipeline is:
1. `raw` source tables are read from schema `raw` (or `ci_schema` in CI).
2. Staging models (`stg_*`) clean and deduplicate source records.
3. Snapshot `customer_scd2_snapshot` tracks historical customer changes using `updated_at`.
4. `dim_customer` creates versioned customer rows with `customer_version_sk`, `valid_from`, `valid_to`, and `is_current`.
5. `fact_sales` links each transaction to the correct customer version at transaction time.
6. `fact_web_signals` aggregates web events in the 7-day lookback window before each transaction.

## Project Configuration
Defined in `dbt_project.yml`:
- `staging` models are materialized as `table`.
- `dimensions` and `facts` are materialized as `incremental`.
- snapshots target schema is configured by environment (`ci_schema` in CI, `snapshots` otherwise).
- seeds are configured with explicit timestamp column types for CI/Prod consistency.

## Key Models
- `models/staging/stg_customers.sql`
- `models/staging/stg_sales_transactions.sql`
- `models/staging/stg_web_events.sql`
- `snapshots/customer_scd2_snapshot.sql`
- `models/dimensions/dim_customer.sql`
- `models/dimensions/dim_web_events.sql`
- `models/facts/fact_sales.sql`
- `models/facts/fact_web_signals.sql`

## Local Setup
Install Python dependencies:

```bash
pip install -r requirements.txt
```

Install dbt packages:

```bash
dbt deps
```

Create a local `profiles/profiles.yml` file. The `profiles/` directory is gitignored and is intended for local-only configuration.

Example profile:

```yaml
analytics_dbt_scd2_airflow:
  target: dev
  outputs:
    dev:
      type: postgres
      host: localhost
      user: appuser
      password: your-local-password
      port: 5432
      dbname: analytics
      schema: dwh_snapshots
      threads: 1
```

## Running Locally
With `profiles/profiles.yml` in place, run:

```bash
dbt seed --target dev --profiles-dir ./profiles
dbt snapshot --target dev --profiles-dir ./profiles
dbt run --target dev --profiles-dir ./profiles
dbt test --target dev --profiles-dir ./profiles
```

## Testing
Current tests include:
- schema tests in `models/*/*.yml` (e.g. `not_null`, `unique`, accepted values)
- singular SCD2 integrity test:
  - `tests/test_dim_customer_scd2_integrity.sql`

Run tests with:

```bash
dbt test --target dev --profiles-dir ./profiles
```

## Pre-Commit
`.pre-commit-config.yaml` runs:

```bash
dbt compile --target dev --profiles-dir ./profiles
```

command to run pre-commit test:

```bash
pre-commit run --all-files
```

The hook is configured for SQL/YAML files and is set to `always_run: true`.

