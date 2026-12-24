// HTML renderings of the CV's building blocks, used when the CV is compiled
// with `typst compile --features html --format html` (components.typ picks
// between these and the paged versions). They take the same arguments as
// their paged counterparts and emit semantic markup with `cv-*` class names,
// for the stylesheet of the page that embeds the CV to lay out like the PDF.
//
// The PDF's own measurements travel with the markup, so the page can
// reproduce them: the accent and secondary colors and the layout lengths
// from metadata.toml, and every per-call skip, logo size and indent, are set
// as CSS custom properties in `style` attributes (`--before-skip`,
// `--logo-w`, ...). Lengths are written in units of `var(--cv-pt)`, which
// the stylesheet defines as the size of one PDF point on screen: `14pt`
// becomes `calc(14 * var(--cv-pt))`. Ratios stay percentages.
//
// Images are referenced by path rather than embedded, to keep the page
// light: an `image("…/fig/x.png")` is emitted as `<img src="BASE/fig/x.png">`,
// where BASE comes from `--input cv-asset-base=...` (default: empty, i.e.
// relative to the HTML file). Whoever serves the HTML also serves fig/ there.
// Contact icons are emitted as the Font Awesome characters the PDF shows,
// looked up in the same fontawesome package as the template's (keep the
// versions in step), in `<span class="cv-icon">` elements: the page draws
// them with the fonts in fonts/, as the PDF does.
//
// Nothing in this file may touch `html` outside a function body: the module
// is imported in paged builds too, where `html` doesn't exist.

#import "lib.typ": chip-target, parse-publication
#import "@preview/fontawesome:0.6.2": fa-icon-map-common, fa-icon-map-version

// Font Awesome icon names to their characters, for the version (7) whose
// fonts are in fonts/.
#let _fa-chars = fa-icon-map-common + fa-icon-map-version.at("7", default: (:))

#let asset-base = sys.inputs.at("cv-asset-base", default: "")

// ---------------------------------------------------------------------------
// Helpers

// Typst writes negative numbers with a Unicode minus, which CSS rejects.
#let _num(x) = str(calc.round(x, digits: 3)).replace("\u{2212}", "-")

// A Typst length, ratio or relative length as a CSS value, points in units
// of var(--cv-pt). A ratio is a fraction of `var(--cv-basis)`, which the
// stylesheet sets to the width the ratio is relative to (100% by default).
// none and auto give none.
#let _css-len(x) = {
  if x == none or x == auto { return none }
  let (ratio, length) = if type(x) == ratio { (x, 0pt) } else if type(x) == relative {
    (x.ratio, x.length)
  } else { (0%, x) }
  let terms = ()
  if ratio != 0% { terms.push(_num(float(ratio)) + " * var(--cv-basis, 100%)") }
  if length.abs != 0pt { terms.push(_num(length.abs.pt()) + " * var(--cv-pt)") }
  if length.em != 0 { terms.push(_num(length.em) + "em") }
  if terms.len() == 0 { "0px" } else { "calc(" + terms.join(" + ") + ")" }
}

// A `style` attribute value setting the given CSS custom properties, e.g.
// `_vars(before-skip: 4pt)`: lengths are converted with _css-len, strings
// passed on as they are, none values left out. none if nothing is set.
#let _vars(..props) = {
  let decls = props
    .named()
    .pairs()
    .filter(((k, v)) => v != none and v != auto)
    .map(((k, v)) => "--" + k + ": " + if type(v) == str { v } else { _css-len(v) })
  if decls.len() == 0 { none } else { decls.join("; ") }
}

#let _elem(tag, class: none, style: none, attrs: (:), body) = {
  let attrs = attrs
  if class != none { attrs.insert("class", class) }
  if style != none { attrs.insert("style", style) }
  html.elem(tag, attrs: attrs, body)
}

