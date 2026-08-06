// Shared helpers for hand-formatting publication entries straight from a
// .bib file. See selected-publications.typ for why: bibliography() only
// ever hyperlinks the literal URL/DOI field's own rendered text — no CSL
// or Typst API lets us redirect that link onto the rest of the entry, or
// move it while hiding the URL.

#import "../third_party/brilliant-cv/src/lib.typ": cv-skill-tag

// Extract the field block for `key`, brace-counted so nested braces (e.g.
// {\"u} accents) don't confuse the boundary.
#let find-entry(text, key) = {
  let m = text.match(regex("@([A-Za-z]+)\{" + key + ","))
  assert.ne(m, none, message: "publication key not found in bib: " + key)
  let entry-type = m.captures.at(0)
  let open-idx = m.start + 1 + entry-type.len()
  let depth = 1
  let i = open-idx + 1
  while depth > 0 {
    let c = text.at(i)
    if c == "{" { depth += 1 } else if c == "}" { depth -= 1 }
    i += 1
  }
  (type: entry-type, body: text.slice(open-idx + 1, i - 1))
}

// Decode escaped LaTeX symbols (\&, \%, \_, \$, \#) and strip stray braces,
// since we're reading the .bib ourselves instead of going through a
// BibTeX-aware parser and would otherwise leave raw LaTeX source in the
// rendered CV.
#let unescape-latex(s) = {
  s
    .replace("\\&", "&")
    .replace("\\%", "%")
    .replace("\\_", "_")
    .replace("\\$", "$")
    .replace("\\#", "#")
    .replace("{", "")
    .replace("}", "")
}

// Extract a single `field = {value}` from an entry body, brace-counted.
#let extract-field(body, field) = {
  let m = body.match(regex("\b" + field + "\s*=\s*\{"))
  if m == none { return none }
  let open-idx = m.end - 1
  let depth = 1
  let i = open-idx + 1
  while depth > 0 {
    let c = body.at(i)
    if c == "{" { depth += 1 } else if c == "}" { depth -= 1 }
    i += 1
  }
  unescape-latex(body.slice(open-idx + 1, i - 1))
}

// Same named palette as brilliant-cv's utils/styles.typ (private there, so
// not importable) — mirrors metadata.layout.awesome_color's presets. A
// value not in this map is treated as a literal hex color, same fallback
// as the package's own _set-accent-color.
#let awesome-colors = (
  skyblue: rgb("#0395DE"),
  red: rgb("#DC3522"),
  nephritis: rgb("#27AE60"),
  concrete: rgb("#95A5A6"),
  darknight: rgb("#131A28"),
)

#let resolve-accent-color(awesome-color) = {
  if awesome-color in awesome-colors {
    awesome-colors.at(awesome-color)
  } else {
    rgb(awesome-color)
  }
}

// BibTeX author field ("Last, First and Last2, First2 and ...") to a
// readable "First Last, First2 Last2, and First3 Last3" list. More than
// three authors collapses to "First Last et al.".
#let format-authors(field) = {
  let to-first-last(name) = {
    let parts = name.trim().split(", ")
    if parts.len() == 2 { parts.at(1) + " " + parts.at(0) } else { name.trim() }
  }
  let names = field.split(" and ").map(to-first-last)
  if names.len() == 1 {
    names.at(0)
  } else if names.len() <= 3 {
    names.slice(0, -1).join(", ") + ", and " + names.last()
  } else {
    names.at(0) + " et al"
  }
}

// Render one publication as "Authors. "Title," in Venue.", wrapped in a
// link to its URL/DOI when available. Pass `logo` (e.g. an `image(...)`) to
// display the venue's logo to the left, same layout as cv-entry's; `logo-width`
// (as a fraction of the entry's width, default 4%) controls its column width.
// Pass `accent-color` (e.g. resolve-accent-color(metadata.layout.awesome_color))
// to color the title the same as the rest of the CV. Pass `before-skip` to
// override the default 8pt skip above this entry only, e.g. to pull two
// entries closer together or push them further apart (mirrors cv-entry's
// `before-skip`). Pass `font-size` to override the entry's text size (default:
// inherited from the surrounding document).
#let cv-publication-linked(
  bib-text,
  key,
  logo: none,
  logo-width: 4%,
  accent-color: none,
  before-skip: none,
  font-size: none,
) = {
  set par(justify: true)
  let entry = find-entry(bib-text, key)
  let author = format-authors(extract-field(entry.body, "author"))
  let title = extract-field(entry.body, "title")
  let venue = extract-field(entry.body, "booktitle")
  if venue == none { venue = extract-field(entry.body, "journal") }

  let url = extract-field(entry.body, "url")
  if url == none {
    let doi = extract-field(entry.body, "doi")
    if doi != none { url = "https://doi.org/" + doi }
  }

  let title = if accent-color == none { title } else { text(fill: accent-color)[#title] }
  let body = [#author. "#title", in #emph(venue).]
  let content = if url != none { link(url)[#body] } else { body }

  let entry-body = pad(
    // Inset horizontally so entries sit indented relative to the full-width
    // section header/rule above them, matching cv-entry.
    x: 20pt,
    if logo == none {
      content
    } else {
      table(
        columns: (logo-width, 1fr),
        inset: 0pt,
        stroke: 0pt,
        column-gutter: 8pt,
        align: horizon,
        {
          set image(width: 100%)
          logo
        },
        content,
      )
    },
  )

  block(
    above: if before-skip != none { before-skip } else { 8pt },
    below: 8pt,
    if font-size != none { text(size: font-size, entry-body) } else { entry-body },
  )
}

// A skills-section row: a category label (small, gray, left-aligned) next
// to its tags, in a narrow-left-column / wide-right-column layout. Pass
// `accent-color` (e.g. resolve-accent-color(metadata.layout.awesome_color))
// to color the tags the same as the rest of the CV. Pass `before-skip` to
// override the default 6pt skip above this row only, e.g. to pull two rows
// closer together or push them further apart (mirrors cv-entry's
// `before-skip`).
#let skill-row(label, tags, accent-color: none, before-skip: 6pt) = {
  v(before-skip)
  // Inset horizontally so rows sit indented relative to the full-width
  // section header/rule above them, matching cv-entry.
  pad(
    x: 20pt,
    table(
      columns: (17%, 1fr),
      inset: 0pt,
      column-gutter: 10pt,
      stroke: none,
      align: left + horizon,
      text(size: 10pt, weight: "medium", fill: gray, upper(label)),
      tags.map(t => cv-skill-tag(t, color: accent-color)).join(),
    ),
  )
}
