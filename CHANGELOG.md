# Changelog

## 2.0.0.pre

Released: [Place date of release here]

### Breaking changes

- Files: `lib/pandoc.rb` becomes `lib/gfm2pdf.rb` (module `Gfm2Pdf`), `lib/drawio.rb` becomes
  `lib/gfm2pdf/drawio.rb` (module `Gfm2Pdf::Drawio`), without their command line: the scripts are replaced by the
  command `exe/gfm2pdf`, with the same commands, arguments and exit codes. `pandoc.mak` and `drawio.mak` use it, a
  `Makefile` that includes them does not change. Migration:
  - Ruby: `require File.join(GFM2PDF_HOME, 'lib', 'pandoc')` becomes `require 'gfm2pdf'` (gem) or
    `require File.join(GFM2PDF_HOME, 'lib', 'gfm2pdf')` (clone), which also loads `Gfm2Pdf::Drawio`;
    `require File.join(GFM2PDF_HOME, 'lib', 'drawio')` becomes `require 'gfm2pdf/drawio'`;
  - shell: `ruby $GFM2PDF_HOME/lib/pandoc.rb <command>` becomes `gfm2pdf <command>` (gem) or
    `ruby $GFM2PDF_HOME/exe/gfm2pdf <command>` (clone), `ruby $GFM2PDF_HOME/lib/drawio.rb list|export` becomes
    `gfm2pdf drawio list|export`.
- Themes: `GFM2PDF_THEME` (env var, `make` variable) and the argument `theme:` of `lib/pandoc.rb` are a theme name, the
  name of a folder searched in the theme path: env var or `make` variable `GFM2PDF_THEME_PATH`, folders separated by
  `:`, default: the current directory. A path is an error. A `Makefile` with a theme next to it does not change
  (`GFM2PDF_THEME ?= pdf_theme`). Migration:
  - `Makefile`: `GFM2PDF_THEME ?= doc/pdf_theme` becomes `GFM2PDF_THEME_PATH ?= doc` and `GFM2PDF_THEME ?= pdf_theme`;
  - Ruby: `theme: Pathname.new('doc/pdf_theme')` becomes `Gfm2Pdf.theme_path = ['doc']` and `theme: 'pdf_theme'`.
- draw.io: the functions `tab_names`, `export_tab`, `list_images` and `drawio_path` of `lib/drawio.rb` are replaced by
  the module `Gfm2Pdf::Drawio`, which raises errors instead of exiting. Migration: `tab_names(file)` becomes
  `Gfm2Pdf::Drawio.tabs(file)`, `export_tab(file, image, *options)` becomes
  `Gfm2Pdf::Drawio.export(file, image, options, force: true)`, `drawio_path` becomes `Gfm2Pdf::Drawio.executable`.
  The rules of `drawio.mak` do not change.

### New

- Gem `gfm2pdf` (`gem install gfm2pdf`, or with Bundler: `gem 'gfm2pdf', '~> 2.0'`): the Ruby library, the command
  `gfm2pdf`, and the files it uses (`pandoc.mak`, `drawio.mak`, `common/`, `html/`, `latex/`, `typst/`). In a
  `Makefile`: `GFM2PDF_HOME ?= $(shell gfm2pdf home)`, a clone in the env var `GFM2PDF_HOME` still works. Built by
  the release (`rake gem:build`) and attached to the GitHub release, published with `rake gem:push[<version>]`.
- Command `gfm2pdf` (`exe/gfm2pdf`): the commands of `lib/pandoc.rb`, and `drawio list|export` of `lib/drawio.rb`.
- Command `home` of `gfm2pdf`: the folder of the toolchain, the one of the gem or of the clone.
- Command `themes` of `gfm2pdf`, `Gfm2Pdf.themes`: the themes found in the theme path, with their folder, files and
  outputs (`latex`, `typst`, `html`).
- Ruby API, for tools that use the toolchain without `make` (README.md, section Ruby API):
  - `Gfm2Pdf.markdown_to_pdf` and `Gfm2Pdf.markdown_to_html` return a summary: output, engine (PDF), theme, mode,
    duration;
  - `Gfm2Pdf.uptodate?(md, output, theme:)`: same rule as `make`;
  - `Gfm2Pdf.theme_path=`, `Gfm2Pdf.mmdc=` (Mermaid CLI command) and `Gfm2Pdf.log=` (a `Logger`): settings without env
    vars;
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
  `make`, `check` and `fix` also generate the documents that are up to date.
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

### Changed

- Figures: one caption, the manual caption (paragraph `Figure <number> ...` just after the image, as shown by GitHub)
  if any, else the alt text: the manual caption is no longer duplicated. PDF engines no longer add a label
  `Figure 1.1:` to captions.

### Fixed

- draw.io: an image that draw.io desktop does not write is an error with the output of draw.io, e.g. for an empty
  tab draw.io exits 0 with `Error: Export failed`: the image is removed before the export, so an older one is not
  taken for the new one.
- Themes: a folder named like the theme with none of the files of a theme is skipped, by `GFM2PDF_THEME` (and
  `Gfm2Pdf.theme_folder`) as by `gfm2pdf themes`: the next folder of the theme path with this theme wins. If there is
  none, the error lists the folders skipped.
- PDF: remote images (`![alt](https://...)`) are downloaded, Typst has no network access.
- PDF with LaTeX: characters missing in the main fonts and in the emoji font, e.g. `●`, are shown with DejaVu Sans,
  or DejaVu Sans Mono in code (TeX Live), instead of being dropped.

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
