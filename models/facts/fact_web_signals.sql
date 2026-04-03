{{ config(
    materialized='incremental',
    unique_key='transaction_id',
    on_schema_change='sync_all_columns',
    full_refresh=true
) }}

with 
{% if is_incremental() %}
latest_threshold as (
    -- dbt looks at the table it already built ({{ this }})
    select coalesce(max(transaction_date), '1900-01-01'::timestamp) as max_date 
    from {{ this }}
),
{% endif %}

base_transactions as (
    select 
        f.transaction_id,
        f.customer_version_sk,
        c.customer_id,
        f.transaction_date
    from {{ ref('fact_sales') }} f
    inner join {{ ref('dim_customer') }} c
        on f.customer_version_sk = c.customer_version_sk
    {% if is_incremental() %}
    cross join latest_threshold
    where f.transaction_date >= latest_threshold.max_date
    {% endif %}
),

sales_events as (
    select
        b.transaction_id,
        b.customer_version_sk,
        b.transaction_date, -- Carry this through
        e.event_type
    from base_transactions b
    left join {{ ref('dim_web_events') }} e
        on b.customer_id = e.customer_id 
       and e.event_timestamp >= b.transaction_date - interval '7 days'
       and e.event_timestamp <= b.transaction_date
)

select
    customer_version_sk,
    transaction_id,
    transaction_date, -- MUST be here so {{ this }} has it for next time!
    count(*) filter (where event_type = 'product_view') as view_count_last_7d,
    count(*) filter (where event_type = 'add_to_cart') as add_to_cart_count_last_7d,
    current_timestamp as dbt_updated_at
from sales_events
group by 1, 2, 3 -- Updated group by