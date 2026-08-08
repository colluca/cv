// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": resolve-accent-color, skill-row

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)

#cv-section(
  "Expertise",
  before-skip: 14pt
)

#skill-row(
  "Hardware",
  ("SystemVerilog", "AXI", "DPI-C", "UVM"),
  accent-color: accent-color,
  before-skip: 8pt
)
#skill-row(
  "Architecture",
  ("RISC-V", "Superscalar Processors", "Vector Processors", "GPGPUs", "NoCs", "Collective Communication", "DSP Extensions"),
  accent-color: accent-color,
  before-skip: -4pt
)
#skill-row(
  "Workloads",
  ("LLMs", "Stencil Kernels", "CNNs/TCNs", "Monte Carlo", "PRNG", "Transcendental Functions"),
  accent-color: accent-color,
  before-skip: -4pt
)
#skill-row(
  "Software",
  ("C/C++", "RISC-V Assembly", "Linker Scripts", "C Runtime", "Python", "GNU Make", "LLVM", "Git", "Linux", "OpenMP", "MPI", "CUDA", "Docker", "LaTeX", "Typst", "Tcl"),
  accent-color: accent-color,
  before-skip: -4pt
)
#skill-row(
  "Tools",
  ("Questa", "Fusion Compiler", "Verilator", "VCS", "Vivado", "GitLab CI/CD", "GitHub Actions"),
  accent-color: accent-color,
  before-skip: -4pt
)