// Best-effort plain text of a content value, for alt and title attributes.
#let _plain(it) = {
  if it == none { "" } else if type(it) == str { it } else if it.has("text") {
    it.text
  } else if it.has("children") { it.children.map(_plain).join() } else if it.has("body") {
    _plain(it.body)
  } else if it.func() == [ ].func() { " " } else { "" }
}

#let _is-empty(it) = it == none or it == "" or it == [] or it == ()

#let _slug(s) = lower(_plain(s)).replace(regex("[^a-z0-9]+"), "-").trim("-")

// Map a path as written in an `image(...)` call (relative to whichever file
// made the call, e.g. "../../fig/logos/large/eth.png") to its served URL.
#let _asset-url(path) = {
  let i = path.position("fig/")
  assert.ne(i, none, message: "CV images must live under fig/: " + path)
  asset-base + path.slice(i)
}

#let _img(image-content, alt: "", class: none, lazy: true, style: none) = {
  let src = image-content.source
  // An image built from raw bytes has no path to point at: embed it instead.
  if type(src) != str { return image-content }
  let attrs = (src: _asset-url(src), alt: alt)
  if class != none { attrs.insert("class", class) }
  if style != none { attrs.insert("style", style) }
  if lazy { attrs.insert("loading", "lazy") }
  html.elem("img", attrs: attrs)
}

// The image in a logo argument, which may come with other content attached,
// such as hidden text for applicant-tracking systems (`ats-text[...] +
// image(...)`). none if there is no image.
#let _find-image(it) = {
  if type(it) != content { none } else if it.func() == image { it } else if it.has("children") {
    it.children.map(_find-image).find(c => c != none)
  } else if it.has("body") { _find-image(it.body) } else { none }
}

#let _link(url, body) = if url == none or url == "" { body } else {
  html.elem("a", attrs: (href: url), body)
}

// A length from metadata.toml's [layout], with the template's default.
#let _layout-length(metadata, key, default) = eval(metadata.layout.at(key, default: default))

// The template's named accent colors, as metadata.toml may give them.
#let _color-presets = (
  skyblue: "#0395DE",
  red: "#DC3522",
  nephritis: "#27AE60",
  concrete: "#95A5A6",
  darknight: "#131A28",
)
#let _color(value) = _color-presets.at(value, default: value)

// ---------------------------------------------------------------------------
// Document and header

// Human-readable names for the icon-only header entries.
#let _icon-labels = (
  "linkedin": "LinkedIn",
  "google-scholar": "Google Scholar",
  "github": "GitHub",
  "gitlab": "GitLab",
  "orcid": "ORCID",
  "researchgate": "ResearchGate",
  "x-twitter": "X",
  "mastodon": "Mastodon",
  "bluesky": "Bluesky",
)

// The Font Awesome icon the template shows for each built-in header entry.
#let _info-icons = (
  phone: "phone",
  email: "envelope",
  linkedin: "linkedin",
  homepage: "pager",
  github: "square-github",
  gitlab: "gitlab",
  orcid: "orcid",
  researchgate: "researchgate",
  location: "location-dot",
)

// The header's contact entries, in metadata order, with the same texts,
// icons and link targets as the paged header: dictionaries of text, url,
// icon (a Font Awesome name), image (a custom icon) and label (the name of
// an entry that shows no text).
#let _contact-entries(info, custom-icons) = {
  let entries = ()
  for (k, v) in info {
    if k == "linebreak" or v == none or v == "" { continue }
    if k.starts-with("custom-") {
      let icon = v.at("awesomeIcon", default: "")
      let image = _find-image(custom-icons.at(k, default: none))
      let text = v.at("text", default: "")
      if text == "" and icon == "" and image == none { continue }
      entries.push((
        text: text,
        url: v.at("link", default: none),
        icon: if image == none and icon != "" { icon },
        image: image,
        label: _icon-labels.at(icon, default: upper(k.at(7)) + k.slice(8)),
      ))
    } else {
      let url = if k == "email" { "mailto:" + v } else if k == "github" {
        "https://github.com/" + v
      } else if k == "gitlab" { "https://gitlab.com/" + v } else if k == "linkedin" {
        "https://www.linkedin.com/in/" + v
      } else if k == "orcid" { "https://orcid.org/" + v } else if k == "researchgate" {
        "https://www.researchgate.net/profile/" + v
      } else if k == "homepage" { "https://" + v } else if k == "phone" {
        "tel:" + v.replace(" ", "")
      }
      entries.push((text: v, url: url, icon: _info-icons.at(k, default: none), image: none, label: none))
    }
  }
  entries
}

