-- Fails when more than one current row exists for a customer in dim_customer.
-- dbt singular tests pass only when this query returns zero rows.

with ranked_current_rows as (
    select
        customer_id,
        valid_from,
        valid_to,
        row_number() over (
            partition by customer_id
            order by valid_from desc
        ) as row_rank
    from {{ ref('dim_customer') }}
    where is_current = true
)

select
    customer_id,
    valid_from,
    valid_to,
    row_rank
from ranked_current_rows
where row_rank > 1
