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
