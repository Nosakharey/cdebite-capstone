select
    order_id,
    count(*)                                 as payment_attempts,
    countif(payment_status = 'failed')       as failed_attempts,
    countif(payment_status = 'succeeded')    as successful_payments,
    sum(if(payment_status = 'succeeded', amount, 0)) as paid_amount,
    logical_or(payment_status = 'succeeded') as has_successful_payment
from {{ ref('stg_supabase__payments') }}
group by order_id