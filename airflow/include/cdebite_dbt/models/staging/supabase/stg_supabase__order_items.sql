select * except (_airbyte_raw_id, _airbyte_meta, _airbyte_generation_id)
from {{ source('supabase', 'order_items') }}
qualify row_number() over (
    partition by order_item_id
    order by created_at desc, _airbyte_extracted_at desc
) = 1