#let _contact-entry(e) = {
  let icon = if e.image != none {
    _img(e.image, alt: if e.text == "" { e.label } else { "" }, class: "cv-contact-image", lazy: false)
  } else if e.icon != none {
    let char = _fa-chars.at(e.icon, default: none)
    if char != none { _elem("span", class: "cv-icon", attrs: ("aria-hidden": "true"), char) }
  }
  let body = [#icon#if e.text != "" { _elem("span", class: "cv-contact-text", e.text) }]
  if e.url == none or e.url == "" { body } else {
    let attrs = (href: e.url)
    if e.text == "" {
      attrs.insert("aria-label", e.label)
      attrs.insert("title", e.label)
    }
    html.elem("a", attrs: attrs, body)
  }
}

// The header quote, either a string or a list of segments (see
// metadata.toml): `{ text, color }` runs, with color = "accent" marking the
// highlighted phrases, and `{ break = "<length>" }` segments starting a new
// paragraph that much further down.
#let _quote(quote) = {
  if type(quote) != array { return _elem("p", class: "cv-quote", quote) }
  let paragraphs = ((extra: none, runs: ()),)
  for segment in quote {
    if "break" in segment {
      paragraphs.push((extra: eval(segment.at("break")), runs: ()))
    } else {
      let t = segment.at("text", default: "")
      let run = if segment.at("color", default: none) == "accent" { _elem("span", class: "cv-accent", t) } else { t }
      paragraphs.last().runs.push(run)
    }
  }
  for p in paragraphs {
    _elem("p", class: "cv-quote", style: _vars(extra: p.extra), p.runs.join())
  }
}

#let cv(metadata, doc, profile-photo: none, custom-icons: (:), ..rest) = {
  let p = metadata.personal
  let name = p.first_name + " " + p.last_name
  let layout = metadata.layout
  let show-photo = layout.header.at("display_profile_photo", default: true)
  let quote = metadata.at("header_quote", default: none)
  let style = _vars(
    cv-accent: _color(layout.at("awesome_color", default: "skyblue")),
    cv-secondary: _color(layout.at("secondary_color", default: "concrete")),
    cv-date-width: _layout-length(metadata, "date_width", "3.6cm"),
    cv-section-skip: _layout-length(metadata, "before_section_skip", "1pt"),
    cv-entry-skip: _layout-length(metadata, "before_entry_skip", "1pt"),
    cv-description-skip: _layout-length(metadata, "before_entry_description_skip", "1pt"),
  )
  _elem("article", class: "cv", style: style)[
    #_elem("header", class: "cv-header")[
      #_elem("div", class: "cv-header-text")[
        #_elem("h1", class: "cv-name")[#_elem("span", class: "cv-first-name", p.first_name) #_elem("span", class: "cv-last-name", p.last_name)]
        #_elem("ul", class: "cv-contact")[
          #for e in _contact-entries(p.info, custom-icons) { html.elem("li", _contact-entry(e)) }
        ]
        #if not _is-empty(quote) { _elem("div", class: "cv-quotes", _quote(quote)) }
      ]
      #if show-photo and profile-photo != none {
        _img(profile-photo, alt: "Portrait of " + name, class: "cv-photo", lazy: false)
      }
    ]
    #doc
  ]
}

#let cv-section(title, before-skip: none, ..rest) = _elem(
  "h2",
  class: "cv-section",
  style: _vars(before-skip: before-skip),
  attrs: (id: _slug(title)),
  _elem("span", class: "cv-section-title", title),
)

