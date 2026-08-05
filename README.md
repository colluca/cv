# CV

Curriculum vitae built with [Typst](https://typst.app) using the
[brilliant-cv](https://typst.app/universe/package/brilliant-cv/) package.

## Structure

- `src/main.typ` — CV entry point
- `src/letter.typ` — cover letter entry point
- `src/metadata.toml` — personal info, layout and language settings
- `src/modules_en/` — CV sections (education, professional, projects,
  certificates, publications, skills)
- `src/publications.bib` — bibliography for the publications section
- `fig/` — photo, signature and company/institution logos
- `build/` — compiled PDFs (generated, not tracked)

## Usage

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

Edit `src/metadata.toml` for personal info and layout options, and the files
under `src/modules_en/` for the actual CV content. Replace the images in
`fig/` (`avatar.png`, `signature.png`, `logos/`) with your own.
