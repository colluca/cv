// The CV's building blocks, for both output targets. Section files import
// from here, never from the template or lib.typ directly, so the same
// content compiles to the PDF (brilliant-cv + lib.typ) and, with
// `typst compile --features html --format html`, to semantic HTML
// (html.typ). Each component checks the target when it is laid out and
// forwards its arguments to the matching implementation.
//
// Components may take arguments only one target uses: `org` (the name of
// the institution behind an entry's logo, used as alt text on the web) is
// dropped before calling the paged version, and the HTML versions ignore
// purely visual arguments such as skips and sizes.

#import "../third_party/brilliant-cv/src/lib.typ" as template
#import "lib.typ" as paged
#import "html.typ" as web

// Plain data helpers, the same for both targets.
#import "lib.typ": format-thousands, resolve-accent-color, resolve-secondary-color

#let _without(args, ..keys) = {
  let named = args.named()
  for k in keys.pos() { let _ = named.remove(k, default: none) }
  arguments(..args.pos(), ..named)
}

#let _pick(paged-impl, html-impl, html-only: ()) = (..args) => context {
  if target() == "html" { html-impl(..args) } else { paged-impl(.._without(args, ..html-only)) }
}

#let cv = _pick(template.cv, web.cv)
#let cv-section = _pick(template.cv-section, web.cv-section)
#let cv-entry = _pick(template.cv-entry, web.cv-entry, html-only: ("org",))
#let cv-entry-wide-logo = _pick(template.cv-entry-wide-logo, web.cv-entry-wide-logo, html-only: ("org",))
#let cv-honor = _pick(template.cv-honor, web.cv-honor)
#let cv-publication-linked = _pick(paged.cv-publication-linked, web.cv-publication-linked)
#let skill-row = _pick(paged.skill-row, web.skill-row)
#let stat-tile-row = _pick(paged.stat-tile-row, web.stat-tile-row)
#let project-group = _pick(paged.project-group, web.project-group)
#let project-group-row = _pick(paged.project-group-row, web.project-group-row)
#let chip = _pick(paged.chip, web.chip)
#let chip-row = _pick(paged.chip-row, web.chip-row)

// Hidden text for applicant-tracking systems reading the PDF (see lib.typ).
// The web page has real text and alt attributes instead, so it is dropped.
#let ats-text = (..args) => context {
  if target() != "html" { paged.ats-text(..args) }
}
