{{ config(materialized='table', full_refresh=true) }}

with deduped as (

    select
        transaction_id,
        customer_id,
        product_name,
        amount,
        transaction_date,
        updated_at,
        current_timestamp as _loaded_at,
        row_number() over (
            partition by transaction_id
            order by updated_at desc
        ) as rn
    from {{ source('raw', 'sales_transactions') }}

)

select
    transaction_id,
    customer_id,
    product_name,
    amount,
    transaction_date,
    updated_at,
    _loaded_at
from deduped
where rn = 1