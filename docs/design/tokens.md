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
