// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-publication, cv-section
#import "../lib.typ": cv-publication-linked, resolve-accent-color

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)
#let bib-text = read("../publications.bib")

#cv-section(
  "Additional Publications",
  before-skip: 14pt
)

// Must match the entry count in selected-publications.typ, so numbering
// continues on from the selected publications listed above.
#let base-offset = 3

#for (i, key) in (
  "colagrande2025xbar",
  "colagrande2025gemm",
  "colagrande2025chaining",
  "colagrande2025copift",
  "colagrande2026copiftv2",
  "colagrande2025tamingoffload",
  "colagrande2024optimizingoffload",
  "scheffler2024saris",
  "zhang2026flatattention",
  "zhang2025flatattention",
  "scheffler2025occamy",
  "potocnik2024",
).enumerate() {
  cv-publication-linked(
    bib-text,
    key,
    accent-color: accent-color,
    before-skip: if i == 0 { 18pt } else { 12pt },
    number: base-offset + i + 1,
  )
}

// #cv-publication(
//   bib: bibliography("../publications.bib"),
//   key-list: (
//     "colagrande2025xbar",
//     "colagrande2025gemm",
//     "colagrande2025chaining",
//     "colagrande2025copift",
//     "colagrande2026copiftv2",
//     "colagrande2024optimizingoffload",
//     "paulin2024occamy",
//     "scheffler2024saris",
//     "zhang2025flatattention",
//     "colagrande2025tamingoffload",
//     "scheffler2025occamy",
//     "potocnik2024",
//     "zhang2026flatattention",
//   ),
//   ref-style: "ieee",
//   ref-full: false,
// )
