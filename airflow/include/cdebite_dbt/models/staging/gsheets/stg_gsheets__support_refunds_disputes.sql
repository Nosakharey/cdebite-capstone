select
    trim(ticket_id)                                     as ticket_id,
    trim(order_id)                                      as order_id,
    lower(trim(status))                                 as status,
    trim(reason)                                        as reason,
    safe_cast(trim(refund_amount) as numeric)           as refund_amount,
    coalesce(
    safe_cast(trim(created_at) as timestamp),
    safe.parse_timestamp('%Y-%m-%d %H:%M', trim(created_at))
) as created_at,
    _airbyte_extracted_at
from {{ source('gsheets', 'support_refunds_disputes') }}