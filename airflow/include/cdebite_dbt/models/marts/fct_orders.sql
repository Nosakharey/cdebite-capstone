with enriched as (
    select * from {{ ref('int_orders__enriched') }}
),

final as (
    select
        -- everything already assembled in intermediate
        enriched.*,

        -- calendar columns for "when" questions (Lisbon local time)
        date(placed_at_lisbon)                                   as order_date,
        extract(hour from placed_at_lisbon)                      as order_hour,
        format_datetime('%A', placed_at_lisbon)                  as order_weekday,

        -- simple yes/no for filtering
        order_status = 'delivered'                               as is_delivered,

        -- P1: what CDEBite earns from the restaurant (delivered orders only)
        if(order_status = 'delivered',
           round(subtotal_amount * commission_rate, 2),
           null)                                                 as commission_amount,

        -- P1/P3: discount charged minus what the promo sheet says it should be
        if(has_promo,
           round(discount_amount - expected_discount, 2),
           null)                                                 as discount_gap,

        -- P3: promo broke at least one sheet rule
        has_promo and not (promo_in_window and promo_city_ok and promo_min_ok)
                                                                 as promo_rule_broken,

        -- P1: what CDEBite keeps from the order (delivered orders only)
        if(order_status = 'delivered',
           round(subtotal_amount * commission_rate
                 + delivery_fee
                 - discount_amount
                 - refund_amount, 2),
           null)                                                 as net_margin

    from enriched
)

select * from final