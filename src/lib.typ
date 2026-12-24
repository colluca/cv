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

#let resolve-secondary-color(value) = {
  if value in awesome-colors {
    awesome-colors.at(value)
  } else {
    rgb(value)
  }
}

// Invisible, zero-footprint text for PDF text extraction only: names that
// the page shows as pictures (institution logos, header icons), so
// applicant-tracking systems can read them. Fully transparent rather than
// white, so it can't show through on top of a logo, and not hide(), which
// drops the text from the PDF altogether. Keep it to what the page already
// shows: hidden keyword lists are what some screeners flag. Size it so the
// text fits inside the picture it labels; overlapping visible text can
// interleave the two in extraction.
#let ats-text(body, size: 4pt, alignment: horizon + left, width: auto) = place(
  alignment,
  box(width: width, text(size: size, fill: rgb(0, 0, 0, 0), body)),
)

// Normalize display names to lower-case asset slugs, e.g. "Picobello" ->
// "picobello" for fig/chips/picobello.jpg.
#let slugify-name(name) = {
  lower(str(name)).replace(" ", "-")
}

// Resolve a chip's image slug and link target (see `chip`). Shared with the
// HTML rendering in html.typ, so both outputs point at the same places.
#let chip-target(name, year: "2025", url: none, slug: none) = (
  slug: if slug == none { slugify-name(name) } else { slug },
  url: if url == none {
    "http://asic.ethz.ch/" + str(year) + "/" + str(name).replace(" ", "") + ".html"
  } else {
    url
  },
)

// A linked chip tile for tapeout sections. The image is loaded from
// `fig/chips/<slug>.png`, where `slug` defaults to a lower-case version of
// `name`. Pass `chip-size` to control the rendered image height while
// preserving the image's aspect ratio. The whole image+label tile links to
// `url`; if omitted, the URL is built as
// `http://asic.ethz.ch/<year>/<name>.html`.
#let chip(name, technology, year: "2025", url: none, slug: none, chip-size: 46pt, image-height: none, label-size: 12pt, label-gap: -4pt, shadow-offset: 0pt, shadow-fill: none, secondary-color: rgb("#95A5A6"), tertiary-color: rgb("#8b8b8b")) = {
  let (slug, url) = chip-target(name, year: year, url: url, slug: slug)
  let chip-size = if image-height == none { chip-size } else { image-height }
  let image-path = "../fig/chips/" + slug + ".png"
  let chip-image = context {
    let image-content = image(image-path, height: chip-size)
    let image-size = measure(image-content)
    box(
      width: image-size.width,
      height: image-size.height,
    )[
      #place(image-content)
    ]
  }
  let body = align(center)[
    #chip-image
    #v(label-gap)
    #text(size: label-size, weight: "medium", name)
    #text(size: label-size, weight: "medium", [(#year)])
    #v(-6pt)
    #text(size: 10pt, fill: tertiary-color, technology)
  ]
  link(url)[#body]
}

// A row of `chip` tiles, spread across the section's width.
#let chip-row(..chips, before-skip: 8pt) = {
  v(before-skip)
  pad(
    // Inset horizontally so the row sits indented relative to the full-width
    // section header/rule above it, matching cv-entry.
    x: 20pt,
    table(
      // Natural-width columns spread by fractional gutters, so chips of
      // different aspect ratios fit on one row without overlapping.
      columns: (auto,) * chips.pos().len(),
      column-gutter: 1fr,
      inset: 0pt,
      stroke: none,
      align: center + horizon,
      ..chips.pos(),
    ),
  )
}

// BibTeX author field ("Last, First and Last2, First2 and ...") to a
// readable "First Last and First2 Last2" or "First Last, First2 Last2, and
// First3 Last3" list. More than three authors collapses to "First Last et al.".
#let format-authors(field) = {
  let to-first-last(name) = {
    let parts = name.trim().split(", ")
    if parts.len() == 2 { parts.at(1) + " " + parts.at(0) } else { name.trim() }
  }
  let names = field.split(" and ").map(to-first-last)
  if names.len() == 1 {
    names.at(0)
  } else if names.len() == 2 {
    names.join(" and ")
  } else if names.len() <= 3 {
    names.slice(0, -1).join(", ") + ", and " + names.last()
  } else {
    names.at(0) + " et al"
  }
}

