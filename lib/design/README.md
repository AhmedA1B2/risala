# Risala design system

One idea runs through the app: **candlelight on ink**. Every theme is a deep
"ground" that carries the brand, a calm surface for reading, and a single warm
accent. Atmosphere lives where you contemplate (headers, Tasbih, Qibla);
reading surfaces stay still and plain.

The one recurring motif is the **octagram** (rub el hizb), the eight-pointed
star that marks divisions in a printed mushaf. It frames every number the
reader navigates by: surah, chapter, verse, hadith. Nothing else is decorative.

## Files

| File | What it holds |
| --- | --- |
| `tokens.dart` | Spacing, radii, motion, palettes, type roles, `ThemeData` |
| `widgets.dart` | Shared components (below) |
| `theme_picker.dart` | Theme swatches; applying a theme is instant |
| `strings.dart` | Interface strings added with this UI, in all nine languages |

Read tokens through the context: `context.palette`, `context.type`.

## Colour

Each theme defines the same roles (`RisalaPalette`):

| Role | Use |
| --- | --- |
| `ground` / `onGround` | Headers, Tasbih, Qibla, onboarding |
| `surface` / `surfaceRaised` | Reading surface; sheets, bars, fields above it |
| `ink` / `inkMuted` | Text and secondary text |
| `line` / `ornament` | Hairlines; outlines of decorative frames |
| `primary` / `onPrimary` | Filled controls |
| `accent` | Links, active icons, verse numbers |
| `highlight` / `wordHighlight` | Selected verse or row; selected word |

`test/widget_test.dart` checks every theme for WCAG AA contrast (4.5:1) on all
text pairings. A new theme must pass it.

Rules: no gradients as decoration, no shadows for hierarchy (use `surface`
vs `surfaceRaised` and a hairline), one filled button per screen.

## Type

| Role | Face | Use |
| --- | --- | --- |
| `display`, `title`, `name` | Amiri | Screen titles, sheet titles, names in lists |
| `prose` | Amiri | Hadith, tafsir, dhikr |
| `body`, `label`, `caption`, `numeral` | Platform face | Interface text |
| Quran text | Uthmanic Hafs / Qaloun | The reader only |

Interface text uses the platform face so all nine languages fall back cleanly.
Sizes scale with the system text size; counters and the tab bar clamp it.

## Space, shape, motion

- Spacing: 4-point scale in `RSpace`; page gutter 20; touch targets 48.
- Radii: `RRadius` 8 / 14 / 22, sheets 28, pills for chips.
- Motion: `RMotion` 140 / 220 / 380 ms, ease-out. Motion answers an action
  (a tap, a selection, a sheet). Ambient motion is limited to the theme
  scenes and is switched off when the system asks for reduced motion.

## Icons

Material Symbols, rounded family. Outlined for idle, filled for active.
Directional icons (`arrow_back`, `arrow_forward`, `chevron_right`) mirror
themselves in right-to-left layouts; never swap them by hand.

## Components

- `GroundScaffold`: ground header (title, actions, optional control) over a
  rounded reading sheet, or a full-ground body for tool screens.
- `OctagramBadge`: the numbered star.
- `RButton` (primary, secondary, danger), `RIconButton`, `RSegmented`.
- `RRow`, `RDivider`, `SectionLabel`: list building blocks; lists are rows
  with hairlines, not stacks of cards.
- `RStateView`, `RLoader`, `RSkeletonList`: empty, error and loading states.
  An empty or error state always says what happened and offers the next step.
- `showRisalaSheet`, `showRisalaSnack`, `confirmDestructive`.
- `RisalaTabBar`: five labelled destinations.

## Layout direction

The app sets `Directionality` from the saved language. Use directional
widgets (`EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`)
and `start` / `end`. Quran and Arabic hadith text is always right-to-left.
