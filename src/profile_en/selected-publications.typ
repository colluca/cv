// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": cv-publication-linked, resolve-accent-color

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)
#let bib-text = read("../publications.bib")

#cv-section(
  "Selected Publications",
  before-skip: 8pt
)

#for (i, (key, logo)) in (
  ("colagrande2026slp", "../../fig/logos/small/micro.png"),
  ("colagrande2026noc", "../../fig/logos/small/mlsys.jpeg"),
  ("paulin2024occamy", "../../fig/logos/small/vlsi.png"),
).enumerate() {
  cv-publication-linked(
    bib-text,
    key,
    logo: image(logo),
    logo-width: 4.5%,
    font-size: 10pt,
    accent-color: accent-color,
    before-skip: if i == 0 { 18pt } else { 12pt }
  )
}
