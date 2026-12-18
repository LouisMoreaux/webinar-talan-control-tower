# Plamen's prompt: restyle the app

The prompt Plamen Mushkov used to give Control Tower its look, after the app skeleton was built (prompt 3 of the
[build prompts](initial-prompts.md)). The changes requested after the first review follow it.

**Context files:** `docs/design.md`,
`applications/400/shared-components/static-files/css/control-tower.css`, `applications/400/application.apx`,
`applications/400/shared-components/themes/universal-theme/theme.apx`

## Prompt

```text
Restyle the app to look and feel like a modern marketplace web app: light and
airy, using CSS on top of the Control Tower theme.

Top navigation:
- Gray top nav background.
- Logo (text-only) at the top left.
- Simple, thin line icons, with an icon above or beside each nav label.

Page and regions:
- White background for the rest of the page.
- Region borders: thin, light gray, rounded corners.
- Region drop shadows: soft, subtle shadow, slightly stronger on hover where the
  region is interactive.
- Layout: generous spacing and a centered, max-width content area.

Rules:
- All styling goes into the global CSS file control-tower.css, using the existing
  --u-* tokens and Theme Roller values. No hex colors added on regions.
- Do not change the existing regions on the APEX pages. The only allowed page
  change is adding CSS classes (Region CSS Classes, template options or CSS
  classes properties).
- No HTML, inline CSS or JavaScript directly in regions.
- Standard components first. Before writing any custom HTML, CSS or JS beyond
  the CSS file, stop and ask.
- Edit file by file: export first, edit only changed files, import with
  apex import -files.
- Follow the session rules: bind variables only, one small step at a time, stop
  and report after each step with a diff summary.
```

## Change requests after the first review

```text
- Use the logo image control-tower-logo.png instead of text in the top nav.
- Use control-tower-icon.jpg as the app icon.
- Replace the nav icons with the supplied PNG icons (nav-home, nav-live,
  nav-shipment, nav-sites).
- Buttons: 8px radius, brand pink primary with hover and pressed states, white
  outlined default, flat grey disabled.
- Keep drop shadows only on the Key figures cards on page 1. All other regions
  get a very slim light grey border.
- Remove the breadcrumb from all pages.
```

The images are in `docs/img/`.

## Check

- The top nav is gray, with the logo at the top left and the image icons.
- The page is white, and only the Key figures cards have a shadow.
- All styling is in `control-tower.css`, and existing regions are unchanged apart from added CSS classes.
- The changed pages load with no browser errors.
