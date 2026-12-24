// Imports
#import "../components.typ": ats-text, cv-entry-wide-logo, cv-section


#cv-section(
  "Professional Experience",
  before-skip: 8pt
)

#cv-entry-wide-logo(
  title: [Doctoral Researcher in Computer Engineering],
  logo: ats-text[ETH Zurich] + image("../../fig/logos/large/pulp.png"),
  org: [PULP Platform, ETH Zurich],
  date: [Oct. 2021 - Feb. 2027],
  before-skip: 0pt,
  logo-height: 24pt,
  logo-width: 60pt,
  grade: [Zurich, CH],
  description: pad(
    left: 10pt,
    list(
      [Architecture research, RTL design, verification, physical implementation, bare-metal programming and PPA evaluation of programmable heterogeneous manycore SoCs, from core-level microarchitecture to system-level communication fabrics and host-device synchronization, with an emphasis on hardware-software co-design.],
      [Maintained several open-source projects; participated in several tapeouts; proposed and supervised 20 student theses.],
      [PhD Dissertation: _"Enhancing Manycore Processors through Lightweight and Flexible Specializations"_.],
    ),
  ),
  // tags: ("Tags Example here", "Dataiku", "Snowflake", "SparkSQL"),
)

#cv-entry-wide-logo(
  title: [Graduate Hardware Engineer],
  logo: image("../../fig/logos/large/synthara.svg"),
  org: [Synthara],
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
  logo: ats-text[Arm] + image("../../fig/logos/small/arm.svg"),
  org: [Arm],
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
