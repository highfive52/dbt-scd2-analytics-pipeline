{{ 
  config(
    materialized='incremental',
    unique_key='customer_version_sk',
    incremental_strategy='merge'
  ) 
}}

with snapshot_source as (
    select * from {{ ref('customer_scd2_snapshot') }}
),

versioned as (
    select
        {{ dbt_utils.generate_surrogate_key([
            'customer_id',
            'first_name',
            'last_name',
            'email',
            'dbt_valid_from'
        ]) }} as customer_version_sk,
        customer_id,
        first_name,
        last_name,
        email,
        signup_date,
        dbt_valid_from as valid_from,
        coalesce(dbt_valid_to::timestamp, '9999-12-31'::timestamp) as valid_to,
        dbt_valid_to is null as is_current,
        dbt_updated_at, -- Keep this for incremental filtering
        dbt_load_time
    from snapshot_source
)

select * from versioned

{% if is_incremental() %}
  -- Look for any snapshot records updated since the last run.
  -- This includes NEW records AND records that were recently "closed out" (expired).
  where valid_to is null
     or valid_to >= (select min(valid_from) from {{ this }})
  -- where dbt_updated_at >= (select max(dbt_updated_at) from {{ this }})
{% endif %}