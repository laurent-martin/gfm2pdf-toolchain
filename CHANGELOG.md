# Changelog

## 1.2.0.pre

Released: [Place date of release here]

### New

### Changed

### Fixed

## 1.1.0

Released: 2026-12-09

### New

- Gem `gfm2pdf` (`gem install gfm2pdf`, or with Bundler: `gem 'gfm2pdf', '~> 1.1'`): the Ruby library, the command
  `gfm2pdf`, and the files it uses (`pandoc.mak`, `drawio.mak`, `common/`, `html/`, `latex/`, `typst/`). In a
  `Makefile`: `GFM2PDF_HOME ?= $(shell gfm2pdf home)`, a clone in the env var `GFM2PDF_HOME` still works. Built by
  the release (`rake gem:build`) and attached to the GitHub release, published on rubygems.org by the release
  workflow (trusted publisher), or with `rake gem:push[<version>]`.
- Library `lib/gfm2pdf.rb` (`require 'gfm2pdf'`, module `Gfm2Pdf`), which also loads `lib/gfm2pdf/drawio.rb`
  (`require 'gfm2pdf/drawio'`, module `Gfm2Pdf::Drawio`). `lib/pandoc.rb` and `lib/drawio.rb` still work, see
  Deprecated.
- Command `gfm2pdf` (`exe/gfm2pdf`): the commands of `lib/pandoc.rb`, and `drawio list|export` of `lib/drawio.rb`.
  `pandoc.mak` and `drawio.mak` use it, a `Makefile` that includes them does not change.
- Command `home` of `gfm2pdf`: the folder of the toolchain, the one of the gem or of the clone.
- Command `themes [<folder>...]` of `gfm2pdf`, `Gfm2Pdf.themes(paths)`: the themes found in folders (default: the
  current directory), with their folder, files and outputs (`latex`, `typst`, `html`). A theme is a folder with at
  least one of the files of a theme (`Gfm2Pdf.theme?`).
- Ruby API, for tools that use the toolchain without `make` (README.md, section Ruby API):
  - `Gfm2Pdf.markdown_to_pdf` and `Gfm2Pdf.markdown_to_html` return a summary: output, engine (PDF), theme folder,
    mode, duration;
  - `Gfm2Pdf.uptodate?(md, output, theme:)`: same rule as `make`;
  - `Gfm2Pdf.find_theme(name, paths)`: the folder of a theme by name, the first `<path>/<name>` that is a theme, for
    tools that select a theme by name, e.g. a plugin; the error lists the folders searched;
  - `Gfm2Pdf.mmdc=` (Mermaid CLI command) and `Gfm2Pdf.log=` (a `Logger`): settings without env vars;
  - `Gfm2Pdf::Drawio`: `tabs`, `images`, `export` (`false` if the image is up to date), `uptodate?(file, image)`,
    `executable=`.
- Env var `GFM2PDF_DRAWIO`: draw.io desktop executable.
- Figures: a warning when the numbers of the captions are not 1, 2, 3... in the order of the document (gap,
  duplicate, wrong order), e.g. after a figure is added.
- Figures: a mention `Figure <number>` in the text is a link to the figure, with a warning if no figure has this
  number.
- Command `renumber-figures <input.md>`: renumbers the figure captions 1, 2, 3... in the Markdown file, and the
  mentions `Figure <number>` with them. To add a figure, give it a number not used yet, e.g. `Figure 0`. It changes
  nothing if a mention it cannot renumber would then refer to another figure, e.g. a caption `Figure 2` of code: name
  it `Listing 2`.
- Env var or `make` variable `GFM2PDF_MODE`: `build` (default), `check` (a warning is an error, internal links are
  checked, no output on failure: for CI) or `fix` (renumber the figures of the Markdown files, then build). With
  `make`, `check` and `fix` also generate the documents that are up to date. With LaTeX, the warning of `pandoc` for
  an SVG image when `rsvg-convert` is not installed is not an error in mode `check`: `inkscape` converts the image.
- Mermaid diagrams (fenced code block `mermaid`, shown as diagrams by GitHub) in PDF (LaTeX and Typst) and HTML: they are
  rendered with Mermaid CLI (`mmdc`, or env var `GFM2PDF_MMDC`) as vector PDF or SVG images. A manual caption
  `Figure <number>` after a diagram is a figure caption, also for `renumber-figures`. If `mmdc` has no browser (Homebrew
  formula), an installed Chrome, Chromium, Edge or Brave is used.
- Themes: a background for the last page, other than the one of the cover (`\gfmlastbackground`, `last-background`),
  and the text of the cover page, e.g. left aligned (`\maketitle`, `cover-text`).
