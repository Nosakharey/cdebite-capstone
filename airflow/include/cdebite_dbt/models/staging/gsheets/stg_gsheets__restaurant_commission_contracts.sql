select
    trim(contract_id)                                   as contract_id,
    trim(restaurant_id)                                 as restaurant_id,
    trim(restaurant_name)                               as restaurant_name,
    safe_cast(trim(commission_pct) as numeric)          as commission_pct,
    safe_cast(trim(onboarding_fee) as numeric)          as onboarding_fee,
    safe_cast(trim(effective_from) as date)             as effective_from,
    safe_cast(trim(effective_to) as date)               as effective_to,
    _airbyte_extracted_at
from {{ source('gsheets', 'restaurant_commission_contracts') }}