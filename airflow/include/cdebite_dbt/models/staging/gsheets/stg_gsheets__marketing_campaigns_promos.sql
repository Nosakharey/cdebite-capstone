select
    trim(campaign_promo_id)                             as campaign_promo_id,
    trim(campaign_name)                                 as campaign_name,
    lower(trim(promo_code))                             as promo_code,
    lower(trim(discount_type))                          as discount_type,
    safe_cast(trim(discount_value) as numeric)          as discount_value,
    safe_cast(trim(min_order_subtotal) as numeric)      as min_order_subtotal,
    trim(target_city)                                   as target_city,
    safe_cast(trim(start_date) as date)                 as start_date,
    safe_cast(trim(end_date) as date)                   as end_date,
    _airbyte_extracted_at
from {{ source('gsheets', 'marketing_campaigns_promos') }}