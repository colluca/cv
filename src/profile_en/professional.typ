// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-entry, cv-entry-wide-logo, cv-section


#cv-section(
  "Professional Experience",
  before-skip: 8pt
)

#cv-entry-wide-logo(
  title: [PhD in Computer Engineering],
  logo: image("../../fig/logos/large/pulp.png"),
  date: [Oct. 2021 - Dec. 2026],
  before-skip: 0pt,
  logo-height: 24pt,
  logo-width: 60pt,
  grade: [Zurich, CH],
  description: pad(
    left: 10pt,
    list(
      [Full-stack research and development on programmable many-core processors, from core-level microarchitecture to system-level communication fabrics, with an emphasis on hardware-software co-design.],
      [Maintained several open-source projects; participated in several tapeouts; published and supervised 20 student theses.],
      [PhD Dissertation: _"Enhancing Many-Core Processors through Lightweight and Flexible Specializations"_.],
    ),
  ),
  // tags: ("Tags Example here", "Dataiku", "Snowflake", "SparkSQL"),
)

#cv-entry-wide-logo(
  title: [Graduate Hardware Engineer],
  logo: image("../../fig/logos/large/synthara.svg"),
  date: [Oct. 2020 - Oct. 2021],
  before-skip: 0pt,
  logo-height: 24pt,
  logo-width: 60pt,
  grade: [Zurich, CH],
  description: pad(
    left: 10pt,
    list(
      [Design and verification of a low-power CNN accelerator leveraging weight and activation sparsity, based on #link("https://arxiv.org/abs/1706.01406")[Nullhop].],
    )
  ),
  // tags: ("Tags Example here", "Dataiku", "Snowflake", "SparkSQL"),
)

#cv-entry-wide-logo(
  title: [Hardware Engineering Intern],
  logo: image("../../fig/logos/small/arm.svg"),
  date: [Sep. 2019 - Dec. 2019],
  logo-height: 22pt,
  logo-width: 8%,
  before-skip: 0pt,
  grade: [Cambridge, UK],
  description: pad(
    left: 10pt,
    list(
      [Demonstrate the integration of a custom hardware accelerator into the ARMv8-based "DesignStart FPGA on Cloud" system.],
    )
  ),
)
