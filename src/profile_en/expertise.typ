// Imports
#import "../../third_party/brilliant-cv/src/lib.typ": cv-section
#import "../lib.typ": resolve-accent-color, resolve-secondary-color, skill-row

#let metadata = toml("./metadata.toml")
#let accent-color = resolve-accent-color(metadata.layout.awesome_color)
#let secondary-color-value = if "secondary_color" in metadata.layout { metadata.layout.secondary_color } else { "#95A5A6" }
#let secondary-color = resolve-secondary-color(secondary-color-value)

#cv-section(
  "Expertise",
  before-skip: 14pt
)

#skill-row(
  "Hardware",
  ("SystemVerilog", "AXI", "DPI-C", "UVM"),
  accent-color: accent-color,
  secondary-color: secondary-color,
  before-skip: 8pt
)
#skill-row(
  "Architecture",
  ("RISC-V", "Superscalar Processors", "Vector Processors", "GPGPUs", "NoCs", "Collective Communication", "DSP Extensions"),
  accent-color: accent-color,
  secondary-color: secondary-color,
  before-skip: -2pt
)
#skill-row(
  "Workloads",
  ("LLMs", "Stencil Kernels", "CNNs/TCNs", "Monte Carlo", "PRNG", "Transcendental Functions"),
  accent-color: accent-color,
  secondary-color: secondary-color,
  before-skip: -2pt
)
#skill-row(
  "Software",
  ("C/C++", "RISC-V Assembly", "Linker Scripts", "C Runtime", "Python", "GNU Make", "LLVM", "Git", "Linux", "OpenMP", "MPI", "CUDA", "Docker", "LaTeX", "Typst", "Tcl"),
  accent-color: accent-color,
  secondary-color: secondary-color,
  before-skip: -2pt
)
#skill-row(
  "Tools",
  ("Questa", "Fusion Compiler", "Verilator", "VCS", "Vivado", "GitLab CI/CD", "GitHub Actions"),
  accent-color: accent-color,
  secondary-color: secondary-color,
  before-skip: -2pt
)
