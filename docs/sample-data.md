# Sample Data Requirements

Defines the data loaded into the Control Tower demo so the map, charts, cards and AI agent look believable on stage. Entity names are generic (sites, shipments, events). Physical table and column names come from the data model in `docs/control-tower-mvp.md` and may change.

## 1. Volumes

| Entity | Rows | Notes |
|---|---|---|
| Sites | 12 | 9 ports and 3 warehouses, on 5 continents |
| Shipments | 32 | Within the MVP range of 25 to 40 |
| Events (optional) | 0 | Not required. Only add if the data model includes an events table, at most about 3 per shipment |

The set must load in one script run in a few seconds, and be re-runnable (delete then insert, or merge on a natural key) so it can be reset between demos.

## 2. Sites

Coordinates are decimal degrees (WGS84, south and west negative), given to 4 decimals. They point at the actual port or facility area, not the city centre, and are accurate to roughly 1 km. Verify each one on a map before the demo.

| # | Site name | Type | Country | Latitude | Longitude |
|---|---|---|---|---|---|
| 1 | Port of Rotterdam | PORT | Netherlands | 51.9490 | 4.1420 |
| 2 | Port of Hamburg | PORT | Germany | 53.5370 | 9.9640 |
| 3 | Port of Singapore | PORT | Singapore | 1.2655 | 103.8200 |
| 4 | Port of Shanghai (Yangshan) | PORT | China | 30.6250 | 122.0650 |
| 5 | Port of Los Angeles | PORT | United States | 33.7290 | -118.2620 |
| 6 | Port of New York and New Jersey | PORT | United States | 40.6840 | -74.1500 |
| 7 | Jebel Ali Port, Dubai | PORT | United Arab Emirates | 25.0100 | 55.0600 |
| 8 | Port of Santos | PORT | Brazil | -23.9650 | -46.3050 |
| 9 | Nhava Sheva (JNPT), Mumbai | PORT | India | 18.9500 | 72.9500 |
| 10 | Venlo Distribution Hub | WAREHOUSE | Netherlands | 51.3704 | 6.1724 |
| 11 | Frankfurt Cargo Center | WAREHOUSE | Germany | 50.0379 | 8.5622 |
| 12 | Joliet Intermodal Warehouse (Chicago) | WAREHOUSE | United States | 41.5250 | -88.0817 |

Rules:

- Each site has a unique name and a unique coordinate pair. No two markers overlap at world zoom.
- Rotterdam, Hamburg, Venlo and Frankfurt cluster at world zoom and separate when zoomed to Europe. This shows off map zoom and marker clustering.
- Countries are spelled the same way everywhere, because country is a facet. Use full names, not codes.
- No null latitude or longitude. Latitude is between -90 and 90 and longitude between -180 and 180.
- Include sites in both hemispheres (Santos is south, Los Angeles and New York are west) so sign errors show up immediately.

## 3. Shipments

### Status mix

| Status | Count | Share | Purpose |
|---|---|---|---|
| ON_TIME | 19 | 59% | Bulk of the data, green |
| DELAYED | 8 | 25% | Amber, the main story |
| CRITICAL | 3 | 9% | Red, few enough to stand out |
| DELIVERED | 2 | 6% | Grey, shows the lifecycle |

### Delays and ETAs

Use dates relative to the load date (for example `sysdate + n`) so the data never looks stale on demo day.

| Status | ETA relative to today |
|---|---|
| ON_TIME | +2 to +28 days |
| DELAYED | +1 to +14 days, delayed 1 to 6 days against the original plan |
| CRITICAL | -2 to +3 days (overdue or about to be), delayed 7 days or more |
| DELIVERED | -10 to -1 days |

- ETAs must spread over at least 4 different weeks, so a value-by-week chart has a visible shape.
- If the model stores a planned ETA and a current ETA, DELAYED and CRITICAL rows have a current ETA later than planned. Otherwise the delay is only expressed through the status.

### Lanes (origin to destination)

Shipments follow plausible trade routes. Origin and destination are always different sites.

| Lane | Shipments | Notes |
|---|---|---|
| Shanghai to Rotterdam | 4 | Busiest Asia to Europe lane |
| Shanghai to Los Angeles | 3 | Transpacific |
| Singapore to Hamburg | 3 | Needed by demo prompt 3 |
| Singapore to Rotterdam | 2 | |
| Mumbai to Jebel Ali (Dubai) | 2 | Short lane, good contrast |
| Jebel Ali (Dubai) to Rotterdam | 2 | |
| Santos to Rotterdam | 2 | Supports the "going to Rotterdam" prompt |
| Santos to New York | 2 | |
| Los Angeles to Joliet | 2 | Port to inland warehouse |
| New York to Joliet | 1 | |
| Hamburg to New York | 2 | Transatlantic westbound |
| Rotterdam to Venlo | 2 | Port to warehouse, short |
| Hamburg to Frankfurt | 1 | |
| Rotterdam to Frankfurt | 1 | |
| Frankfurt to Singapore | 1 | Warehouse as origin |
| Venlo to Hamburg | 1 | |
| Shanghai to Santos | 1 | |

