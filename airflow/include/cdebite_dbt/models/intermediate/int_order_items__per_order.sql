select
    order_id,
    count(*)                                            as item_lines,
    sum(quantity)                                       as total_quantity,
        sum(cast(line_total as numeric))                    as items_total,
    countif(line_total != round(quantity * unit_price, 2)) as bad_line_totals
from {{ ref('stg_supabase__order_items') }}
group by order_id