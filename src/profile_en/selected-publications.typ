// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": cv-publication-linked, resolve-accent-color

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)
#let bib-text = read("../publications.bib")

#cv-section("Selected Publications")

#for (key, logo) in (
  ("colagrande2026slp", "../../fig/logos/micro.png"),
  ("colagrande2026noc", "../../fig/logos/mlsys.jpeg"),
  ("paulin2024occamy", "../../fig/logos/vlsi.png"),
) {
  cv-publication-linked(bib-text, key, logo: image(logo), accent-color: accent-color)
}
