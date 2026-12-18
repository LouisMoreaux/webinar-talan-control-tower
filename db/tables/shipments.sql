-- SHIPMENTS: one origin and one destination site each. Re-runnable: skipped when the table or index exists.
create table if not exists shipments (
  shipment_id         number generated always as identity primary key,
  reference           varchar2(20)  not null,
  origin_site_id      number        not null,
  destination_site_id number        not null,
  status              varchar2(20)  default on null 'ON_TIME' not null,
  eta                 date          not null,
  value_amount        number(12,2)  not null,
  carrier             varchar2(60),
  created_by          varchar2(255) default on null
                        coalesce(sys_context('APEX$SESSION', 'APP_USER'), user) not null,
  created_on          date          default on null sysdate not null,
  constraint shipments_ref_uk    unique (reference),
  constraint shipments_orig_fk   foreign key (origin_site_id)      references sites (site_id),
  constraint shipments_dest_fk   foreign key (destination_site_id) references sites (site_id),
  constraint shipments_status_ck check (status in ('ON_TIME', 'DELAYED', 'CRITICAL', 'DELIVERED')),
  constraint shipments_value_ck  check (value_amount > 0),
  constraint shipments_sites_ck  check (origin_site_id <> destination_site_id)
);

create index if not exists shipments_orig_ix   on shipments (origin_site_id);
create index if not exists shipments_dest_ix   on shipments (destination_site_id);
create index if not exists shipments_status_ix on shipments (status);
