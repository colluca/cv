// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": cv-publication-linked, resolve-accent-color

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)
#let bib-text = read("../publications.bib")

#cv-section(
  "Selected Publications",
  before-skip: 14pt
)

#for (i, pub) in metadata.selected_publications.enumerate() {
  cv-publication-linked(
    bib-text,
    pub.key,
    logo: image(pub.logo),
    logo-width: 5%,
    font-size: 10pt,
    accent-color: accent-color,
    before-skip: if i == 0 { 18pt } else { 12pt }
  )
}
