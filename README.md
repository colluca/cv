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
- `src/letter.typ` — cover letter entry point
- `src/profile_en/metadata.toml` — personal info, layout and text settings
- `src/profile_en/` — CV sections (education, professional, projects,
  certificates, publications, skills)
- `src/publications.bib` — bibliography for the publications section
- `fig/` — photo, signature and company/institution logos
- `fonts/` — vendored Font Awesome 7 fonts (required by the template's icons;
  the Makefile passes `--font-path fonts` to `typst` so this works without
  installing system fonts). Roboto and Source Sans 3 (the two other fonts the
  template needs) are expected to be installed system-wide.
- `third_party/brilliant-cv/` — git submodule, the forked template package
- `build/` — compiled PDFs (generated, not tracked)

## Usage

First clone with submodules (or run `git submodule update --init` after a
plain clone):
```bash
git clone --recurse-submodules <this-repo>
```

Build the CV:
```bash
make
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
