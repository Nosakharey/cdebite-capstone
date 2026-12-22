select
    user_id,
    _airbyte_raw_id as airbyte_raw_id,
    _airbyte_extracted_at as airbyte_extracted_at,
    phone_number,
    signup_at,
    updated_at,
    account_status,
    trim(city) as city,
    lower(trim(email)) as email,
    trim(full_name) as full_name
from {{ source('supabase', 'users') }}
qualify row_number() over (
    partition by user_id
    order by updated_at desc, _airbyte_extracted_at desc
) = 1