// ---------------------------------------------------------------------------
// Entries

// A description indented with pad(...) for the PDF: HTML export would drop
// the pad along with its content, so unwrap it and pass its left inset on.
#let _description(description) = {
  if _is-empty(description) { return none }
  let (body, pad-left) = if type(description) == content and description.func() == pad {
    (description.body, description.at("left", default: none))
  } else { (description, none) }
  _elem("div", class: "cv-entry-description", style: _vars(pad-left: pad-left), body)
}

#let _tags(tags) = if not _is-empty(tags) {
  _elem("ul", class: "cv-tags")[#for t in tags { html.elem("li", t) }]
}

#let _logo(logo, org) = {
  let logo = _find-image(logo)
  if logo != none { _img(logo, alt: _plain(org), class: "cv-entry-logo") }
}

// The template's wide-logo entry: logo, society, title and grade on one
// line, separated by bullets, the date on the right.
#let cv-entry-wide-logo(
  title: "",
  date: "",
  society: none,
  grade: none,
  description: "",
  logo: "",
  logo-width: 15%,
  logo-height: 12pt,
  before-skip: none,
  tags: (),
  org: none,
  ..rest,
) = {
  let org = if org == none { society } else { org }
  let logo = _logo(logo, org)
  let parts = ()
  if not _is-empty(society) { parts.push(_elem("span", class: "cv-entry-society", society)) }
  parts.push(_elem("span", class: "cv-entry-title", title))
  if not _is-empty(grade) { parts.push(_elem("span", class: "cv-entry-detail", grade)) }
  let sep = _elem("span", class: "cv-sep", attrs: ("aria-hidden": "true"), "•")
  // A bullet also separates the logo from the title when no society sits
  // between them.
  let lead = if logo != none and _is-empty(society) { sep }
  _elem("div", class: "cv-entry", style: _vars(before-skip: before-skip, logo-w: logo-width, logo-h: logo-height))[
    #_elem("div", class: "cv-entry-head")[
      #_elem("div", class: "cv-entry-lead")[
        #logo
        #_elem("p", class: "cv-entry-main")[#lead#parts.join(sep)]
      ]
      #_elem("p", class: "cv-entry-date", date)
    ]
    #_description(description)
    #_tags(tags)
  ]
}

// The template's regular entry: society and location over title and date
// (society first, as metadata.toml's display_entry_society_first sets).
#let cv-entry(
  title: "",
  society: "",
  date: "",
  location: "",
  description: "",
  logo: "",
  before-skip: none,
  tags: (),
  org: none,
  ..rest,
) = {
  let org = if org == none { society } else { org }
  _elem("div", class: "cv-entry cv-entry-full", style: _vars(before-skip: before-skip))[
    #_elem("div", class: "cv-entry-head")[
      #_elem("div", class: "cv-entry-lead")[
        #_logo(logo, org)
        #_elem("div", class: "cv-entry-rows")[
          #_elem("p", class: "cv-entry-society", society)
          #_elem("p", class: "cv-entry-title", title)
        ]
      ]
      #_elem("div", class: "cv-entry-rows cv-entry-right")[
        #_elem("p", class: "cv-entry-location", location)
        #_elem("p", class: "cv-entry-date cv-entry-date-small", date)
      ]
    ]
    #_description(description)
    #_tags(tags)
  ]
}

#let cv-honor(date: "", title: "", issuer: "", url: "", location: "", ..rest) = _elem("div", class: "cv-honor")[
  #_elem("p", class: "cv-honor-date", date)
  #_elem("p", class: "cv-honor-title")[#html.elem("strong", _link(url, title))#if not _is-empty(issuer) [, #issuer]]
  #_elem("p", class: "cv-honor-location", location)
]

// ---------------------------------------------------------------------------
// Publications

