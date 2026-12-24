// HTML renderings of the CV's building blocks, used when the CV is compiled
// with `typst compile --features html --format html` (components.typ picks
// between these and the paged versions). They take the same arguments as
// their paged counterparts, ignore the purely visual ones (sizes, skips,
// colors), and emit plain semantic markup with `cv-*` class names. All
// styling is left to the stylesheet of the page that embeds the CV.
//
// Images are referenced by path rather than embedded, to keep the page
// light: an `image("…/fig/x.png")` is emitted as `<img src="BASE/fig/x.png">`,
// where BASE comes from `--input cv-asset-base=...` (default: empty, i.e.
// relative to the HTML file). Whoever serves the HTML also serves fig/ there.
//
// Nothing in this file may touch `html` outside a function body: the module
// is imported in paged builds too, where `html` doesn't exist.

#import "lib.typ": chip-target, parse-publication

#let asset-base = sys.inputs.at("cv-asset-base", default: "")

#let _elem(tag, class: none, attrs: (:), body) = {
  let attrs = attrs
  if class != none { attrs.insert("class", class) }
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
  } else { none }
}

#let _link(url, body) = if url == none or url == "" { body } else {
  html.elem("a", attrs: (href: url), body)
}

// ---------------------------------------------------------------------------
// Document and header

// Human-readable names for the icon-only custom header entries.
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

// The header's contact entries as (label, url) pairs, in metadata order,
// with the same link targets as the paged header.
#let _contact-entries(info) = {
  let entries = ()
  for (k, v) in info {
    if k == "linebreak" or v == none or v == "" { continue }
    if k.starts-with("custom-") {
      let text = v.at("text", default: "")
      // Icon-only entries that link nowhere, like the nationality flag, say
      // nothing as text.
      if text == "" and v.at("link", default: "") in ("", none) { continue }
      let icon = v.at("awesomeIcon", default: "")
      let label = if text != "" { text } else { _icon-labels.at(icon, default: k.slice(7)) }
      entries.push((label, v.at("link", default: none)))
    } else if k == "email" { entries.push((v, "mailto:" + v)) } else if k == "github" {
      entries.push(("GitHub", "https://github.com/" + v))
    } else if k == "gitlab" { entries.push(("GitLab", "https://gitlab.com/" + v)) } else if k == "linkedin" {
      entries.push(("LinkedIn", "https://www.linkedin.com/in/" + v))
    } else if k == "orcid" { entries.push(("ORCID", "https://orcid.org/" + v)) } else if k == "researchgate" {
      entries.push(("ResearchGate", "https://www.researchgate.net/profile/" + v))
    } else if k == "homepage" { entries.push((v, "https://" + v)) } else if k == "phone" {
      entries.push((v, "tel:" + v.replace(" ", "")))
    } else { entries.push((v, none)) }
  }
  entries
}

// The header quote, either a string or a list of segments (see
// metadata.toml): `{ text, color }` runs, with color = "accent" marking the
// highlighted phrases, and `{ break }` segments starting a new line.
#let _quote(quote) = {
  if type(quote) != array { return quote }
  for segment in quote {
    if "break" in segment { html.elem("br") } else {
      let t = segment.at("text", default: "")
      if segment.at("color", default: none) == "accent" { _elem("span", class: "cv-quote-accent", t) } else { t }
    }
  }
}

#let cv(metadata, doc, profile-photo: none, ..rest) = {
  let p = metadata.personal
  let name = p.first_name + " " + p.last_name
  let show-photo = metadata.layout.header.at("display_profile_photo", default: true)
  _elem("article", class: "cv")[
    #_elem("header", class: "cv-header")[
      #_elem("div", class: "cv-header-text")[
        #_elem("h1", class: "cv-name")[#p.first_name #html.elem("strong")[#p.last_name]]
        #if not _is-empty(metadata.at("header_quote", default: none)) {
          _elem("p", class: "cv-quote", _quote(metadata.header_quote))
        }
        #_elem("ul", class: "cv-contact")[
          #for (label, url) in _contact-entries(p.info) {
            html.elem("li", _link(url, label))
          }
        ]
      ]
      #if show-photo and profile-photo != none {
        _img(profile-photo, alt: "Portrait of " + name, class: "cv-photo", lazy: false)
      }
    ]
    #doc
  ]
}

#let cv-section(title, ..rest) = _elem("h2", class: "cv-section", attrs: (id: _slug(title)), title)

// ---------------------------------------------------------------------------
// Entries