- PDF with Typst: PowerShell code blocks (` ```powershell `, `ps1`, `pwsh`) are highlighted, as with LaTeX: Typst
  has no PowerShell syntax, `typst/syntaxes/powershell.sublime-syntax` gives one.
- Code blocks ` ```shell ` are highlighted as Bash, as on GitHub, in PDF (LaTeX and Typst) and HTML.
- PDF with Typst: a code block of up to 20 lines is not split across two pages, so that a command copied from the
  PDF does not include the page break.

### Deprecated

Kept for compatibility with 1.0, to be removed in a next major version:

- `lib/pandoc.rb`: use `lib/gfm2pdf.rb`. Migration: `require File.join(GFM2PDF_HOME, 'lib', 'pandoc')` becomes
  `require 'gfm2pdf'` (gem) or `require File.join(GFM2PDF_HOME, 'lib', 'gfm2pdf')` (clone); `require 'pandoc'`
  becomes `require 'gfm2pdf'`.
- `lib/drawio.rb` and its functions: use `Gfm2Pdf::Drawio` (`require 'gfm2pdf/drawio'`), which raises errors instead
  of exiting. Migration: `tab_names(file)` becomes `Gfm2Pdf::Drawio.tabs(file)`, `export_tab(file, image, *options)`
  becomes `Gfm2Pdf::Drawio.export(file, image, options, force: true)`, `drawio_path` becomes
  `Gfm2Pdf::Drawio.executable`, `list_images(file, format)` becomes `puts(Gfm2Pdf::Drawio.images(file, format))`.
- Scripts: `ruby $GFM2PDF_HOME/lib/pandoc.rb <command>` becomes `gfm2pdf <command>` (gem) or
  `ruby $GFM2PDF_HOME/exe/gfm2pdf <command>` (clone), `ruby $GFM2PDF_HOME/lib/drawio.rb list|export` becomes
  `gfm2pdf drawio list|export`.

### Changed

- Figures: one caption, the manual caption (paragraph `Figure <number> ...` just after the image, as shown by GitHub)
  if any, else the alt text: the manual caption is no longer duplicated. PDF engines no longer add a label
  `Figure 1.1:` to captions.

### Fixed

- draw.io: an image that draw.io desktop does not write is an error with the output of draw.io, e.g. for an empty
  tab draw.io exits 0 with `Error: Export failed`: the image is removed before the export, so an older one is not
  taken for the new one. `export_tab` of `lib/drawio.rb` does the same, unlike 1.0.
- PDF: remote images (`![alt](https://...)`) are downloaded, Typst has no network access.
- PDF with LaTeX: characters missing in the main fonts and in the emoji font, e.g. `●`, are shown with DejaVu Sans,
  or DejaVu Sans Mono in code (TeX Live), instead of being dropped.
- A Markdown file with non-ASCII characters is converted when the locale is not UTF-8 (`LANG` not set, `LC_ALL=C`:
  cron, containers), instead of the error `invalid byte sequence in US-ASCII`: Markdown files, their options and the
  output of the tools are read as UTF-8, whatever the locale. A Markdown file that is not UTF-8 is an error that
  tells it.

## 1.0.0

Released: 2026-10-27

Initial version.

### New

- Conversion of a GitHub-flavored Markdown file to a PDF report, with a cover page, a table of contents, numbered
  chapters and a last page, or to HTML: `lib/pandoc.rb`, `make` rules in `pandoc.mak`.
- PDF engines: LuaLaTeX (default) or Typst, selected with `GFM2PDF_ENGINE`.
- GitHub alerts (`> [!NOTE]`, `> [!TIP]`, `> [!IMPORTANT]`, `> [!WARNING]`, `> [!CAUTION]`) rendered as colored boxes.
- Tables: line breaks with `<br/>` in cells, column widths from the content.
- Code: inline code breaks only after separators, long lines in code blocks are wrapped and marked with `↪`.
- Images: HTML `<img>` tags, SVG, and in PDF documents the PDF next to an SVG image.
- draw.io diagrams: export of each tab to SVG and PDF, `drawio.mak` and `lib/drawio.rb`.
- Options of a document: `pandoc` defaults in a comment `<!-- gfm2pdf` of the Markdown file, or in the file
  `<name>.gfm2pdf.yaml` next to it, in sections: `common`, `pdf`, `html`, `latex`, `typst`.
- Themes: background of the cover and last pages, fonts, any `pandoc` option, selected with `GFM2PDF_THEME`.
- Check of the internal links, on GitHub and in the PDF: `pandoc.rb check-anchors`.
- Versions: file `VERSION`, tags `vX.Y.Z`, release with `rake release:run` or the GitHub Actions workflow
  **Release**. A project checks the version it uses with `GFM2PDF_VERSION_REQUIRED`, `Gfm2Pdf.check_version` or
  `pandoc.rb version <requirement>`.
- Tests: `rake test`.
