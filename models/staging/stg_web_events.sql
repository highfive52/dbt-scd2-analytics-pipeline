{{ config(materialized='table', full_refresh=true) }}

with cleaned as (

    select
        event_id,
        customer_id,
        event_type,
        page_url,
        event_timestamp,
        current_timestamp as _loaded_at,
        row_number() over (
            partition by event_id
            order by event_timestamp desc
        ) as rn
    from {{ source('raw', 'web_events') }}

)

select
    event_id,
    customer_id,
    event_type,
    page_url,
    event_timestamp,
    _loaded_at
from cleaned
where rn = 1