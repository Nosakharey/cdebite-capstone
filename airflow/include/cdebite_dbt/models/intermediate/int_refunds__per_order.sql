select
    order_id,
    count(*)                                                   as refund_tickets,
    sum(refund_amount)                                         as refund_requested_amount,
    sum(if(status = 'approved', refund_amount, 0))             as refund_amount
from {{ ref('stg_gsheets__support_refunds_disputes') }}
group by order_id