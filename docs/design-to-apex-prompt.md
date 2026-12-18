# Design-to-APEX Conversion Prompt

A reusable prompt, and a short skill outline, for turning a visual design or reference (screenshot, mockup, Figma export, HTML sketch) into Oracle APEX pages for the Control Tower app.

Treat property, template option and CSS variable names as starting points: verify each one against the APEX 26.2 Universal Theme documentation and the compiler output. The target is Oracle Database 23.26 and APEX 26.2, with Claude Code writing APEXlang source files and importing them through SQLcl. Quick SQL and the Builder AI Assistant are not used.

## 1. Inputs

Fill these in before running the prompt. Missing inputs should be asked for, not guessed.

| # | Input | Example for Control Tower |
|---|---|---|
| 1 | Design reference | Image path(s) or HTML file, one per screen, one per screen, light theme only |
| 2 | Screen list | Dashboard (Page 1), Shipments (Page 2), Shipment form modal (Page 3), Live Shipments map (Page 4), Sites (Page 5), Site form drawer (Page 6), from `docs/screens.md` |
| 3 | Data sources | Tables, views and columns per region (`SITES`, `SHIPMENTS`, site-status view) from `docs/data-model.md` |
| 4 | Brand tokens | Primary color, font, logo file, status colors (`ON_TIME` green, `DELAYED` amber, `CRITICAL` red, `DELIVERED` grey) |
| 5 | Behavior | Linked filtering, dynamic actions, authorization (`viewer`, `manager`) from `docs/app-spec.md` |
| 6 | Target | Workspace, parsing schema, application id, page ids, and the app's existing source folder |
| 7 | Priority and cut list | Must vs Should items, so the model can drop Should items first |

## 2. The prompt (copy and paste)

Replace the `<...>` placeholders. Attach the design files and the spec docs.

````text
You are converting a visual design into Oracle APEX 26.2 pages using Universal
Theme. You write APEX application source files (APEXlang), not Builder clicks.
Do not use Quick SQL or the Builder AI Assistant.

INPUTS
- Design reference: <paths to images/HTML, one per screen, light theme only>
- Screens to build: <page numbers and names>
- Data: <tables/views and columns per region>; use only these objects.
- Brand tokens: <primary color, font, logo, status colors>
- Behavior: <linked filters, dynamic actions, authorization schemes>
- Target: workspace <ws>, schema <schema>, app <id>, source dir <path>

STEPS (stop and report after each step, do not skip ahead)
1. Read before writing. Read the spec files, the existing application source,
   and the project instructions. List what already exists
   (pages, shared components, theme style) so you extend instead of duplicate.
2. Analyse the design. For each screen output a table: zone (header, left nav,
   body rows/columns, drawer), the component in it, and the data it shows.
   Mark anything you cannot map to a standard APEX component as OPEN QUESTION.
3. Map zones to APEX. For each zone choose, in this order of preference:
   a standard Universal Theme region/template, then a template option or
   modifier class, then theme CSS, and only last a custom template.
   Use these mappings as defaults:
   - Page frame: Standard page template, side navigation menu, header with
     global buttons. Dashboard body in a grid (12 columns), regions placed
     by row/column with column spans that collapse at small widths.
   - KPI tiles: Cards region (or Badge list) with a compact card style,
     one card per KPI, big number as title, label as subtitle.
   - Site/shipment cards: Cards region, a card layout template, with
     title, subtitle, badge (status), and a footer/action for drill-down.
     Pair with a Faceted Search region (status, site type, country) bound to
     the same source. Provide a "No data found" message in business language.
   - Map (Page 4, Live Shipments): Map region with a Points layer from the
     sites query (latitude, longitude), point color from a column that holds
     the worst-status value, popup with site name and counts, plus a Lines
     layer from the route view (GeoJSON curved line per shipment, color from
     the shipment status, label = reference, tooltip with origin to
     destination, status, ETA, carrier, value). Set initial position and
     zoom so all markers are visible. No hardcoded coordinates.
   - Sites (Page 5) and Site form (Page 6): report with an Edit action,
     and a Modal Dialog page using the drawer template (opens from the
     right), form region, Save and Cancel buttons, business-friendly
     validations, closes and refreshes the caller.
   - Charts: Chart regions (donut for status, line or bar for value by
     ETA week), series color mapped per status.
   - Chat/AI panel: a drawer or side region opened from a header button.
   - Modal form: Modal Dialog page, form region, Create and Cancel buttons,
     validations with business-friendly messages, closes and refreshes caller.
4. Theme and tokens. Do not scatter hex colors across regions.
   - Put brand colors, font and radii in the theme style (Theme Roller
     output) so they become the Universal Theme CSS custom properties
     (the `--ut-*` variables). Verify the exact variable names in the
     installed theme before using them.
   - Define status colors once as CSS custom properties
     (for example `--ct-status-on-time`, `--ct-status-delayed`,
     `--ct-status-critical`, `--ct-status-delivered`) in the app's CSS file
     and reuse them for map points, route lines, chart series, card badges and legends.
   - Light theme only, no dark values. Do not rely on color alone for status:
     add a text label or icon.
