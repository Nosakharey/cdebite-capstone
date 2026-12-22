select
    _airbyte_raw_id as airbyte_raw_id,
    _airbyte_extracted_at as airbyte_extracted_at,
    order_id,
    user_id,
    restaurant_id,
    delivery_latitude,
    delivery_longitude,
    courier_id,
    order_status,
    placed_at,
    preparing_at,
    picked_up_at,
    delivered_at,
    cancelled_at,
    updated_at,
    lower(trim(promo_code)) as promo_code,
    safe_cast(subtotal_amount as NUMERIC) as subtotal_amount,
    safe_cast(delivery_fee as NUMERIC) as delivery_fee,
    safe_cast(discount_amount as NUMERIC) as discount_amount,
    safe_cast(total_amount as NUMERIC) as total_amount

from {{ source('supabase', 'orders') }}
qualify row_number() over (
    partition by order_id
    order by updated_at desc, _airbyte_extracted_at desc
) = 1
