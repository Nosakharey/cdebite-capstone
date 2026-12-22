select * except (_airbyte_raw_id, _airbyte_meta, _airbyte_generation_id)
from {{ source('supabase', 'restaurants') }}
qualify row_number() over (
    partition by restaurant_id
    order by updated_at desc, _airbyte_extracted_at desc
) = 1
