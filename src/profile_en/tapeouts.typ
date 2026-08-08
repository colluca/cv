// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": chip, resolve-secondary-color

#let metadata = toml("./metadata.toml")
#let secondary-color-value = if "secondary_color" in metadata.layout { metadata.layout.secondary_color } else { "#95A5A6" }
#let secondary-color = resolve-secondary-color(secondary-color-value)


#cv-section(
  "Tapeouts",
  before-skip: 8pt
)

#v(8pt)
#pad(
  x: 20pt,
  table(
    columns: (1fr,) * 4,
    column-gutter: 0pt,
    inset: 0pt,
    stroke: none,
    align: center + horizon,
    chip("Xavier", "TSMC65", year: "2019", chip-size: 80pt, secondary-color: secondary-color),
    chip("Neo", "TSMC65", year: "2022", chip-size: 80pt, secondary-color: secondary-color),
    chip("Occamy", "GF12", year: "2022", chip-size: 80pt, secondary-color: secondary-color),
    chip("Picobello", "TSMC7", year: "2025", chip-size: 80pt, secondary-color: secondary-color),
  ),
)