Total: 32. Requirements on the distribution:

- Every one of the 12 sites appears in at least one shipment, as origin or destination, so every card shows a non-zero count.
- Rotterdam is the busiest destination (at least 8 shipments) and has at least one DELAYED and one CRITICAL shipment, so demo prompt 2 ("critical shipments going to Rotterdam") returns a result.
- The 3 CRITICAL shipments go to at least 2 different destinations.
- At least 4 sites are all clear (only ON_TIME or DELIVERED), at least 3 are amber (worst status DELAYED) and 2 or 3 are red (worst status CRITICAL). Map marker colour is the worst status per site, so this gives a three-colour map.
- Use one rule everywhere (map, cards, facets) for which shipments count toward a site: destination only, or origin and destination.

### Other attributes

| Attribute | Rule |
|---|---|
| Reference | `SHP-1001` to `SHP-1032`, unique, sequential, not sorted by status |
| Value | Between 8,000 and 450,000, rounded to hundreds. Median around 60,000. A few above 250,000, so the value-in-transit KPI is meaningful. All greater than 0 |
| Carrier | 6 fictional carriers (for example "Northwind Ocean Lines", "Meridian Freight", "Atlas Container Line"), no real company names. Sea lanes use ocean carriers, inland legs use road or rail carriers |
| Audit columns | A fixed demo user and the load date |

Value in transit (all non-DELIVERED shipments) should land at a believable figure of a few million, so the KPI tile does not read as a toy.

## 4. Positions in transit

Real-time tracking is out of scope for the MVP, so shipments have no position of their own. The Live Shipments map shows sites as markers and each shipment as a curved route between its origin and destination site, derived from the site coordinates. No in-transit coordinates are stored. If the data model later adds a current position (for example through events), it must follow these rules:

- The point lies on or near the sea lane or route between origin and destination, not on land and not on a straight line across continents.
- Position is consistent with the status, for example a DELAYED Shanghai to Rotterdam shipment can be waiting near Singapore or Suez.
- Use a few well known waypoints only (Malacca Strait about 1.80, 102.00; Suez Canal about 30.50, 32.35; Cape of Good Hope about -35.00, 18.50; Panama about 9.10, -79.70).

## 5. Realism rules for a compelling map demo

0. **Readable routes.** Routes between the same pair of sites, and routes that cross the Atlantic or Pacific, must stay distinguishable as curved arcs. The lanes in section 3 already cover long-haul pairs (Shanghai to Rotterdam, Shanghai to Los Angeles) and short regional ones (Rotterdam to Venlo, Venlo to Hamburg). Several shipments share one lane, so the arcs must not hide each other (offset or vary the curve per shipment).

1. **Real places, correct signs.** Run a bounding check per site (Santos south of the equator, Los Angeles west of Greenwich). Never use rounded city-centre pairs such as 51.0, 4.0.
2. **Cover the globe.** Markers on at least 4 continents, so the default world view fits all sites without empty halves.
3. **Colour variety.** Green, amber, red and grey (delivered) all visible on first load, matching the single status colour scheme in section 6 of the MVP.
4. **Clusters and spread.** One tight cluster (north-west Europe) and several isolated markers, to show both clustering and zoom.
5. **Believable numbers.** Counts per site range from 1 to about 10. No site has 0 shipments and none has more than a third of all shipments.
6. **Supports the demo prompts.** Delayed count is greater than 0 (8), critical to Rotterdam returns at least one row, and Singapore and Hamburg both exist so the new shipment resolves.
7. **Unambiguous names.** The agent must resolve "Hamburg" or "Singapore" to exactly one site. No two sites share a city name.
8. **Reproducible.** The same load script yields the same data every time apart from dates relative to the load date. No random data.
9. **Clean for quality gates.** Data satisfies every constraint in the data model (origin differs from destination, value above 0, valid status), so it passes utPLSQL and Playwright without special cases.
10. **No sensitive data.** Fictional carriers and references only, and no personal names beyond the demo user.

## 6. Acceptance checks for the sample data

- 12 sites and 32 shipments loaded, with the status counts in section 3.
- A query for sites with null or out-of-range coordinates returns 0 rows.
- A query for shipments with the same origin and destination returns 0 rows.
- Every site has at least 1 shipment.
- The Live Shipments map renders 12 markers in at least 3 colours and 32 curved routes at the default zoom, with every route colored by its shipment status.
- Editing a site (for example its country) in the Sites drawer is reflected in the cards and on the map.
- Demo prompts 1 to 3 return sensible results against this data.