5. Template options. Prefer template options over custom CSS (for example
   region and card template options for style, spacing, header visibility,
   and for hiding or collapsing at small widths). Record each option used
   and the region it applies to. Custom CSS goes in one file, scoped to a
   static region ID or a CSS class you add, never overriding global
   Universal Theme selectors.
6. Generate. Write the page, region, item, button, dynamic action and
   validation definitions in the project's source format. Rules:
   - Bind variables only. No SQL built by concatenating items or model input.
   - Static IDs on every region that a dynamic action targets.
   - Linked filtering: chart click sets a page item, then
     refresh dependent regions. Add a Reset filters button.
   - Authorization schemes on pages, buttons and processes as specified.
   - Keep `name`/`title`/`label` text free of parentheses and bare colons
     (they can break the APEXlang formatter), and parenthesise `where (:ITEM ...)`
     conditions inside fenced SQL blocks.
7. Validate and import. Run the project's format and compiler checks, then
   import. Pass the workspace id explicitly after confirming it with a query,
   and do not trust a tool "pass" status for the import: confirm in
   `apex_applications` and the page list that the pages exist.
8. Verify against the design. Run the app, capture screenshots at laptop
   (about 1440 px) and phone (about 390 px) widths,
   and compare each to the reference. Work through the checklist below and
   report each item as pass, fail or not checked, with evidence.
9. Report. Output: files changed, template options and CSS variables used,
   deviations from the design and why, OPEN QUESTIONS, and the remaining
   gaps. Never claim "matches the design" without screenshot evidence.

CONSTRAINTS
- Smallest change that satisfies the design. Reuse standard components.
- Do not invent data, columns, pages or features absent from the inputs.
- One status color scheme everywhere. Light theme only.
- Ask rather than guess when the design is ambiguous or inputs are missing.
- Out of scope unless stated: new tables, redesign of the data model,
  anything on the MVP "out of scope" list.
````

## 3. Verification checklist

Use after each run. Record pass, fail or not checked, with a screenshot or query as evidence.

**Structure**
- [ ] Every screen in the design maps to a page; every zone maps to a region or a documented OPEN QUESTION.
- [ ] No duplicate pages or shared components created when existing ones could be extended.
- [ ] Application imports cleanly; pages exist in `apex_applications` and the page list (not just a tool status of pass).

**Look and theme**
- [ ] Brand color, font and logo come from the theme style, not per-region hex codes.
- [ ] Status colors are defined once and reused by map points, route lines, chart, cards and badges.
- [ ] Light theme readable (contrast, chart axes, map popup and route tooltip, badges).
- [ ] Status is also conveyed by text or icon, not color alone.
- [ ] Custom CSS is in one file, scoped, and does not override global Universal Theme selectors.

**Components**
- [ ] Cards region shows title, subtitle, badge and action; empty state message is written for the business user.
- [ ] Faceted search is bound to the cards source and filters it.
- [ ] Map shows all site markers at default zoom, in at least 3 colors with the sample data, popup content correct.
- [ ] Map shows one curved, status-colored route per shipment with a label and a tooltip, and the status filter hides routes.
- [ ] Charts use the shared status colors and the correct data.

**Behavior**
- [ ] Chart slice click filters the other regions; Reset clears.
- [ ] Modal form validates with clear messages; save closes the dialog and refreshes the caller.
- [ ] Site drawer opens from the Sites page, validates, saves and refreshes the caller.
- [ ] Authorization: viewer cannot see or run manager-only actions.

**Responsive and quality**
- [ ] Laptop (about 1440 px) and phone (about 390 px) screenshots match the design intent; no horizontal scroll on phone.
- [ ] Bind variables only; no concatenated SQL; static IDs on dynamic action targets.
- [ ] `codescan` and APEX-SERT run on the result; findings fixed or accepted with a reason.
- [ ] Playwright smoke test: dashboard loads with chart and cards; Live Shipments map loads with markers and routes.

## 4. Reusable skill outline

If the prompt proves useful, promote it to a skill (for example `design-to-apex`) so it can be invoked with just the inputs.

```text
design-to-apex/
  SKILL.md              frontmatter (name, description with trigger phrases such
                        as "convert design to APEX", "mockup to APEX page"),
                        then the 9 steps from section 2, kept short
  references/
    component-map.md    design zone -> APEX region/template/template option table
                        (grow it from real runs; verified entries only)
    theme-tokens.md     verified --ut-* variable names, --ct-status-* convention,
                        light values
    gotchas.md          APEXlang tooling problems found on real runs
    checklist.md        the verification checklist from section 3
  templates/
    screen-analysis.md  the per-screen zone table (step 2)
    report.md           the final report format (step 9)
```

Skill rules: the description says when to use it; SKILL.md stays short and links to references; the reference files hold only entries verified against a real import, each marked with the APEX version it was checked on.
