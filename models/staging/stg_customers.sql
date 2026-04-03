{{ config(materialized='table', full_refresh=true) }}

select
    customer_id,
    first_name,
    last_name,
    email,
    signup_date,
    updated_at,
    current_timestamp as _loaded_at
from {{ source('raw', 'customers') }}