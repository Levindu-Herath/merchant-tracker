# Design tokens

Source: Figma file `FE8gGYYjVHBdxxYvl0ZXnH`, read with the figma MCP server's
`get_variable_defs` on 2026-12-13.

## Colours

From Dashboard 4 (`17:1045`):

| Figma variable | Value |
| --- | --- |
| `Surface/White/100%` | `#FFFFFF` |
| `Text/400` | `#5D6470` |
| `Shade / 700` | `#2E3A59` |

Login 12 (`240:3192`) has no bound variables: `get_variable_defs` returned nothing.

## Fonts and font sizes

None defined as variables in either frame.

## Corner radii

None defined as variables in either frame.

## Still to collect

Most of the styling in these frames is set directly on layers, not through variables, so
`get_variable_defs` does not return it. Fonts, font sizes, radii and the other colours
(brand, status chips, borders) need `get_design_context` on each frame, or reading the
values in Figma's Inspect panel. Add them here when they are read.

## Dashboard 4 and Dashboard 6 (from `get_design_context`)

| What | Value |
| --- | --- |
| Page background | `#F9FCFE` |
| App bar | white, title Inter Bold 20 black |
| Card headings | Inter Medium 16 black |
| Orders Statistics numbers | Inter ExtraBold 24 black |
| Finance Statistics numbers | Inter ExtraBold 20 black |
| Stat labels | Inter Medium 16 `#6C6868` |
| Stat cards | white, radius 8; Status Statistics card radius 16 |
| Card shadow | `0 4 4 #0000001A` |
| "show details" | Inter Medium 16 `#6ACCF5` |
| "see more" | Inter Medium 16 `#68B6EF` |
| Status rows | white, radius 8, 57 high; text SemiBold 14 / 18 `#606060` (Montserrat in Figma) |
| Status circles | 40; pickup rider `#7E72F2`, picked up `#FF9F43`, confirmed `#28C76F`, cancelled `#EA5455`, delivered `#72F2E3`, partially delivered `#0598D1` |
| Row tiles | 148 x 104, radius 16; orders `#ECF7FE`, charge `#65C0FC1F` |
| Footer | Inter Bold 11 `#979797` |

The app keeps these in `lib/app/theme/`.