#let cv-publication-linked(
  bib-text,
  key,
  logo: none,
  logo-width: 4%,
  number: none,
  before-skip: none,
  font-size: none,
  ..rest,
) = {
  let (author, title, venue, year, url) = parse-publication(bib-text, key)
  let style = _vars(
    before-skip: before-skip,
    logo-w: if logo != none { logo-width },
    font-size: font-size,
  )
  _elem("div", class: "cv-pub", style: style)[
    #if logo != none { _img(logo, alt: venue, class: "cv-pub-logo") }
    #_elem("p", class: "cv-pub-text")[
      #if number != none { _elem("span", class: "cv-pub-number", "[" + str(number) + "]") }
      #author.
      #_elem("span", class: "cv-pub-title")[“#_link(url, title)”],
      in #html.elem("em", venue)#if year != none [, #year].
    ]
  ]
}

// ---------------------------------------------------------------------------
// Skills, numbers, projects, chips

#let skill-row(label, tags, before-skip: none, ..rest) = _elem(
  "div",
  class: "cv-skills",
  style: _vars(before-skip: before-skip),
)[
  #_elem("p", class: "cv-skills-label", label)
  #_elem("ul", class: "cv-tags")[#for t in tags { html.elem("li", t) }]
]

#let stat-tile-row(stats, before-skip: none, width: 100%, ..rest) = _elem(
  "ul",
  class: "cv-stats",
  style: _vars(before-skip: before-skip, width: width, n: str(stats.len())),
)[
  #for s in stats {
    html.elem("li")[
      #_elem("span", class: "cv-stat-value", s.value)
      #_elem("span", class: "cv-stat-label", s.label)
    ]
  }
]

#let project-group(
  label,
  tiles,
  tile-gutter: 0pt,
  group-label-gap: 10pt,
  label-gap: 4pt,
  ..rest,
) = _elem(
  "figure",
  class: "cv-project-group",
  style: _vars(n: str(tiles.len()), tile-gutter: tile-gutter, label-gap: label-gap, group-label-gap: group-label-gap),
)[
  #_elem("ul", class: "cv-projects")[
    #for t in tiles {
      let logo = t.at("logo", default: none)
      let show-label = t.at("show-label", default: true)
      // A hidden caption still takes its place, as in the PDF, so logos
      // line up.
      let caption = _elem(
        "span",
        class: if show-label { "cv-project-name" } else { "cv-project-name cv-hidden" },
        attrs: if show-label { (:) } else { ("aria-hidden": "true") },
        t.name,
      )
      let mark = if logo != none {
        _img(
          logo,
          alt: if show-label { "" } else { t.name },
          class: "cv-project-logo",
          style: _vars(logo-h: logo.at("height", default: none)),
        )
      } else {
        _elem("span", class: "cv-project-monogram", attrs: ("aria-hidden": "true"), t.name.first())
      }
      html.elem("li", _link(t.at("link", default: none))[#caption#_elem("span", class: "cv-project-mark", mark)])
    }
  ]
  #html.elem("figcaption", label)
]

#let project-group-row(..groups, before-skip: 16pt, column-gutter: 24pt) = _elem(
  "div",
  class: "cv-project-groups",
  style: _vars(before-skip: before-skip, gutter: column-gutter),
  groups.pos().join(),
)

#let chip(name, technology, year: "2025", url: none, slug: none, chip-size: 46pt, image-height: none, ..rest) = {
  let (slug, url) = chip-target(name, year: year, url: url, slug: slug)
  let size = if image-height == none { chip-size } else { image-height }
  _elem("a", class: "cv-chip", style: _vars(chip-size: size), attrs: (href: url))[
    #html.elem("img", attrs: (src: asset-base + "fig/chips/" + slug + ".png", alt: "The " + name + " chip", loading: "lazy"))
    #_elem("span", class: "cv-chip-label")[#_elem("span", class: "cv-chip-name", name) #_elem("span", class: "cv-chip-year", "(" + str(year) + ")")]
    #_elem("span", class: "cv-chip-tech", technology)
  ]
}

#let chip-row(..chips, before-skip: 8pt) = _elem("div", class: "cv-chips", style: _vars(before-skip: before-skip), chips.pos().join())
