select
    trim(shift_id)                                      as shift_id,
    trim(courier_id)                                    as courier_id,
    trim(city)                                          as city,
    lower(trim(vehicle_type))                           as vehicle_type,
    safe_cast(trim(shift_start_ts) as timestamp)        as shift_start_ts,
    safe_cast(trim(shift_end_ts) as timestamp)          as shift_end_ts,
    safe_cast(trim(base_hourly_rate) as numeric)        as base_hourly_rate,
    safe_cast(trim(peak_bonus_per_order) as numeric)    as peak_bonus_per_order,
    _airbyte_extracted_at
from {{ source('gsheets', 'courier_shifts_incentives') }}