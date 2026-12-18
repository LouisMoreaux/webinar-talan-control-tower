# Control Tower design guide

A light, calm dashboard: white surfaces, thin grey borders, one strong accent, and status colors that mean the same
thing everywhere. There is no dark mode.

## Where the styling lives

| What | Where |
|---|---|
| Palette, buttons, radius | Theme Roller style `Control Tower`, based on Vita (`applications/400/shared-components/themes/universal-theme/theme.apx`) |
| Font, status colors, badges, `--ct-*` tokens | `applications/400/shared-components/static-files/css/control-tower.css` |

Do not add hex colors to regions. Use the tokens. The exceptions are the map layers on page 4 and the donut slices on
page 1, which need literal values: a chart draws a `var(...)` color as black. Keep them equal to the status colors below.

## Brand

| Token | Value |
|---|---|
| Accent (`--ct-brand`) | `#e61e4d` (hover `#d70466`, pressed `#bd1e59`) |
| Body text | `#222222` |
| Muted navigation text | `#717171` |
| Border | `#dddddd` |
| Font | Inter |
| Logo | Text only, `docs/img/control-tower-logo.png` |

## Status colors

| Status | Text | Background |
|---|---|---|
| `ON_TIME` | `#1e8e3e` | `#e6f4ea` |
| `DELAYED` | `#b86e00` | `#fef3e0` |
| `CRITICAL` | `#c5221f` | `#fce8e6` |
| `DELIVERED` | `#5f6368` | `#eceff1` |

Never rely on color alone: show the status as text too.

## Shape and space

- Radius 8px for controls, 12px for cards and regions.
- 24px between regions, content at most 1200px wide.
- Borders rather than shadows.
