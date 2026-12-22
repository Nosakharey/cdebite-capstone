select * except (_airbyte_raw_id, _airbyte_meta, _airbyte_generation_id)
from {{ source('supabase', 'couriers') }}
