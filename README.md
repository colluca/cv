# CV

Curriculum vitae built with [Typst](https://typst.app) using
[brilliant-cv](https://typst.app/universe/package/brilliant-cv/) (v4 API),
via a git submodule pointing at
[colluca/brilliant-CV](https://github.com/colluca/brilliant-CV) — a fork of
the upstream [yunanwg/brilliant-CV](https://github.com/yunanwg/brilliant-CV)
carrying an unmerged fix (see
[colluca/brilliant-CV#fix/link-custom-icon-header](https://github.com/colluca/brilliant-CV/tree/fix/link-custom-icon-header),
upstream PR [yunanwg/brilliant-CV#236](https://github.com/yunanwg/brilliant-CV/pull/236))
that makes icon-only custom header entries (e.g. a bare LinkedIn badge)
clickable.

## Structure

- `src/main.typ` — CV entry point
- `src/components.typ` — the building blocks section files import (entries,
  sections, publication lines, skill rows, chip tiles, ...). Each one renders
  through the template and `src/lib.typ` for the PDF, or through
  `src/html.typ` for the HTML version
- `src/lib.typ` — custom components and helpers for the PDF layout
- `src/html.typ` — HTML renderings of the same components: plain semantic
  markup with `cv-*` classes, no styling
- `src/letter.typ` — cover letter entry point
- `src/profile_en/metadata.toml` — personal info, layout and text settings
- `src/profile_en/` — CV sections (education, professional, projects,
  certificates, publications, skills)
- `src/publications.bib` — bibliography for the publications section
- `fig/` — photo, signature and company/institution logos
- `fonts/` — vendored fonts, so the build doesn't depend on system-installed
  fonts (the Makefile passes `--font-path fonts` to `typst`):
  - Font Awesome 7, for the template's icons
  - [Roboto](https://github.com/googlefonts/roboto-3-classic) v3.016 (header
    font) and [Source Sans 3](https://github.com/adobe-fonts/source-sans)
    3.052R (body font): static Light, Regular, Medium and Bold weights with
    their italics, under the SIL Open Font License 1.1 (`*-OFL.txt`)
  - [Carlito](https://github.com/googlefonts/carlito) Regular 1.104, for text
    in SVG figures, under the same license. Browsers can't use it from here:
    an SVG with text also needs its font embedded (see
    `fig/logos/large/synthara.svg`)
- `third_party/brilliant-cv/` — git submodule, the forked template package
- `scripts/github_contributions.py` — fetches open-source contribution stats
  from the GitHub API into `src/profile_en/open_source_stats.json`
  (generated, but tracked, so builds don't need the GitHub API)
- `pyproject.toml`, `uv.lock` — Python dependencies of the scripts, managed
  with [uv](https://docs.astral.sh/uv/)
- `build/` — compiled PDFs (generated, not tracked)

## Usage

Requirements: [Typst](https://typst.app) and [uv](https://docs.astral.sh/uv/)
(e.g. `brew install typst uv`). uv creates the Python environment for the
scripts automatically on first use; to set it up ahead of time, run
`uv sync`.

First clone with submodules (or run `git submodule update --init` after a
plain clone):
```bash
git clone --recurse-submodules <this-repo>
```

Build the CV:
```bash
make
```

The GitHub stats are committed in `src/profile_en/open_source_stats.json`, so
building doesn't touch the GitHub API. To refresh them, delete that file, run
`make stats` with `GITHUB_TOKEN` set, and commit the result:
```bash
export GITHUB_TOKEN=ghp_xxx
rm src/profile_en/open_source_stats.json
make stats
```

Build the HTML version (`build/cv.html`, unstyled; the website styles it):
```bash
make html
```

Build the cover letter:
```bash
make letter
```

Live-rebuild on changes:
```bash
make watch
```

Clean build artifacts:
```bash
make clean
```

## HTML output

The same sources also compile to HTML with Typst's (still experimental) HTML
export. For that to work, section files must use components from
`src/components.typ` rather than raw layout (`pad`, `v`, `place`, layout
tables, ...), which HTML export silently drops together with their content.
When a section needs new layout, add a component with a paged version in
`src/lib.typ` and an HTML version in `src/html.typ`, and register it in
`src/components.typ`. Components can take an `org:` argument naming the
institution behind a logo; the PDF ignores it, the HTML uses it as alt text.

## Customizing

Edit `src/profile_en/metadata.toml` for personal info and layout options, and
the files under `src/profile_en/` for the actual CV content. Replace the
images in `fig/` (`photo.png`, `signature.png`, `logos/`) with your own.

## Updating the template

When upstream merges [PR #236](https://github.com/yunanwg/brilliant-CV/pull/236)
(or ships a newer release you want), you can switch `third_party/brilliant-cv`
back to tracking upstream directly:
```bash
cd third_party/brilliant-cv
git remote set-url origin https://github.com/yunanwg/brilliant-CV.git
git fetch origin
git checkout <tag-or-branch>
cd ../..
git add third_party/brilliant-cv
```
