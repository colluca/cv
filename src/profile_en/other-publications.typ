// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-publication, cv-section
#import "../lib.typ": cv-publication-linked, resolve-accent-color

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)
#let bib-text = read("../publications.bib")

#cv-section("Other Publications")

#for key in (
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
) {
  cv-publication-linked(bib-text, key, accent-color: accent-color)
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
