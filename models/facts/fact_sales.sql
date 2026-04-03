{{ config(
    materialized='incremental',
    unique_key='transaction_id',
    on_schema_change='sync_all_columns'
) }}

with new_sales as (
    select 
        transaction_id,
        customer_id,
        product_name,
        amount,
        transaction_date
    from {{ ref('stg_sales_transactions') }}
    {% if is_incremental() %}
    -- Capture everything from the last max date onwards
    where transaction_date::timestamp >= (select coalesce(max(transaction_date)::timestamp, '1900-01-01'::timestamp) from {{ this }})
    {% endif %}
),

sales_with_customer_sk as (
    select
        s.transaction_id,
        -- Linking the specific version of the customer at time of sale
        c.customer_version_sk, 
        s.product_name,
        s.amount,
        s.transaction_date,
        current_timestamp as dbt_updated_at
    from new_sales s
    left join {{ ref('dim_customer') }} c
        on s.customer_id = c.customer_id
       and s.transaction_date::timestamp >= c.valid_from::timestamp 
       -- Handles both NULL or '9999' high-date patterns
       and s.transaction_date::timestamp < coalesce(c.valid_to::timestamp, '9999-12-31'::timestamp)
)

select *
from sales_with_customer_sk