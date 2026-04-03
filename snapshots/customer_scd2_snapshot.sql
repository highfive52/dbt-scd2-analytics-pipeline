{% snapshot customer_scd2_snapshot %}

{{
config(
    target_schema='snapshots',
    unique_key='customer_id',
    strategy='timestamp',
    updated_at='updated_at'
)
}}

select
    customer_id,
    first_name,
    last_name,
    email,
    signup_date,
    updated_at,
    _loaded_at as dbt_load_time
from {{ ref('stg_customers') }}

{% endsnapshot %}