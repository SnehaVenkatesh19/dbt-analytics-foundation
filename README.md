# analytics-foundation

A production-style dbt project built on Snowflake demonstrating core analytics engineering patterns:
custom macros, schema tests, staging/marts layer separation, schema.yml documentation, and Type 2 Slowly Changing Dimension (SCD) implementation.

---

## Project Structure

```
analytics-foundation/
├── models/
│   ├── staging/          # Source-aligned views — one model per source table
│   │   ├── stg_customers.sql
│   │   ├── stg_orders.sql
│   │   └── schema.yml    # Column-level tests and documentation
│   └── marts/            # Business-facing tables — wide, denormalized, ready to query
│       ├── fct_orders.sql
│       ├── dim_customers.sql
│       ├── dim_customers_scd2.sql
│       └── schema.yml
├── macros/
│   ├── cents_to_dollars.sql       # Converts integer cents to decimal USD
│   ├── clean_string.sql           # Trims and title-cases name fields
│   └── generate_surrogate_key.sql # MD5 hash of composite key fields
├── snapshots/
│   └── customers_snapshot.sql     # SCD Type 2 via dbt snapshot strategy
├── seeds/
│   ├── raw_customers.csv
│   └── raw_orders.csv
└── dbt_project.yml
```

---

## Data Model

```
raw_customers (seed)     raw_orders (seed)
       │                        │
  stg_customers            stg_orders
       │                        │
       ├──────────────────► fct_orders
       │
  dim_customers  ◄──── fct_orders (aggregated)
       │
  customers_snapshot (SCD Type 2 — dbt snapshot)
```

---

## Custom Macros

### `cents_to_dollars(column_name, scale=2)`
Converts integer cent values to decimal USD. Used in `stg_orders` to standardize order amounts.

```sql
{{ cents_to_dollars('amount_cents') }}
-- Returns: (amount_cents / 100.0)::numeric(18, 2)
-- Example: 9900 → 99.00
```

### `clean_string(column_name)`
Trims whitespace and applies title case. Used in `stg_customers` for name fields.

```sql
{{ clean_string('first_name') }}
-- Returns: initcap(trim(first_name))
-- Example: '  aria  ' → 'Aria'
```

### `generate_surrogate_key(field_list)`
Generates an MD5 surrogate key from a list of fields. Used in `dim_customers_scd2` for row identity.

```sql
{{ generate_surrogate_key(['customer_id', 'updated_at']) }}
-- Returns: md5(coalesce(cast(customer_id as varchar), '') || '|' || ...)
```

---

## Schema Tests

All models include column-level tests defined in `schema.yml`:

| Test | Applied to |
|------|-----------|
| `not_null` | All primary and foreign key columns, required fields |
| `unique` | Primary keys (customer_id, order_id, email) |
| `accepted_values` | plan_type, customer_status, order_status, payment_method, value_segment |
| `relationships` | stg_orders.customer_id → stg_customers.customer_id |
| | fct_orders.customer_id → dim_customers.customer_id |

Run all tests:
```bash
dbt test
```

Run tests for a specific model:
```bash
dbt test --select stg_customers
```

---

## SCD Type 2 Implementation

Two approaches are demonstrated:

### 1. dbt Snapshot (recommended for most cases)

`snapshots/customers_snapshot.sql` uses dbt's built-in `timestamp` strategy:

```sql
{% snapshot customers_snapshot %}
{{
    config(
        strategy='timestamp',
        unique_key='customer_id',
        updated_at='updated_at'
    )
}}
select * from {{ ref('stg_customers') }}
{% endsnapshot %}
```

dbt automatically adds `dbt_valid_from`, `dbt_valid_to`, and `dbt_scd_id` columns.
A row with `dbt_valid_to = null` is the current version.

Run snapshot:
```bash
dbt snapshot
```

### 2. Snowflake MERGE (custom incremental pattern)

`models/marts/dim_customers_scd2.sql` shows the explicit MERGE approach for cases
where custom SCD logic is needed beyond dbt's snapshot capabilities.

The MERGE pattern to close previous rows in Snowflake:

```sql
MERGE INTO dim_customers_scd2 AS target
USING (
    SELECT
        customer_id,
        valid_from AS new_valid_from
    FROM dim_customers_scd2
    WHERE is_current = true
      AND customer_id IN (SELECT customer_id FROM changed_records)
) AS source
ON target.customer_id = source.customer_id
   AND target.is_current = true
WHEN MATCHED THEN UPDATE SET
    target.is_current = false,
    target.valid_to   = source.new_valid_from;
```

---

## Setup

### Prerequisites
- dbt-snowflake (`pip install dbt-snowflake`)
- A Snowflake account with a database and warehouse

### Environment variables
```bash
export SNOWFLAKE_ACCOUNT="your-account"
export SNOWFLAKE_USER="your-user"
export SNOWFLAKE_PASSWORD="your-password"
export SNOWFLAKE_DATABASE="your-database"
export SNOWFLAKE_WAREHOUSE="COMPUTE_WH"
```

### Run the project
```bash
# Load seed data
dbt seed

# Run all models
dbt run

# Run tests
dbt test

# Run snapshots
dbt snapshot

# Full refresh (rebuilds all tables from scratch)
dbt build
```

---

## Why these patterns matter

**Staging layer:** Source systems change shape. By isolating all raw-to-clean transformation in staging models, mart logic stays stable even when source schemas change. One model per source table. No joins in staging.

**Macros:** `cents_to_dollars` is used in 3+ models. Centralizing the conversion means a single change propagates everywhere — no risk of models using different divisors silently.

**Schema tests:** Data quality issues found in development cost nothing. The same issues found in production cost trust. `not_null`, `unique`, `accepted_values`, and `relationships` tests catch the most common failure modes before they reach a dashboard.

**SCD Type 2:** Business questions like "what plan was this customer on when they churned?" require historical attribute tracking. A current snapshot alone cannot answer that. Both the dbt snapshot and MERGE approaches are shown because the right choice depends on whether you need dbt's automatic diff detection or custom change logic.

---

## Author
Sneha Venkatesh — [LinkedIn](https://www.linkedin.com/in/snehavenkatesh10/) | [Portfolio](https://snehavenkatesh19.github.io/portfolio/)
