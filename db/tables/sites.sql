-- SITES: ports and warehouses. Re-runnable: skipped when the table exists.
create table if not exists sites (
  site_id    number generated always as identity primary key,
  name       varchar2(100) not null,
  site_type  varchar2(20)  not null,
  country    varchar2(60)  not null,
  latitude   number(9,6)   not null,
  longitude  number(9,6)   not null,
  constraint sites_name_uk  unique (name),
  constraint sites_type_ck  check (site_type in ('PORT', 'WAREHOUSE')),
  constraint sites_lat_ck   check (latitude  between -90  and 90),
  constraint sites_lon_ck   check (longitude between -180 and 180)
);