// `org` names the institution shown by `logo`; it becomes the logo's alt
// text, or is shown as text when there is no logo. `logo-scale` carries a
// per-entry logo size tweak over to the stylesheet, as `--logo-scale`.
#let _entry(title, date, org: none, logo: "", logo-scale: none, society: none, details: (), description: "", tags: ()) = {
  _elem("div", class: "cv-entry")[
    #_elem("div", class: "cv-entry-org")[
      #let logo = _find-image(logo)
      #if logo != none {
        let style = if logo-scale != none { "--logo-scale: " + str(calc.round(logo-scale, digits: 3)) }
        _img(logo, alt: _plain(org), class: "cv-entry-logo", style: style)
      } else if not _is-empty(org) { org }
    ]
    #_elem("div", class: "cv-entry-main")[
      #if not _is-empty(society) { _elem("span", class: "cv-entry-society", society) }
      #_elem("span", class: "cv-entry-title", title)
      #for d in details.filter(d => not _is-empty(d)) { _elem("span", class: "cv-entry-detail", d) }
    ]
    #_elem("div", class: "cv-entry-date", date)
    // A description indented with pad(...) for the PDF: HTML export would
    // drop the pad along with its content, so keep only the content.
    #let description = if type(description) == content and description.func() == pad { description.body } else { description }
    #if not _is-empty(description) { _elem("div", class: "cv-entry-description", description) }
    #if not _is-empty(tags) {
      _elem("ul", class: "cv-tags")[#for t in tags { html.elem("li", t) }]
    }
  ]
}

#let cv-entry(
  title: "",
  society: "",
  date: "",
  location: "",
  description: "",
  logo: "",
  tags: (),
  org: none,
  ..rest,
) = _entry(
  title,
  date,
  org: if org == none { society } else { org },
  logo: logo,
  society: society,
  details: (location,),
  description: description,
  tags: tags,
)

#let cv-entry-wide-logo(
  title: "",
  date: "",
  society: none,
  grade: none,
  description: "",
  logo: "",
  logo-width: 15%,
  tags: (),
  org: none,
  ..rest,
) = _entry(
  title,
  date,
  org: if org == none { society } else { org },
  logo: logo,
  // Relative to the template's default width, which the stylesheet's logo
  // box corresponds to. Absolute widths (e.g. 60pt) are tuned for the PDF
  // and left to the stylesheet.
  logo-scale: if type(logo-width) == ratio and logo-width != 15% { logo-width / 15% },
  society: society,
  details: (grade,),
  description: description,
  tags: tags,
)

#let cv-honor(date: "", title: "", issuer: "", url: "", location: "", ..rest) = _elem("div", class: "cv-entry")[
  #_elem("div", class: "cv-entry-main")[
    #_elem("span", class: "cv-entry-title", _link(url, title))
    #for d in (issuer, location).filter(d => not _is-empty(d)) { _elem("span", class: "cv-entry-detail", d) }
  ]
  #_elem("div", class: "cv-entry-date", date)
]

// ---------------------------------------------------------------------------
// Publications

#let cv-publication-linked(bib-text, key, logo: none, number: none, ..rest) = {
  let (author, title, venue, year, url) = parse-publication(bib-text, key)
  _elem("div", class: "cv-pub")[
    #if number != none { _elem("span", class: "cv-pub-number", "[" + str(number) + "]") }
    #if logo != none { _img(logo, alt: venue, class: "cv-pub-logo") }
    #_elem("p", class: "cv-pub-text")[
      #_elem("span", class: "cv-pub-authors", author + ".")
      #_elem("span", class: "cv-pub-title")[“#_link(url, title)”,]
      in #html.elem("em", venue)#if year != none [, #year].
    ]
  ]
}

// ---------------------------------------------------------------------------
// Skills, numbers, projects, chips

#let skill-row(label, tags, ..rest) = _elem("div", class: "cv-skills")[
  #_elem("span", class: "cv-skills-label", label)
  #_elem("ul", class: "cv-tags")[#for t in tags { html.elem("li", t) }]
]

#let stat-tile-row(stats, ..rest) = _elem("ul", class: "cv-stats")[
  #for s in stats {
    html.elem("li")[
      #_elem("span", class: "cv-stat-value", s.value)
      #_elem("span", class: "cv-stat-label", s.label)
    ]
  }
]

#let project-group(label, tiles, ..rest) = _elem("figure", class: "cv-project-group")[
  #_elem("ul", class: "cv-projects")[
    #for t in tiles {
      let logo = t.at("logo", default: none)
      let mark = if logo != none {
        _img(logo, alt: if t.at("show-label", default: true) { "" } else { t.name }, class: "cv-project-logo")
      } else {
        _elem("span", class: "cv-project-monogram", attrs: ("aria-hidden": "true"), t.name.first())
      }
      let caption = if t.at("show-label", default: true) { _elem("span", class: "cv-project-name", t.name) }
      html.elem("li", _link(t.at("link", default: none))[#mark#caption])
    }
  ]
  #html.elem("figcaption", label)
]

#let project-group-row(..groups) = _elem("div", class: "cv-project-groups", groups.pos().join())

#let chip(name, technology, year: "2025", url: none, slug: none, ..rest) = {
  let (slug, url) = chip-target(name, year: year, url: url, slug: slug)
  _elem("a", class: "cv-chip", attrs: (href: url))[
    #html.elem("img", attrs: (src: asset-base + "fig/chips/" + slug + ".png", alt: "The " + name + " chip", loading: "lazy"))
    #_elem("span", class: "cv-chip-name", name)
    #_elem("span", class: "cv-chip-year", "(" + str(year) + ")")
    #_elem("span", class: "cv-chip-tech", technology)
  ]
}

#let chip-row(..chips) = _elem("div", class: "cv-chips", chips.pos().join())
