{{ 
  config(
    materialized='incremental',
    unique_key='event_id'
  ) 
}}

with source_data as (

    -- Pull all staging rows
    select
        event_id,
        customer_id,
        event_type,
        page_url,
        event_timestamp
    from {{ ref('stg_web_events') }}

    {% if is_incremental() %}
    -- Only load new/updated events since the last event_timestamp in dim
    where event_timestamp > (
        select coalesce(max(event_timestamp), '1900-01-01'::timestamp)
        from {{ this }}
    )
    {% endif %}

)

select *
from source_data