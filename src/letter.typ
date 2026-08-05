// Imports
#import "../third_party/brilliant-cv/src/lib.typ": letter
#let metadata = toml("./profile_en/metadata.toml")


#show: letter.with(
  metadata,
  sender-address: "Your Address Here",
  recipient-name: "Company Name Here",
  recipient-address: "Company Address Here",
  date: datetime.today().display(),
  subject: "Subject: Hey!",
  signature: image("../fig/signature.png"),
)

Dear Hiring Manager,

I am writing to express my interest in the [Position] role at [Company]. [Replace this letter with your own content.]

Sincerely,
