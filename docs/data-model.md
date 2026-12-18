# Data model

Minimal Oracle model for the Control Tower MVP. It matches section 3 of `docs/control-tower-mvp.md`: two required tables (`SITES`, `SHIPMENTS`) and one optional table (`SHIPMENT_EVENTS`). Target: Oracle Database 23.26 and APEX 26.2.

## ER summary

```
SITES 1 ---< SHIPMENTS             (origin_site_id)
SITES 1 ---< SHIPMENTS             (destination_site_id)
SHIPMENTS 1 ---< SHIPMENT_EVENTS   (optional)
```

- A site is a port or warehouse. It can be the origin or destination of many shipments.
- A shipment has exactly one origin and one destination site, which must differ.
- A site's status badge (map, cards) is not stored. It is derived from the worst status among its shipments (`CRITICAL` > `DELAYED` > `ON_TIME` > `DELIVERED`).
- A shipment route on the Live Shipments map is not stored. A view (`CT_SHIPMENT_ROUTES_V`) joins each shipment to its origin and destination coordinates and returns a curved GeoJSON line (computed arc between the two points) with the status and the tooltip fields. A route that crosses the antimeridian is a MultiLineString, which the APEX map region does not draw, so the map reads `CT_SHIPMENT_ROUTE_PARTS_V`: the same routes, one LineString per row. Sites are editable in the UI (name, type, country, coordinates) but never created or deleted there.
- `SHIPMENT_EVENTS` is an optional status history log. The app was built without it.
- The scripts in `db/` are what gets installed. They also add `CT_API_LOG`, which records calls to the write procedures.

## Tables

### SITES

| Column | Type | Constraints |
|---|---|---|
| `site_id` | number, identity | PK |
| `name` | varchar2(100) | not null, unique |
| `site_type` | varchar2(20) | not null, in (`PORT`, `WAREHOUSE`) |
| `country` | varchar2(60) | not null |
| `latitude` | number(9,6) | not null, between -90 and 90 |
| `longitude` | number(9,6) | not null, between -180 and 180 |

### SHIPMENTS

| Column | Type | Constraints |
|---|---|---|
| `shipment_id` | number, identity | PK |
| `reference` | varchar2(20) | not null, unique (e.g. `SHP-1042`) |
| `origin_site_id` | number | not null, FK to `SITES` |
| `destination_site_id` | number | not null, FK to `SITES`, must differ from origin |
| `status` | varchar2(20) | not null, default `ON_TIME` |
| `eta` | date | not null |
| `value_amount` | number(12,2) | not null, greater than 0 |
| `carrier` | varchar2(60) | |
| `created_by` | varchar2(255) | not null, default APEX user or DB user |
| `created_on` | date | not null, default `sysdate` |

Status values: `ON_TIME`, `DELAYED`, `CRITICAL`, `DELIVERED`. New shipments start as `ON_TIME`.

The "ETA must be in the future" rule is not a check constraint (it would break sample data and later updates). It is enforced in the form validation and in the `create_shipment` tool of the PL/SQL package.

### SHIPMENT_EVENTS (optional)

| Column | Type | Constraints |
|---|---|---|
| `event_id` | number, identity | PK |
| `shipment_id` | number | not null, FK to `SHIPMENTS`, on delete cascade |
| `event_type` | varchar2(20) | not null, in (`CREATED`, `STATUS_CHANGE`, `NOTE`) |
| `old_status` | varchar2(20) | nullable, same values as shipment status |
| `new_status` | varchar2(20) | nullable, same values as shipment status |
| `note` | varchar2(400) | |
| `created_by` | varchar2(255) | not null |
| `created_on` | date | not null, default `sysdate` |

### CT_API_LOG

Calls to `CT_SHIPMENT_API.create_shipment` and `update_site` with their outcomes, for review. It is not part of the business model and has no foreign keys. The DDL is in `db/tables/ct_api_log.sql`.

| Column | Type | Constraints |
|---|---|---|
| `log_id` | number, identity | PK |
| `action` | varchar2(30) | not null (`CREATE_SHIPMENT`, `UPDATE_SITE`) |
| `arguments` | varchar2(4000) | the values passed to the call |
| `outcome` | varchar2(20) | not null, in (`SUCCESS`, `BUSINESS_ERROR`, `TECHNICAL_ERROR`) |
| `message` | varchar2(4000) | new reference, or the error |
| `created_by` | varchar2(255) | not null, APEX user or DB user |
| `created_on` | timestamp | not null, default `systimestamp` |

Rows are written in an autonomous transaction, so a rejected call stays logged after the caller rolls back. For the same reason `SUCCESS` means the call was accepted, not that the caller committed it.

## DDL

```sql
create table sites (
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

create table shipments (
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

create index shipments_orig_ix   on shipments (origin_site_id);
create index shipments_dest_ix   on shipments (destination_site_id);
create index shipments_status_ix on shipments (status);

-- Optional
create table shipment_events (
  event_id    number generated always as identity primary key,
  shipment_id number        not null,
  event_type  varchar2(20)  not null,
  old_status  varchar2(20),
  new_status  varchar2(20),
  note        varchar2(400),
  created_by  varchar2(255) not null,
  created_on  date          default on null sysdate not null,
  constraint events_shipment_fk foreign key (shipment_id)
    references shipments (shipment_id) on delete cascade,
  constraint events_type_ck check (event_type in ('CREATED', 'STATUS_CHANGE', 'NOTE')),
  constraint events_old_ck  check (old_status in ('ON_TIME', 'DELAYED', 'CRITICAL', 'DELIVERED')),
  constraint events_new_ck  check (new_status in ('ON_TIME', 'DELAYED', 'CRITICAL', 'DELIVERED'))
);

create index events_shipment_ix on shipment_events (shipment_id);
```

## Notes

- Names are unquoted, so they are uppercase in the dictionary, which is what APEX expects.
- All KPIs, charts and card counts come from `SHIPMENTS` joined to `SITES`. No extra tables are needed.
- Sample data (10 to 12 sites, 25 to 40 shipments) is a separate task.
