-- Shipment routes, derived and never stored: one row per shipment with a curved GeoJSON LineString
-- from origin to destination. The curve is a quadratic Bezier in lon/lat sampled at 21 points (t = 0 to 1
-- in steps of 0.05). Its control point is the midpoint of the straight line pushed out perpendicular to it
-- by 12% to 32% of the line length. The factor steps with the shipment's rank within its lane (both directions
-- count as one lane), so up to 5 shipments sharing a lane get different curves. LABEL_LON/LABEL_LAT are the
-- curve's middle point (t = 0.5), where the map draws the shipment reference. A route crossing the antimeridian is not split here.
create or replace view ct_shipment_routes_v as
with base as (
  select sh.shipment_id,
         sh.reference,
         sh.status,
         sh.eta,
         sh.carrier,
         sh.value_amount,
         o.site_id    as origin_site_id,
         o.name       as origin_name,
         d.site_id    as destination_site_id,
         d.name       as destination_name,
         o.longitude  as x0,
         o.latitude   as y0,
         d.longitude  as x1,
         d.latitude   as y1,
         0.12 + 0.05 * mod(row_number() over (
                             partition by least(sh.origin_site_id, sh.destination_site_id),
                                          greatest(sh.origin_site_id, sh.destination_site_id)
                             order by sh.shipment_id) - 1, 5) as bend
    from shipments sh
    join sites o on o.site_id = sh.origin_site_id
    join sites d on d.site_id = sh.destination_site_id
),
ctrl as (
  select b.*,
         (x0 + x1) / 2 - bend * (y1 - y0) as cx,
         (y0 + y1) / 2 + bend * (x1 - x0) as cy
    from base b
)
select c.shipment_id,
       c.reference,
       c.origin_site_id,
       c.origin_name,
       c.destination_site_id,
       c.destination_name,
       c.status,
       c.eta,
       c.carrier,
       c.value_amount,
       (select json_object(
                 'type' value 'LineString',
                 'coordinates' value json_arrayagg(
                   json_array(
                     round(power(1 - t.n / 20, 2) * c.x0 + 2 * (1 - t.n / 20) * (t.n / 20) * c.cx + power(t.n / 20, 2) * c.x1, 6),
                     round(power(1 - t.n / 20, 2) * c.y0 + 2 * (1 - t.n / 20) * (t.n / 20) * c.cy + power(t.n / 20, 2) * c.y1, 6)
                   ) order by t.n
                 ) returning clob
               )
          from (select level - 1 as n from dual connect by level <= 21) t
       ) as route_geojson,
       round(0.25 * c.x0 + 0.5 * c.cx + 0.25 * c.x1, 6) as label_lon,
       round(0.25 * c.y0 + 0.5 * c.cy + 0.25 * c.y1, 6) as label_lat
  from ctrl c;
