# Required Screens

Defines the screens of the Control Tower app. Aligned with `docs/control-tower-mvp.md` (sections 2, 4, 5 and 6). Core question every screen supports: "What is delayed, where is it, and what do I do about it?"

| # | Screen | APEX page | Type |
|---|---|---|---|
| 1 | Dashboard | Page 1, Control Tower (home) | Normal page |
| 2 | Live Shipments map | Page 4, Live Shipments | Normal page |
| 3 | Cards | Region on Page 1 (site cards) and Page 2 (shipments) | Region |
| 4 | Shipment details | Page 2 (shipments list) detail view | Normal or modal page |
| 5 | Creation form | Page 3, Shipment form | Modal page |
| 6 | Sites | Page 5, Sites | Normal page |
| 7 | Site form | Page 6, Site form | Drawer (modal dialog page) |

All screens share one status color scheme (`ON_TIME`, `DELAYED`, `CRITICAL`, `DELIVERED`), use the light theme only (no dark mode), and stay readable at laptop and phone widths.

---

## 1. Dashboard (Page 1: Control Tower)

**Purpose:** One-glance overview of network health. The landing page for the operations manager.

**Key components**
- KPI tiles (cards or badges)
- Status donut chart
- Value line or bar chart by ETA week (first to cut)
- Site cards with faceted search (see screen 3)
- Header button that opens the AI chat drawer
- Reset filters button

**Data shown**
- KPIs: total shipments, delayed, critical, total value in transit
- Shipments by status, value by ETA week
- Per-site status and shipment counts

**Navigation**
- Entry point after login; nav menu links to Live Shipments (Page 4), Shipments (Page 2) and Sites (Page 5)
- Site card or shipment link goes to shipment details
- "New shipment" opens the creation form (screen 5)

**User actions**
- Click a donut slice to filter the other regions (linked filtering)
- Use facets (status, site type, country)
- Reset filters
- Open the AI chat to ask about shipments or create one
- Regions refresh after any shipment is created (the map on Page 4 shows it on its next load)

---

## 2. Live Shipments (Page 4: Live Shipments)

**Purpose:** Show where shipments are and where problems are geographically, as routes between sites.

**Key components**
- Full-page map region
- Site layer: one marker per site, with a popup
- Route layer: one curved line per shipment from origin to destination, like an airplane route (an arc, not a straight line)
- Label on each route (shipment reference)
- Tooltip on each route
- Status filter and a legend with the four status colors

**Data shown**
- Sites: `SITES` (latitude, longitude, name, type, country) with the derived worst status. Marker color = worst shipment status at the site. Popup: site name, type, shipment counts by status
- Routes: view `CT_SHIPMENT_ROUTES_V`, built from `SHIPMENTS` joined to the origin and destination `SITES`. The arc is computed in the view and nothing is stored. Line color = shipment status
- Tooltip: reference, origin to destination, status, ETA, carrier, value

**Navigation**
- Site popup links to the Sites page, and to the shipments list filtered on that site
- Route tooltip or click links to the shipment details (Page 2)

**User actions**
- Hover a route for its tooltip, click a marker for its popup
- Filter routes by status
- Pan and zoom
- The page loads current data, so a shipment created from the form or the agent appears as a new route on the next load

**Readability**
- Delivered routes are grey and thin, critical routes are red and drawn on top
- Several shipments on the same lane get slightly different curves so they do not hide each other

---

## 3. Cards (site cards on Page 1; optional shipment cards on Page 2)

**Purpose:** Scannable list of sites with their status, searchable and filterable.

**Key components**
- Cards region, one card per site
- Status badge, shipment count
- Faceted search region (status, site type, country)

**Data shown**
- Site name, type (`PORT` or `WAREHOUSE`), country
- Status badge (worst status), shipment count
- Empty state message when no site matches the filters

**Navigation**
- Card action opens the shipments list filtered on that site
- Card link opens the Sites page (screen 6) for that site

**User actions**
- Filter with facets or search
- Click a card to filter other regions or drill into its shipments
- Cards react to chart slice filters

---

## 4. Shipment details (Page 2: Shipments, detail view)

**Purpose:** List all shipments and show the full record of one, answering "what do I do about it?".

**Key components**
- Shipments list (interactive report or cards) with a "New shipment" button
- Detail view of one shipment (modal or drill-down page, read-only in MVP)
- Edit button (cut first if time runs short; create only)

**Data shown**
- `reference`, status badge, origin and destination site names
- ETA, `value_amount`, `carrier`
- `created_by`, `created_on`

**Navigation**
- From the dashboard (nav menu, site card), the map (popup, route tooltip) or the Sites page to the list, then to a row's details
- Back to the dashboard
- Edit opens the shipment form prefilled

**User actions**
- Search, sort and filter the list
- Open a shipment
- Create a new shipment
- Edit a shipment (optional)

---

## 5. Creation form (Page 3: Shipment form, modal)

**Purpose:** Create a shipment (edit if time allows) with clear validation. The agent offers a conversational alternative with the same rules.

**Key components**
- Modal dialog with form region
- Fields: origin (site select), destination (site select), value, ETA, carrier
- Create and Cancel buttons

**Data shown**
- Site lists from `SITES`
- `status` is not entered: defaults to `ON_TIME` on create
- `reference` is generated

**Validation (business-friendly messages)**
- Origin and destination required and different
- Value greater than 0
- ETA in the future
- Carrier required

**Navigation**
- Opened from the "New shipment" button on Page 1 or Page 2
- Closes on save or cancel and returns to the calling page

**User actions**
- Fill and submit, or cancel
- On success: dialog closes and a dynamic action refreshes charts, KPIs and cards

---

## 6. Sites (Page 5: Sites)

**Purpose:** List all sites and let a manager keep their details correct, since site names and coordinates drive the cards, the map and the agent lookups.

**Key components**
- Sites report (interactive report or cards), one row per site
- Edit action per row (manager only)
- No create and no delete in the UI

**Data shown**
- Name, type (`PORT` or `WAREHOUSE`), country, latitude, longitude
- Status badge (worst shipment status) and shipment count, from the site status view
- Empty state message when no site matches the search

**Navigation**
- From the nav menu, the dashboard site cards and the map site popup
- Row link to the shipments list filtered on that site
- Edit opens the Site form drawer (screen 7)

**User actions**
- Search, sort and filter
- Edit a site (manager). A viewer sees the list without the Edit action

---

## 7. Site form (Page 6: Site form, drawer)

**Purpose:** Edit one site with clear validation, in the same way a shipment is created or edited through its modal form.

**Key components**
- Drawer dialog (modal dialog page using the drawer template, opening from the right) with a form region
- Fields: name, type (select), country, latitude, longitude
- Save and Cancel buttons

**Data shown**
- The current values of the selected site, loaded by `site_id`
- Status and shipment count are shown read-only, not editable

**Validation (business-friendly messages)**
- Name required and unique
- Type is Port or Warehouse
- Country required
- Latitude between -90 and 90, longitude between -180 and 180

**Navigation**
- Opened from the Edit action on Page 5. Page 6 is manager only, a direct URL as a viewer shows the authorization error
- Closes on save or cancel and returns to the Sites page

**User actions**
- Change fields and save, or cancel
- On success: the drawer closes and a dynamic action refreshes the Sites report. Cards and the map show the change on their next load. The save goes through `CT_SHIPMENT_API.update_site`
