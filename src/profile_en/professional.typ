// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-entry, cv-entry-wide-logo, cv-section


#cv-section(
  "Professional Experience",
  before-skip: 8pt
)

#cv-entry-wide-logo(
  title: [Graduate Hardware Engineer],
  logo: image("../../fig/logos/large/synthara.svg"),
  date: [2021 - 2020],
  before-skip: 4pt,
  logo-height: 20pt,
  grade: [Zurich, CH],
  // description: list(
  //   [Lead a team of data scientists and analysts to develop and implement data-driven strategies, develop predictive models and algorithms to support decision-making across the organization],
  //   [Collaborate with executive leadership to identify business opportunities and drive growth, implement best practices for data governance, quality, and security],
  // ),
  // tags: ("Tags Example here", "Dataiku", "Snowflake", "SparkSQL"),
)

#cv-entry-wide-logo(
  title: [Hardware Engineering Intern],
  logo: image("../../fig/logos/small/arm.svg"),
  date: [Dec. 2019 - Sept. 2019],
  logo-height: 20pt,
  logo-width: 8%,
  before-skip: -8pt,
  grade: [Cambridge, UK],
  // description: list(
  //   [Analyze large datasets using SQL and Python, collaborate with cross-functional teams to identify business insights],
  //   [Create data visualizations and dashboards using Tableau, develop and maintain data pipelines using AWS],
  // ),
)
