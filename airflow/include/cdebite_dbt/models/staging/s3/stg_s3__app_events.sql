select
    * except (
        _airbyte_raw_id, _airbyte_meta, _airbyte_generation_id,
        year, month, day, _ab_source_file_url, _ab_source_file_last_modified,
        promo_code
    ),
    lower(trim(promo_code)) as promo_code
from {{ source('s3', 'app_events') }}
qualify row_number() over (
    partition by event_id
    order by _airbyte_extracted_at desc
) = 1
