// Imports
#import "../components.typ": ats-text, chip, chip-row, cv-section, resolve-secondary-color

#let metadata = toml("./metadata.toml")
#let secondary-color-value = if "secondary_color" in metadata.layout { metadata.layout.secondary_color } else { "#95A5A6" }
#let secondary-color = resolve-secondary-color(secondary-color-value)


#cv-section(
  "Tapeouts",
  before-skip: 8pt
)

#chip-row(
  before-skip: 8pt,
  chip("Xavier", "TSMC65", year: "2019", chip-size: 70pt, secondary-color: secondary-color),
  chip("Neo", "TSMC65", year: "2022", chip-size: 70pt, secondary-color: secondary-color),
  chip("Occamy", "GF12", year: "2022", chip-size: 70pt, secondary-color: secondary-color),
  chip("Picobello", "TSMC7", year: "2025", chip-size: 70pt, secondary-color: secondary-color),
  // The "Tapeout in Jan. 2027" placeholder is baked into the PNG, so repeat
  // it as hidden text to keep it machine-readable.
  ats-text(alignment: center + horizon)[Tapeout in Jan. 2027] + chip("Gwaihir", "TSMC7", year: "2027", url: "https://github.com/pulp-platform/gwaihir", chip-size: 70pt, secondary-color: secondary-color),
)
