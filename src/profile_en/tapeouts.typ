// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": chip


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
    chip("Xavier", year: "2019", chip-size: 76pt),
    chip("Neo", year: "2022", chip-size: 76pt),
    chip("Occamy", year: "2022", chip-size: 76pt),
    chip("Picobello", year: "2025", chip-size: 76pt),
  ),
)
