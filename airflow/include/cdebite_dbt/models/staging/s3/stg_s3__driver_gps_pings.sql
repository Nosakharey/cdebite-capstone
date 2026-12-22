select
    * except (
        _airbyte_raw_id, _airbyte_meta, _airbyte_generation_id,
        year, month, day, _ab_source_file_url, _ab_source_file_last_modified
    )
from {{ source('s3', 'driver_gps_pings') }}
qualify row_number() over (
    partition by ping_id
    order by received_at asc, _airbyte_extracted_at desc
) = 1
