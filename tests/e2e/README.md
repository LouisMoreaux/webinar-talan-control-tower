# Control Tower end-to-end tests (Playwright)

Specs: dashboard, donut filter, shipment form validation and creation, Live Shipments map, Site drawer, assistant chat.

## Run

Needs a manager login. Export the app URL and credentials (the root `.env` holds them as `APPLICATION_URL`, `USER`, `PASSWORD`):

```bash
npm install && npx playwright install chromium
CT_URL=... CT_USER=... CT_PASSWORD=... CT_CONNECTION=... npm test
```

Every test signs in itself: the APEX session cookie is bound to the session id in the URL.

## Test data

- The creation test adds one shipment with carrier `E2E-TEST`. `npm test` removes it afterwards with `cleanup.sql`, through the SQLcl saved connection named in `CT_CONNECTION` (needs a real terminal). Run `npm run cleanup` to do it by hand, or run `cleanup.sql` through any other connection.
- The Site drawer test changes the latitude of Port of Hamburg and puts it back.
- Assertions are on rows and visible elements. The assistant test only checks that a numeric answer arrives, not its wording.
