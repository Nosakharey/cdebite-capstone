select
    _airbyte_raw_id as airbyte_raw_id,
     _airbyte_extracted_at as airbyte_extracted_at,
    order_id,
    user_id,
    restaurant_id,
    delivery_latitude,
    delivery_longitude,
    courier_id,
    lower(trim(promo_code)) as promo_code,
    order_status,
    SAFE_CAST (subtotal_amount AS NUMERIC) as subtotal_amount,
    SAFE_CAST(delivery_fee AS NUMERIC) as delivery_fee,
    SAFE_CAST(discount_amount AS NUMERIC) as discount_amount,
    SAFE_CAST(total_amount AS NUMERIC) as total_amount,
    placed_at,
    preparing_at,
    picked_up_at,
    delivered_at,
    cancelled_at,
    updated_at

from {{ source('supabase', 'orders') }}
qualify row_number() over (
    partition by order_id
    order by updated_at desc,_airbyte_extracted_at desc
) = 1