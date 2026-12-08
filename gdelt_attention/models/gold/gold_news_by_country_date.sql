{{ config(materialized='table') }}

-- Wide rather than tidy (exception to the usual gold convention): every measure below is
-- additive and shares the same country × date grain, so one row per country-day stays simple
-- for the dashboard. Derive ratios downstream as sum(component) / sum(events)
-- (use goldstein_events as the denominator for Goldstein).

SELECT
    d.country,
    e.event_date,
    COUNT(*) AS events,

    SUM(e.avg_tone) AS tone_sum,
    SUM(e.goldstein_scale) AS goldstein_sum,
    -- goldstein_scale is NULL for a few events, so its average needs its own denominator
    COUNT(e.goldstein_scale) AS goldstein_events,
    COUNTIF(e.quad_class = 1) AS verbal_cooperation_events,
    COUNTIF(e.quad_class = 2) AS material_cooperation_events,
    COUNTIF(e.quad_class = 3) AS verbal_conflict_events,
    COUNTIF(e.quad_class = 4) AS material_conflict_events

FROM {{ ref('bronze_events') }} e
INNER JOIN {{ ref('silver_event_domains') }} d
ON e.event_id = d.event_id
-- exclude the latest event_date in bronze: it's the load day (weekly CI runs Mon 06:00 UTC),
-- so only a partial day of events exists for it. Derived from the data, not CURRENT_DATE(),
-- so it stays correct when gold is rebuilt on a later day than bronze.
WHERE e.event_date < (SELECT MAX(event_date) FROM {{ ref('bronze_events') }})
GROUP BY d.country, e.event_date
ORDER BY d.country, e.event_date
