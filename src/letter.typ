// Imports
#import "@preview/brilliant-cv:2.0.1": letter
#let metadata = toml("./metadata.toml")


#show: letter.with(
  metadata,
  myAddress: "Your Address Here",
  recipientName: "Company Name Here",
  recipientAddress: "Company Address Here",
  date: datetime.today().display(),
  subject: "Subject: Hey!",
  signature: image("../fig/signature.png"),
)

Dear Hiring Manager,

I am writing to express my interest in the [Position] role at [Company]. [Replace this letter with your own content.]

Sincerely,
