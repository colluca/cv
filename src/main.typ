// Imports
#import "../third_party/brilliant-cv/src/lib.typ": cv
#let metadata = toml("./profile_en/metadata.toml")
#let importModules(modules) = {
  for module in modules {
    include {
      "profile_en/" + module + ".typ"
    }
  }
}


#show: cv.with(
  metadata,
  profile-photo: image("../fig/photo.png"),
  custom-icons: (
    "custom-nationality": box(
      width: 13pt,
      baseline: (shift: 1pt),
      image("../fig/logos/small/italy.svg", width: 100%)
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