// Look up one publication in the .bib text and return the fields the CV
// shows: (author, title, venue, year, url). `year` is none if the entry has
// none; `url` falls back to the DOI link, or
// none if the entry has neither.
#let parse-publication(bib-text, key) = {
  let entry = find-entry(bib-text, key)
  let venue = extract-field(entry.body, "booktitle")
  if venue == none { venue = extract-field(entry.body, "journal") }
  let url = extract-field(entry.body, "url")
  if url == none {
    let doi = extract-field(entry.body, "doi")
    if doi != none { url = "https://doi.org/" + doi }
  }
  (
    author: format-authors(extract-field(entry.body, "author")),
    title: extract-field(entry.body, "title"),
    venue: venue,
    year: extract-field(entry.body, "year"),
    url: url,
  )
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
// inherited from the surrounding document). Pass `number` to prefix the entry
// with a plain "[N] " label (e.g. for a running count across a list).
#let cv-publication-linked(
  bib-text,
  key,
  logo: none,
  logo-width: 4%,
  accent-color: none,
  before-skip: none,
  font-size: none,
  number: none,
) = {
  set par(justify: true)
  let (author, title, venue, year, url) = parse-publication(bib-text, key)

  let title = if accent-color == none { ["#title"] } else { text(fill: accent-color)["#title"] }
  let venue-details = if year != none {
    [#emph(venue), #year.]
  } else {
    [#emph(venue).]
  }
  let body = [#author. #title, in #venue-details]
  let prefix = if number != none { "[" + str(number) + "] " } else { "" }
  let content = if url != none { [#prefix#link(url)[#body]] } else { [#prefix#body] }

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
#let skill-row(label, tags, accent-color: none, secondary-color: rgb("#95A5A6"), before-skip: 6pt) = {
  v(before-skip)
  // Inset horizontally so rows sit indented relative to the full-width
  // section header/rule above them, matching cv-entry.
  pad(
    x: 20pt,
    table(
      columns: (18%, 1fr),
      inset: 0pt,
      column-gutter: 10pt,
      stroke: none,
      align: left + horizon,
      text(size: 10pt, weight: "medium", fill: secondary-color, upper(label)),
      par(
        leading: 0.45em,
        tags.map(t => cv-skill-tag(t, color: accent-color)).join()
      ),
    ),
  )
}

// Group an integer's digits with thousands separators, e.g. 1234 -> "1,234".
#let format-thousands(n) = {
  let digits = str(n)
  let count = digits.len()
  let out = ""
  for (i, ch) in digits.clusters().enumerate() {
    if i > 0 and calc.rem(count - i, 3) == 0 { out += "," }
    out += ch
  }
  out
}

// A row of big-number "stat tiles" (e.g. GitHub contribution counts), each
// a large accent-colored value over a small gray uppercase label, evenly
// split across the row's width. `stats` is an array of (value: ..., label:
// ...) dictionaries. Pass `accent-color` (e.g.
// resolve-accent-color(metadata.layout.awesome_color)) to color the values
// the same as the rest of the CV. Pass `before-skip` to override the
// default 6pt skip above this row only (mirrors skill-row's `before-skip`).
// Pass `width` to control how much horizontal space the tile row should use
// within the section inset; narrower widths stay centered.
#let stat-tile-row(stats, accent-color: none, secondary-color: rgb("#a7afaf"), before-skip: 6pt, width: 100%) = {
  v(before-skip)
  // Inset horizontally so the row sits indented relative to the full-width
  // section header/rule above it, matching cv-entry.
  pad(
    x: 20pt,
    align(center)[
      #block(
        width: width,
        table(
          columns: (1fr,) * stats.len(),
          inset: 0pt,
          stroke: none,
          align: center + horizon,
          ..stats.map(s => align(center)[
            #text(size: 22pt, weight: "bold", fill: accent-color, s.value) \
            #text(size: 9pt, weight: "medium", fill: secondary-color, tracking: 1pt, upper(s.label))
          ]),
        ),
      )
    ],
  )
}

// A single caption+logo tile for project-group. Pass `logo` (e.g. an
// `image(...)`) to display it below the caption; omitted logos fall back to
// a plain accent-colored monogram (the caption's first letter) so tiles
// stay visually aligned even before every project has a real logo asset.
// Pass `link-url` to make the whole tile (logo and caption) clickable. Pass
// `show-label: false` when the logo already spells out the name (e.g.
// Verilator's) and the caption would be redundant — the caption still
// reserves its layout space via `hide()` so every tile's logo stays at the
// same height regardless. Pass `label-gap` to override the default 4pt
// vertical gap between the caption and its logo.
#let project-tile(name, logo: none, link-url: none, accent-color: none, logo-height: 20pt, show-label: true, label-gap: 4pt) = align(center)[
  #{
    let caption = text(size: 8.5pt, weight: "medium", name)
    if link-url != none {
      caption = link(link-url)[#caption]
    }
    if show-label { caption } else { hide(caption) }
  }
  #v(label-gap)
  #{
    let logo-content = if logo != none {
      logo
    } else {
      text(size: 14pt, weight: "bold", fill: accent-color, name.first())
    }
    if link-url != none {
      logo-content = link(link-url)[#logo-content]
    }
    block(
      height: logo-height,
      width: 100%,
      align(center + horizon, logo-content),
    )
  }
]

// One project group: a row of logo+caption tiles over a shared, centered
// sub-header (small, gray, uppercase — matching skill-row's label style).
// `tiles` is an array of (name: ..., logo: ..., link: ..., show-label: ...)
// dictionaries (`logo`, `link`, and `show-label` optional, see
// `project-tile`).
// Pass `accent-color` (e.g.
// resolve-accent-color(metadata.layout.awesome_color)) to color monogram
// fallbacks the same as the rest of the CV. Pass `tile-gutter` to adjust the
// visible horizontal spacing between adjacent tile centers while keeping the
// tiles spread evenly across the group's full width. Pass `group-label-gap` to
// override the default 10pt vertical gap between the tiles and the group label.
// Pass `label-gap` to override the default 4pt vertical gap between each
// tile's logo and caption (see `project-tile`).
//
// This renders a single group only — to lay out several groups side by
// side (e.g. in a row, each with its own `tile-gutter`), compose multiple
// `project-group` calls yourself in a `table`/`grid`, same as any other
// content. Wrap that composition in `block(breakable: false, ...)` if you
// want the whole row to move together across a page break.
#let project-group(label, tiles, accent-color: none, secondary-color: rgb("#95A5A6"), tile-gutter: 0pt, group-label-gap: 10pt, label-gap: 4pt) = block(breakable: false, {
  // With equal `1fr` tracks, a raw table gutter changes adjacent tile-center
  // spacing by only `gutter / tiles.len()`. Scale the internal gutter so the
  // public `tile-gutter` value corresponds to the visible spacing adjustment.
  let table-gutter = tile-gutter * tiles.len()
  table(
    columns: (1fr,) * tiles.len(),
    column-gutter: table-gutter,
    inset: 0pt,
    stroke: none,
    align: center + bottom,
    ..tiles.map(t => project-tile(
      t.name,
      logo: t.at("logo", default: none),
      link-url: t.at("link", default: none),
      accent-color: accent-color,
      show-label: t.at("show-label", default: true),
      label-gap: label-gap,
    )),
  )
  v(group-label-gap)
  align(center, text(size: 9pt, weight: "medium", fill: secondary-color, tracking: 1pt, upper(label)))
})

// Several `project-group`s side by side, e.g. external contributions next
// to maintained projects. The whole row is kept on one page.
#let project-group-row(..groups, before-skip: 16pt, column-gutter: 24pt) = {
  v(before-skip)
  block(breakable: false, pad(
    // Inset horizontally so the row sits indented relative to the full-width
    // section header/rule above it, matching cv-entry.
    x: 20pt,
    table(
      columns: (1fr,) * groups.pos().len(),
      column-gutter: column-gutter,
      inset: 0pt,
      stroke: none,
      align: top,
      ..groups.pos(),
    ),
  ))
}
