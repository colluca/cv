// Imports
#import "../third_party/brilliant-cv/src/lib.typ": cv
#import "lib.typ": ats-text
#let metadata = toml("./profile_en/metadata.toml")
#let info = metadata.personal.info
#let importModules(modules) = {
  for module in modules {
    include {
      "profile_en/" + module + ".typ"
    }
  }
}


#show: cv.with(
  metadata,
  profile-photo: image("../fig/photo.jpg"),
  custom-icons: (
    // The LinkedIn, Scholar and nationality entries are icon-only, so spell
    // them out as hidden text for applicant-tracking systems, attached to
    // the last icon on the row (see ats-text in lib.typ).
    "custom-nationality": box(
      width: 13pt,
      baseline: (shift: 1pt),
      image("../fig/logos/small/italy.svg", width: 100%)
        + ats-text(size: 3pt, width: 180pt)[
          LinkedIn: #info.at("custom-linkedin").link |
          Google Scholar: #info.at("custom-scholar").link |
          Nationality: Italian
        ],
    ),
  ),
)
#importModules((
  "education",
  "professional",
  // "projects",
  // "certificates",
  "selected-publications",
  "expertise",
  "open-source",
  "tapeouts",
  "additional-publications",
))
