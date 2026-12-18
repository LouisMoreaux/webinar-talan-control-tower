-- Deterministic sample data: 12 sites, 32 shipments (docs/sample-data.md). No random data.
-- Re-runnable: merges on the natural keys (site name, shipment reference), so counts and ids are stable.
-- ETAs are relative to today (trunc(sysdate) + offset), so the data never goes stale.

merge into sites t
using (
  select * from (values
    ('Port of Rotterdam',                     'PORT',      'Netherlands',          51.9490,    4.1420),
    ('Port of Hamburg',                       'PORT',      'Germany',              53.5370,    9.9640),
    ('Port of Singapore',                     'PORT',      'Singapore',             1.2655,  103.8200),
    ('Port of Shanghai (Yangshan)',           'PORT',      'China',                30.6250,  122.0650),
    ('Port of Los Angeles',                   'PORT',      'United States',        33.7290, -118.2620),
    ('Port of New York and New Jersey',       'PORT',      'United States',        40.6840,  -74.1500),
    ('Jebel Ali Port, Dubai',                 'PORT',      'United Arab Emirates', 25.0100,   55.0600),
    ('Port of Santos',                        'PORT',      'Brazil',              -23.9650,  -46.3050),
    ('Nhava Sheva (JNPT), Mumbai',            'PORT',      'India',                18.9500,   72.9500),
    ('Venlo Distribution Hub',                'WAREHOUSE', 'Netherlands',          51.3704,    6.1724),
    ('Frankfurt Cargo Center',                'WAREHOUSE', 'Germany',              50.0379,    8.5622),
    ('Joliet Intermodal Warehouse (Chicago)', 'WAREHOUSE', 'United States',        41.5250,  -88.0817)
  ) v (name, site_type, country, latitude, longitude)
) s
on (t.name = s.name)
when matched then update set
  t.site_type = s.site_type, t.country = s.country,
  t.latitude = s.latitude, t.longitude = s.longitude
when not matched then insert (name, site_type, country, latitude, longitude)
  values (s.name, s.site_type, s.country, s.latitude, s.longitude);

