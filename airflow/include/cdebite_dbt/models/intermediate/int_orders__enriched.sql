with orders as (
    select * from {{ ref('stg_supabase__orders') }}
),
payments as (
    select * from {{ ref('int_payments__per_order') }}
),
items as (
    select * from {{ ref('int_order_items__per_order') }}
),
refunds as (
    select * from {{ ref('int_refunds__per_order') }}
),
restaurants as (
    select restaurant_id, city as restaurant_city      -- ⚠ CHECK column name 'city'
    from {{ ref('stg_supabase__restaurants') }}
),
promos as (
    select * from {{ ref('stg_gsheets__marketing_campaigns_promos') }}
),
contracts as (
    select * from {{ ref('stg_gsheets__restaurant_commission_contracts') }}
)

select
    -- who / where / when
    o.order_id,
    o.user_id,
    o.restaurant_id,
    o.courier_id,
    rs.restaurant_city,
    o.order_status,
    o.placed_at,
    datetime(o.placed_at, 'Europe/Lisbon')                         as placed_at_lisbon,

    -- money on the order (P1)
    o.subtotal_amount,
    o.delivery_fee,
    o.discount_amount,
    o.total_amount,

    -- payments (P1, P4)
    coalesce(p.payment_attempts, 0)                                as payment_attempts,
    coalesce(p.failed_attempts, 0)                                 as failed_attempts,
    coalesce(p.successful_payments, 0)                             as successful_payments,
    coalesce(p.paid_amount, 0)                                     as paid_amount,
    coalesce(p.has_successful_payment, false)                      as has_successful_payment,

    -- items reconciliation (P4)
    i.item_lines,
    i.items_total,
    i.bad_line_totals,
    i.items_total = o.subtotal_amount                              as items_match_subtotal,

    -- refunds (P1)
    coalesce(r.refund_tickets, 0)                       as refund_tickets,
    coalesce(r.refund_amount, 0)                        as refund_amount,
    coalesce(r.refund_amount, 0) > coalesce(p.paid_amount, 0)                as refund_exceeds_paid,
    coalesce(r.refund_amount, 0) > 0 and coalesce(p.paid_amount, 0) = 0      as refund_on_unpaid_order,
    -- commission valid on the order date (P1, P4 changing contracts)
    c.contract_id,
    if(c.commission_pct > 1, c.commission_pct / 100, c.commission_pct) as commission_rate,

    -- stage durations in minutes (P2)
    timestamp_diff(o.preparing_at, o.placed_at, minute)            as minutes_to_accept,
    timestamp_diff(o.picked_up_at, o.preparing_at, minute)         as minutes_to_prepare,
    timestamp_diff(o.delivered_at, o.picked_up_at, minute)         as minutes_to_deliver,
    timestamp_diff(o.delivered_at, o.placed_at, minute)            as minutes_total,

    -- promo checks (P3)
    o.promo_code,
    o.promo_code is not null                                       as has_promo,
    pr.promo_code is not null                                      as promo_found_in_sheet,
    date(o.placed_at) between pr.start_date and pr.end_date        as promo_in_window,
    lower(pr.target_city) = 'all'
        or lower(pr.target_city) = lower(rs.restaurant_city)       as promo_city_ok,
    o.subtotal_amount >= pr.min_order_subtotal                     as promo_min_ok,
    case pr.discount_type
        when 'percentage'   then round(o.subtotal_amount
                                 * if(pr.discount_value > 1, pr.discount_value / 100, pr.discount_value), 2)
        when 'fixed_amount' then pr.discount_value
    end                                                            as expected_discount

from orders o
left join payments    p  on o.order_id = p.order_id
left join items       i  on o.order_id = i.order_id
left join refunds     r  on o.order_id = r.order_id
left join restaurants rs on o.restaurant_id = rs.restaurant_id
left join promos      pr on o.promo_code = pr.promo_code
left join contracts   c  on  o.restaurant_id = c.restaurant_id
                         and date(o.placed_at) >= c.effective_from
                         and (c.effective_to is null or date(o.placed_at) <= c.effective_to)