-- Site status is derived, never stored: the worst status among the shipments where the site is
-- origin or destination (CRITICAL > DELAYED > ON_TIME > DELIVERED). Null status = no shipments.
create or replace view ct_site_status_v as
select s.site_id,
       s.name,
       s.site_type,
       s.country,
       s.latitude,
       s.longitude,
       count(sh.shipment_id) as shipment_count,
       case max(case sh.status
                  when 'CRITICAL'  then 4
                  when 'DELAYED'   then 3
                  when 'ON_TIME'   then 2
                  when 'DELIVERED' then 1
                end)
         when 4 then 'CRITICAL'
         when 3 then 'DELAYED'
         when 2 then 'ON_TIME'
         when 1 then 'DELIVERED'
       end as status
  from sites s
  left join shipments sh
    on s.site_id in (sh.origin_site_id, sh.destination_site_id)
 group by s.site_id, s.name, s.site_type, s.country, s.latitude, s.longitude;