merge into shipments t
using (
  select v.reference, o.site_id as origin_site_id, d.site_id as destination_site_id,
         v.status, trunc(sysdate) + v.eta_offset as eta, v.value_amount, v.carrier
    from (values
      ('SHP-1001', 'Port of Shanghai (Yangshan)',     'Port of Rotterdam',                     'ON_TIME',   21, 184500, 'Northwind Ocean Lines'),
      ('SHP-1002', 'Port of Singapore',               'Port of Hamburg',                       'DELAYED',    6,  62400, 'Atlas Container Line'),
      ('SHP-1003', 'Port of Rotterdam',               'Venlo Distribution Hub',                'DELIVERED', -4,  18700, 'Meridian Freight'),
      ('SHP-1004', 'Port of Santos',                  'Port of Rotterdam',                     'CRITICAL',   1, 312600, 'Orion Maritime'),
      ('SHP-1005', 'Port of Los Angeles',             'Joliet Intermodal Warehouse (Chicago)', 'ON_TIME',    9,  45800, 'Halcyon Road and Rail'),
      ('SHP-1006', 'Port of Shanghai (Yangshan)',     'Port of Los Angeles',                   'ON_TIME',   16,  96300, 'Pacific Crest Shipping'),
      ('SHP-1007', 'Jebel Ali Port, Dubai',           'Port of Rotterdam',                     'DELAYED',    8,  71200, 'Atlas Container Line'),
      ('SHP-1008', 'Port of Hamburg',                 'Port of New York and New Jersey',       'ON_TIME',   19, 128900, 'Northwind Ocean Lines'),
      ('SHP-1009', 'Nhava Sheva (JNPT), Mumbai',      'Jebel Ali Port, Dubai',                 'ON_TIME',    5,  22400, 'Orion Maritime'),
      ('SHP-1010', 'Port of Shanghai (Yangshan)',     'Port of Rotterdam',                     'DELAYED',   12, 268000, 'Northwind Ocean Lines'),
      ('SHP-1011', 'Port of Singapore',               'Port of Rotterdam',                     'ON_TIME',   24, 154800, 'Atlas Container Line'),
      ('SHP-1012', 'Frankfurt Cargo Center',          'Port of Singapore',                     'ON_TIME',   14,  38600, 'Meridian Freight'),
      ('SHP-1013', 'Port of Santos',                  'Port of New York and New Jersey',       'DELAYED',   10,  83500, 'Pacific Crest Shipping'),
      ('SHP-1014', 'Port of Shanghai (Yangshan)',     'Port of Santos',                        'CRITICAL',  -1, 421700, 'Orion Maritime'),
      ('SHP-1015', 'Venlo Distribution Hub',          'Port of Hamburg',                       'ON_TIME',    3,  12900, 'Halcyon Road and Rail'),
      ('SHP-1016', 'Port of Singapore',               'Port of Hamburg',                       'ON_TIME',   27,  59800, 'Northwind Ocean Lines'),
      ('SHP-1017', 'Port of Shanghai (Yangshan)',     'Port of Los Angeles',                   'DELAYED',    4, 117600, 'Pacific Crest Shipping'),
      ('SHP-1018', 'Port of Hamburg',                 'Frankfurt Cargo Center',                'DELIVERED', -7,   9400, 'Meridian Freight'),
      ('SHP-1019', 'Port of Rotterdam',               'Frankfurt Cargo Center',                'ON_TIME',    2,  15700, 'Halcyon Road and Rail'),
      ('SHP-1020', 'Port of Singapore',               'Port of Rotterdam',                     'DELAYED',    3,  49300, 'Atlas Container Line'),
      ('SHP-1021', 'Port of Shanghai (Yangshan)',     'Port of Rotterdam',                     'ON_TIME',   28, 236400, 'Northwind Ocean Lines'),
      ('SHP-1022', 'Port of New York and New Jersey', 'Joliet Intermodal Warehouse (Chicago)', 'ON_TIME',    7,  33100, 'Halcyon Road and Rail'),
      ('SHP-1023', 'Port of Santos',                  'Port of Rotterdam',                     'ON_TIME',   18,  64900, 'Orion Maritime'),
      ('SHP-1024', 'Port of Hamburg',                 'Port of New York and New Jersey',       'DELAYED',   13, 346800, 'Atlas Container Line'),
      ('SHP-1025', 'Port of Shanghai (Yangshan)',     'Port of Rotterdam',                     'CRITICAL',  -2, 389200, 'Northwind Ocean Lines'),
      ('SHP-1026', 'Nhava Sheva (JNPT), Mumbai',      'Jebel Ali Port, Dubai',                 'ON_TIME',   11,  27800, 'Orion Maritime'),
      ('SHP-1027', 'Port of Santos',                  'Port of New York and New Jersey',       'ON_TIME',   22,  72500, 'Pacific Crest Shipping'),
      ('SHP-1028', 'Port of Los Angeles',             'Joliet Intermodal Warehouse (Chicago)', 'ON_TIME',   15,  54700, 'Halcyon Road and Rail'),
      ('SHP-1029', 'Port of Singapore',               'Port of Hamburg',                       'ON_TIME',   20,  87300, 'Atlas Container Line'),
      ('SHP-1030', 'Jebel Ali Port, Dubai',           'Port of Rotterdam',                     'ON_TIME',   13, 104400, 'Orion Maritime'),
      ('SHP-1031', 'Port of Rotterdam',               'Venlo Distribution Hub',                'ON_TIME',    6,   8000, 'Meridian Freight'),
      ('SHP-1032', 'Port of Shanghai (Yangshan)',     'Port of Los Angeles',                   'DELAYED',    2, 142300, 'Pacific Crest Shipping')
    ) v (reference, origin_name, destination_name, status, eta_offset, value_amount, carrier)
    join sites o on o.name = v.origin_name
    join sites d on d.name = v.destination_name
) s
on (t.reference = s.reference)
when matched then update set
  t.origin_site_id = s.origin_site_id, t.destination_site_id = s.destination_site_id,
  t.status = s.status, t.eta = s.eta, t.value_amount = s.value_amount, t.carrier = s.carrier
when not matched then insert
  (reference, origin_site_id, destination_site_id, status, eta, value_amount, carrier, created_by, created_on)
  values (s.reference, s.origin_site_id, s.destination_site_id, s.status, s.eta, s.value_amount, s.carrier,
          'DEMO_USER', sysdate);

commit;
