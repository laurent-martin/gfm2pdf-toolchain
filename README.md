# gfm2pdf-toolchain

Generate a PDF manual, or an HTML page, from a GitHub-flavored Markdown file, using `pandoc`.

The same Markdown file renders on GitHub, and as a PDF report with a cover page, a table of contents, numbered
chapters, admonition boxes, tables and code that fit the page, and [Mermaid diagrams](#diagrams-mermaid) and
[draw.io diagrams](#diagrams-drawio).

The PDF engine is LuaLaTeX (default) or [Typst](https://typst.app).

## Requirements

| Tool | Needed for | Tested version |
| --- | --- | --- |
| [`pandoc`](https://pandoc.org) | everything | 3.12 |
| `ruby` (3.1 or later) | everything | 4.0 |
| `lualatex` (TeX Live), `inkscape` (SVG images) | PDF with LaTeX (default) | TeX Live 2026 |
| [`typst`](https://typst.app) | PDF with Typst | 0.15 |
| GNU `make` | `pandoc.mak`, `drawio.mak` | 3.81 |
| [draw.io desktop](https://www.drawio.com) | `drawio.mak` | |
| [Mermaid CLI](https://github.com/mermaid-js/mermaid-cli) (`mmdc`, and a browser: Chrome or Chromium; macOS: `brew install mermaid-cli`) | Mermaid diagrams in PDF and HTML | 12.2 |
| [GitHub CLI](https://cli.github.com) (`gh`) | publication of a release | |

Fonts: the default ones come with the PDF engine: Latin Modern (TeX Live), New Computer Modern (Typst), and DejaVu
Sans Mono for code, a [theme](#themes) can set others. For emoji: Apple Color Emoji (macOS) or Noto Color Emoji
(Linux). For other characters missing in the main fonts, e.g. `●`: with LuaLaTeX, DejaVu Sans and DejaVu Sans Mono
(TeX Live), with Typst, any font that has them.

## Usage

Install the toolchain in one of two ways:

| Install | Folder of the toolchain | Command | Ruby |
| --- | --- | --- | --- |
| gem: `gem install gfm2pdf` | `gfm2pdf home` | `gfm2pdf` | `require 'gfm2pdf'`, with Bundler: `gem 'gfm2pdf', '~> 1.1'` |
| clone of this repository | env var `GFM2PDF_HOME` | `ruby $GFM2PDF_HOME/exe/gfm2pdf` | `require File.join(ENV['GFM2PDF_HOME'], 'lib', 'gfm2pdf')` |

The gem has the files of the repository, without the tests. The tools of the [requirements](#requirements) are still
needed.

1. In a folder, create a Markdown file, e.g. `README.md`.
1. Create a `Makefile` like this:

    ```makefile
    GFM2PDF_HOME ?= $(shell gfm2pdf home)
    ifeq ($(GFM2PDF_HOME),)
    $(error gfm2pdf not found: gem install gfm2pdf, or set the env var GFM2PDF_HOME to a clone of gfm2pdf-toolchain)
    endif
    include $(GFM2PDF_HOME)/pandoc.mak
    all: README.pdf
    clean:
        rm -f README.pdf
    ```

    With the gem, `gfm2pdf home` is the folder of the installed gem. With a clone, the env var `GFM2PDF_HOME` is its
    folder, at the version used by the project, e.g. a clone shared by several projects, set in the shell profile, or
    a checkout at a tag in CI. The env var, if set, is used instead of the gem:

    ```shell
    export GFM2PDF_HOME=$HOME/workspace/gfm2pdf-toolchain
    ```

    There is a default target for `%.pdf` from `%.md`.
    If the source and destination have different base names or paths:

    ```makefile
    $(eval $(call markdown_to_pdf,source.md,target.pdf))
    $(eval $(call markdown_to_html,source.md,target.html))
    ```

1. Run `make` to generate the PDF file.

Without `make`, use the command `gfm2pdf` (with a clone: `ruby $GFM2PDF_HOME/exe/gfm2pdf`):

```shell
gfm2pdf pdf README.md README.pdf
gfm2pdf html README.md README.html
gfm2pdf check-anchors README.md
gfm2pdf renumber-figures README.md
gfm2pdf deps
gfm2pdf themes
gfm2pdf version
gfm2pdf home
```

`check-anchors` checks that internal links (`[text](#anchor)`) match a heading, both on GitHub and in the PDF: GitHub
and `pandoc` generate heading identifiers differently (e.g. `.` is kept by `pandoc`).
`renumber-figures` rewrites the Markdown file: figure captions 1, 2, 3... in the order of the document, and the
mentions `Figure <number>` follow their figure (not in code, nor `Figure 2 of RFC 1234`). It lists the changes, and
the mentions it cannot renumber: number of several figures, or of none. Review them with `git diff`.
It changes nothing if a mention it cannot renumber would then refer to another figure, e.g. a caption `Figure 2` of
code (not a figure) between figures 1 and 3: rename it first, e.g. `Listing 2`.
`deps` lists the files of the toolchain and of the theme: `pandoc.mak` makes the generated documents depend on them.
`themes [<folder>...]` lists the [themes](#themes) found in the folders, default: the current directory.
`home` displays the folder of the toolchain: of the gem, or of the clone.
`drawio list` and `drawio export`: see [Diagrams (draw.io)](#diagrams-drawio).

Messages go to stderr, set `GFM2PDF_LOG_LEVEL` (`debug`, `info`, `warn`, `error`) to change the level (default:
`info`).

### Modes

The env var or `make` variable `GFM2PDF_MODE` selects what `pdf`, `html` and `make` do:

| Mode | Generation | Use |
| --- | --- | --- |
| `build` (default) | Generate the documents, warnings are displayed. | |
| `check` | A warning is an error: of `pandoc`, of the filters (e.g. figure numbers), or of the PDF engine (e.g. missing character, unknown font). Internal links must match a heading on GitHub too (`check-anchors`). A document that fails has no output, not even an older one. With LaTeX, the warning of `pandoc` for an SVG image when `rsvg-convert` is not installed is not an error: `inkscape` converts the image. | CI |
| `fix` | Fix the Markdown files where possible (`renumber-figures`), then generate the documents. What cannot be fixed stays a warning. Review the changes with `git diff`. | locally, not in CI: the fixes would not be committed |

```shell
make GFM2PDF_MODE=check
GFM2PDF_MODE=fix make
```

With `make`, modes `check` and `fix` also generate the documents that are up to date. Set the mode in the
environment, on the command line, or before including `pandoc.mak`, not per target.

Variables of `pandoc.mak` start with `GFM2PDF_`, so that they do not change the ones of the including Makefile.

## PDF engines

| | LuaLaTeX (default) | Typst |
| --- | --- | --- |
| Speed (200 page manual) | 90 seconds | 3 seconds |
| Table column widths | from content, by `latex/table_widths.lua` | from content, by `typst` |
| Line breaks in inline code | `latex/code_break.lua` | Typst show rule |
| Long lines in code blocks | wrapped, continuation lines indented with `↪` | same |
| Syntax highlighting of code blocks | by `pandoc` (skylighting) | by `typst`, PowerShell by `typst/syntaxes/` |
| SVG images | converted by `inkscape` | native |
| draw.io diagrams (`drawio.mak`) | PDF exported by draw.io | same |
| Mermaid diagrams | PDF rendered by `mmdc` | same |
| Tagged PDF (accessibility) | no | yes |
| Same PDF for the same Markdown file | yes | yes |

Select the engine with the env var or `make` variable `GFM2PDF_ENGINE`: `latex` (default) or `typst`.
In a `Makefile`, it can be set per target:

```makefile
manual.pdf: GFM2PDF_ENGINE = typst
```

The date of the document is the date of the last commit of the Markdown file, or its modification time if it has
local changes or is not in `git`.

## Options of a document

The options of a document are `pandoc` [defaults](https://pandoc.org/MANUAL.html#defaults-files), in sections:

| Section | Used for |
| --- | --- |
| `common` | all outputs |
| `pdf` | PDF, both engines |
| `latex` | PDF with LaTeX |
| `typst` | PDF with Typst |
| `html` | HTML |

They are in a comment of the Markdown file, outside code blocks: the comment starts with a line `<!-- gfm2pdf` and
ends with a line `-->`. For example:

```markdown
<!-- gfm2pdf
common:
  metadata:
    subtitle: "User guide"
    author: "Johnny Beegood"
latex:
  include-before-body:
    - README.preface.tex
-->
```

Or they are in a file next to the Markdown file, with the same content: `README.gfm2pdf.yaml` for `README.md`, e.g.
when the Markdown file is generated. Both can be used.

`${.}` is the folder of the Markdown file, and relative paths are relative to it. Content written in the language of
the engine goes in the section of the engine, e.g. a page after the cover with `include-before-body` and a `.tex` or
`.typ` file. An unknown section is an error.

Defaults are applied in this order, the last one wins: `common/defaults.yaml` and `<engine or html>/defaults.yaml` of
the toolchain, the `<engine or html>.yaml` file of the [theme](#themes), the comment, then the file of the document.
In the comment and in the file: section `common`, then `pdf` or `html`, then `latex` or `typst`.

## Themes

The toolchain has no branding: by default, the cover and last pages have no background, and the fonts are the ones
that come with the PDF engine. A theme gives the look of the documents of a project, or of several projects. It is a
folder, e.g. in the repository of a project, with at least one of these files:

| File | Content |
| --- | --- |
| `latex.yaml`, `typst.yaml`, `html.yaml` | `pandoc` defaults for this output, e.g. fonts, `${.}` is the folder of the theme |
| `cover.tex` | PDF with LaTeX: cover and last pages, see below |
| `cover.typ` | PDF with Typst: cover and last pages, see below |

Images in `cover.tex` and `cover.typ` are relative to the folder of the theme.

`cover.tex` and `cover.typ` can set any of these:

| Sets | `cover.tex` | `cover.typ` | Default |
| --- | --- | --- | --- |
| Background of the cover page | redefines `\gfmcoverbackground` | `cover-background` | none |
| Background of the last page | redefines `\gfmlastbackground` | `last-background` | the one of the cover page |
| Text of the cover page | redefines `\maketitle`, with `\@title`, `\@author` and `\@date` | `cover-text(title: none, subtitle: none, authors: (), date: none)`, on a page without margins | centered |

Select the theme with the env var or `make` variable `GFM2PDF_THEME`: the path of its folder, relative to the current
directory (with `make`: the folder of the `Makefile`). A folder that does not exist is an error. In a
`Makefile`, set it before including `pandoc.mak`, so that the files of the theme are dependencies of the documents,
and with `?=`, so that the env var overrides it:

```makefile
GFM2PDF_THEME ?= doc/pdf_theme
include $(GFM2PDF_HOME)/pandoc.mak
```

`gfm2pdf themes` lists the themes found in folders (default: the current directory): name (the name of its folder),
folder, and outputs (`latex`, `typst`, `html`) with a file of the theme. A folder with none of the files above is not
a theme. A name in several folders is listed once, with the first folder.

```shell
gfm2pdf themes $HOME/themes doc
```

Tools that select a theme by name, e.g. a plugin, find its folder with `Gfm2Pdf.find_theme(name, paths)`: the first
`<path>/<name>` that is a theme, else an error that lists the folders searched (see [Ruby API](#ruby-api)).

Example of a theme, with images at the top and bottom of the cover and last pages, and other fonts:

- `cover.tex`:

    ```latex
    \renewcommand{\gfmcoverbackground}{\AddToShipoutPictureBG*{
        \AtPageUpperLeft{\raisebox{-\height}{\includegraphics[width=\paperwidth]{cover_top.png}}}
        \AtPageLowerLeft{\includegraphics[width=\paperwidth]{cover_bottom.png}}
      }}
    ```

- `cover.typ`:

    ```typst
    #let cover-background = {
      place(top, image("cover_top.png", width: 100%))
      place(bottom, image("cover_bottom.png", width: 100%))
    }
    ```

- `latex.yaml`:

    ```yaml
    variables:
      mainfont: "Source Sans 3"
      monofont: "Source Code Pro"
    ```

- `typst.yaml`:

    ```yaml
    variables:
      mainfont: "Source Sans 3"
      codefont: "Source Code Pro"
    ```

## Markdown

- [Alerts](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/basic-writing-and-formatting-syntax#alerts)
  (`> [!NOTE]`, `> [!TIP]`, `> [!IMPORTANT]`, `> [!WARNING]`, `> [!CAUTION]`) become colored boxes.
- The first level 1 heading is the title of the document, level 2 headings are chapters.
- HTML `<img>` tags are converted to Markdown images.
- Figures have one caption: the manual caption if any, else the alt text (`common/figure_caption.lua`).
  GitHub does not show the alt text, so a caption visible on GitHub is a paragraph just after the image, starting with
  `Figure <number>`, in italic or not, or in a quote. It replaces the alt text as caption, and is not repeated in the
  body. The PDF engine does not number figures: the number is in the manual caption, as on GitHub.
  A warning tells when the numbers are not 1, 2, 3... in the order of the document (gap, duplicate, wrong order), e.g.
  after a figure is added: `Figure 3 (after Figure 1): expected Figure 2, fix: gfm2pdf renumber-figures`.
  Only plain numbers are checked, not
  `Figure 1.2` or `Figure 3a`.

  ```markdown
  ![Diagram: TCP control channel and UDP data channel between client and server](images/fasp.png)

  *Figure 3: FASP protocol structure and ports*
  ```

- A mention `Figure <number>` in the text, e.g. `see Figure 3.`, is a link to the figure, with a warning if no figure
  has this number. Not linked: headings, captions, text of links, `Figure 2 of RFC 1234` (figure of another document).
- To add a figure, give it a number not used yet, e.g. `*Figure 0: New diagram*`, mention it as `Figure 0`, then
  run `renumber-figures` (see [Usage](#usage)): the captions become 1, 2, 3... in the order of the document, and each
  mention follows its figure. With a number already used, mentions of it would be ambiguous: they are not renumbered.
- Only images are figures. For a caption of code, use another name, e.g. `*Listing 1: Sample configuration*` after
  the code block, or `Table 1` for a table: they are text, numbered by hand, and do not take figure numbers.

- Inline code breaks at the end of a line only after separators (`/`, `=`, `,`, `.`, `_`, ...), not after hyphens:
  `--transfer=direct` never breaks after `--`.
- Short (MultiMarkdown) subscripts are disabled: `~600 ms` or `~/.ssh` stay as typed, `H~2~O` is still a subscript.
- Code blocks are highlighted by the language of their fence, e.g. ` ```powershell `. `shell` is highlighted as `bash`,
  as on GitHub (`common/code_language.lua`).

### Tables

- A `<br/>` in a table cell breaks the line (`common/break_replace.lua`).
- Column widths: for a pipe table wider than 72 characters, `pandoc` takes relative widths from the dashes of the
  separator row. With equal dashes (`| --- | --- |`), the widths are computed from the cell contents: each column
  gets at least its longest word, the rest is shared by text length. To set the widths yourself, tune the dashes,
  e.g. `| ---- | ------------------ |`.

### Image size

In a PDF, an image has its natural size, and shrinks only to fit the page. The natural size comes from the DPI in the
file, and a PNG without DPI counts as 72 DPI: one pixel is one point. A screenshot of a high density screen is then
larger than the page and shrinks to fill its width, whatever its size in pixels: two screenshots of the same
application do not have the same scale, and a small dialog looks zoomed.

For the same scale, set the DPI in the image files: both engines use it. For a PNG, with `exiftool` (the value is in
pixels per meter: 15748 is 400 DPI) or `magick`:

```shell
exiftool -overwrite_original -PNG:PixelsPerUnitX=15748 -PNG:PixelsPerUnitY=15748 -PNG:PixelUnits=meters input.png
magick input.png -units PixelsPerInch -density 400 output.png
```

Choose the value from the capture: for screenshots at 2x, 192 gives the size on the screen (14 px text is 10.5 pt),
400 gives 60% of it (5 pt). Better to write it when the screenshots are captured, so that a new one has it too.

With LaTeX only, a document can instead set the DPI of the images that have none in their file, in its
[options](#options-of-a-document); the DPI of a file wins:

```markdown
<!-- gfm2pdf
latex:
  variables:
    header-includes: '\pdfvariable imageresolution=400'
-->
```

It applies to small icons too: this is why it goes in a document rather than in a theme.

The `pandoc` option `dpi` does not change the size of these images. An image still larger than the page shrinks to fit
it, so it is smaller than the others: crop it, or capture it narrower.

## Diagrams (draw.io)

`drawio.mak` exports each tab of a draw.io file to an image named after the tab, next to the file, with draw.io
desktop (`gfm2pdf drawio export`). An image is exported again only when older than the draw.io file. The
"Text is not SVG - cannot display" link that draw.io appends to SVG files is removed, as renderers without
`foreignObject` support would display it.

For SVG, `drawio.mak` also exports a PDF of each tab, cropped to the diagram, and adds it to `DRAWIO_IMAGES`.
In PDF documents, an image `x.svg` is replaced by `x.pdf` when it is next to it (`common/pdf_instead_of_svg.lua`):
the Markdown file links to the SVG, for GitHub and HTML, and the PDF has the exact rendering of draw.io, with its
text. In draw.io SVG files, labels are HTML (`foreignObject`), that `inkscape` and `typst` only show as bitmaps, and
colors use CSS `light-dark()` (for dark mode), that `typst` renders in black.

```makefile
include $(GFM2PDF_HOME)/pandoc.mak
DRAWIO_FILE = images/diagrams.drawio
include $(GFM2PDF_HOME)/drawio.mak
all: diagrams README.pdf
README.pdf: $(DRAWIO_IMAGES)
```

Optional variables, set before the `include`: `DRAWIO_FORMAT` (default: `svg`), `DRAWIO_OPTIONS` (draw.io CLI
options, default: `--scale 2`). The env var `GFM2PDF_DRAWIO` is the draw.io desktop executable (default: the
application installed, or `drawio` in the PATH).

## Diagrams (Mermaid)

A fenced code block `mermaid` is a diagram on GitHub, e.g. a sequence diagram:

````markdown
```mermaid
sequenceDiagram
    title Token request
    Client->>+API: POST /token (JWT)
    API-->>-Client: bearer token
```
````

`pandoc` does not render it: before converting, the toolchain renders each diagram with
[Mermaid CLI](https://github.com/mermaid-js/mermaid-cli) (`mmdc`) and replaces the block with an image: a vector PDF
(text, not a bitmap) for the PDF engines, an SVG for HTML. The image is in a temporary folder: the Markdown file
is the only source, and GitHub shows the same diagram.

- The `title` of the diagram (a `title` line, or `title:` in its front matter) is the alt text of the image, like any
  other image. As for an image, a paragraph `Figure <number>: ...` after the block is its caption, and
  `renumber-figures` counts it.
- A block `mermaid` shown inside another code block, e.g. in an example like the one above, is not rendered.
- `mmdc` drives a browser. If it has none of its own (e.g. the Homebrew formula `mermaid-cli`: `Could not find
  chrome-headless-shell`), the toolchain uses an installed Chrome, Chromium, Edge or Brave (`/Applications` on macOS,
  or `google-chrome`, `chromium` in the PATH). To choose another one, set the env var `PUPPETEER_EXECUTABLE_PATH`.
  If there is none, install one: `npx puppeteer browsers install chrome-headless-shell`.
- The command is `mmdc`, or the env var `GFM2PDF_MMDC`, with arguments, e.g. `GFM2PDF_MMDC="mmdc -t neutral"`
  (theme), `GFM2PDF_MMDC="mmdc -p puppeteer.json"` (browser: `executablePath` of an installed Chrome,
  `--no-sandbox` in a container), or `GFM2PDF_MMDC="npx -y @mermaid-js/mermaid-cli"`.
- A document without diagram does not need `mmdc`. If it is needed and not found, or if a diagram is not valid, the
  generation fails with the message of `mmdc`.
- Each diagram starts a browser: about a second per diagram.

## Ruby API

Other tools, e.g. a `rake` task, use the toolchain in Ruby, without `make`. `require 'gfm2pdf'` loads the module
`Gfm2Pdf` and `Gfm2Pdf::Drawio`, `require 'gfm2pdf/drawio'` loads `Gfm2Pdf::Drawio` alone. With a clone:
`require File.join(ENV['GFM2PDF_HOME'], 'lib', 'gfm2pdf')`. They need the Ruby standard library, and the gems `logger`
and `rexml` (dependencies of the gem, bundled with Ruby).

| Method | Does |
| --- | --- |
| `Gfm2Pdf.markdown_to_pdf(md:, pdf:, engine:, theme:, mode:)` | Markdown to PDF, `theme:` a folder, returns a summary: `{'output', 'engine', 'theme', 'mode', 'seconds'}` |
| `Gfm2Pdf.markdown_to_html(md:, html:, theme:, mode:)` | Markdown to HTML, same summary without `engine` |
| `Gfm2Pdf.uptodate?(md, output, theme:)` | the output is not older than the Markdown file, its options file, the toolchain and the theme: same rule as `make` |
| `Gfm2Pdf.themes(paths)`, `Gfm2Pdf.find_theme(name, paths)` | themes found in folders (default: the current directory): `{'name', 'folder', 'files', 'outputs'}`; folder of a theme by name, the first found (`ArgumentError` if none) |
| `Gfm2Pdf.theme_folder(theme)`, `Gfm2Pdf.theme?(folder)` | absolute folder of a theme given by its path (`ArgumentError` if not found); the folder has a file of a theme |
| `Gfm2Pdf.dependencies(theme)` | files of the toolchain and of the theme |
| `Gfm2Pdf.check_version(requirement)` | see [Versions](#versions) |
| `Gfm2Pdf::Drawio.tabs(file)`, `.images(file, formats)` | tab names, images of the tabs (`Pathname`) |
| `Gfm2Pdf::Drawio.export(file, image, options, force: false)` | export a tab, `false` if the image is up to date |
| `Gfm2Pdf::Drawio.uptodate?(file, image)` | the image exists and is not older than the draw.io file |

Arguments not given come from the env vars: `GFM2PDF_ENGINE`, `GFM2PDF_THEME`, `GFM2PDF_MODE`. Settings with a writer,
default from an env var: `Gfm2Pdf.mmdc=` (`GFM2PDF_MMDC`), `Gfm2Pdf::Drawio.executable=` (`GFM2PDF_DRAWIO`), and
`Gfm2Pdf.log=`, a `Logger` (default: stderr, `GFM2PDF_LOG_LEVEL`). Errors are exceptions. In mode `check`, a warning
raises an error and the output is removed. The `theme` of the summary is the absolute folder of the theme, or `nil`.

The files of 1.0 still work, deprecated: `lib/pandoc.rb` loads `lib/gfm2pdf.rb` and runs the commands of `gfm2pdf`
as a script, `lib/drawio.rb` defines the functions `tab_names`, `drawio_path`, `list_images` and `export_tab` with
`Gfm2Pdf::Drawio`, and runs `list` and `export` as a script. See [CHANGELOG.md](CHANGELOG.md) to migrate.

## Versions

The version is in the file `VERSION`: `X.Y.Z` for a release, tagged `vX.Y.Z`, and `X.Y.Z.pre` between releases, on
the branch `main`. The changes of each version are in [CHANGELOG.md](CHANGELOG.md).

| Change of | When |
| --- | --- |
| `X` (major) | incompatible change for a project: `make` variables, env vars, the command `gfm2pdf` and the Ruby API (`Gfm2Pdf`), files and hooks of a theme, options of a document |
| `Y` (minor) | new features, visible changes of the rendering, e.g. default fonts |
| `Z` (patch) | fixes |

A project uses a version of the toolchain: the gem installed, e.g. with Bundler and `Gemfile.lock`
(`gem 'gfm2pdf', '~> 1.1'`), or a clone in `GFM2PDF_HOME`, e.g. a copy shared by several projects, or a CI checkout
at a tag. It can check that this version meets its requirement:

```makefile
GFM2PDF_VERSION_REQUIRED ?= ~> 1.1
include $(GFM2PDF_HOME)/pandoc.mak
```

In Ruby: `Gfm2Pdf.check_version('~> 1.1')`, from the shell: `gfm2pdf version '~> 1.1'`.
Requirements use the [RubyGems syntax](https://guides.rubygems.org/patterns/#declaring-dependencies): `~> 1.1` means
`>= 1.1` and `< 2.0`, and `>= 1.1, < 3` is a range. A version `X.Y.Z.pre` is lower than `X.Y.Z`.
`pandoc.mak` defines `GFM2PDF_VERSION`: the version of the toolchain.

## Contents

| Folder | Content |
| --- | --- |
| `common/` | `pandoc` defaults and Lua filters for all outputs: admonitions, line breaks in tables, PDF instead of SVG, figure captions, code block languages |
| `typst/` | PDF with Typst: template (`report.typ`), admonition boxes, table widths, syntaxes of code block languages that Typst does not know (`syntaxes/`) |
| `latex/` | PDF with LuaLaTeX: LaTeX header and last page, table widths, line breaks in inline code |
| `html/` | HTML: style of admonition boxes |
| `lib/` | `gfm2pdf.rb`: conversions, themes (`Gfm2Pdf`), `gfm2pdf/drawio.rb`: export of draw.io diagrams (`Gfm2Pdf::Drawio`), `gfm2pdf/cli.rb`: the commands; `pandoc.rb`, `drawio.rb`: deprecated, for compatibility with 1.0 |
| `exe/` | `gfm2pdf`: the command |
| top folder | `pandoc.mak`, `drawio.mak`: `make` rules, `VERSION`, `gfm2pdf.gemspec`: the gem, `Gemfile`: gems of development |
| `test/` | tests and their fixtures |
| `rakelib/` | `rake` tasks: release, gem |
| `.github/` | `workflows/`: GitHub Actions: release, its actions are pinned by commit SHA; `dependabot.yml`: monthly pull request that updates them |

## Tests

```shell
rake test
```

Tests needing a tool that is not installed (`typst`, `lualatex`, `make`, Poppler: `pdftotext`, `pdfinfo`, `pdfimages`,
`pdffonts`) are skipped.

Ruby style, same as aspera-cli: `rubocop`, with the gems `rubocop`, `rubocop-performance` and `rubocop-shopify`.
`bundle install` installs the gems of development (`Gemfile`).

## Release

List the changes in the first section of `CHANGELOG.md`, push them, then on GitHub: Actions, workflow
**Release**, **Run workflow**, with optional versions (`.github/workflows/release.yml`). It installs the tools of the
tests and runs `rake release:run`. Or, locally:

```shell
rake release:run
```

1. Checks: on the branch `main`, all changes committed, the tag does not exist, the tests pass.
1. Release: `VERSION` without `.pre`, version and date in `CHANGELOG.md`, empty subsections removed, commit
   `Release vX.Y.Z` and tag `vX.Y.Z`.
1. Gem: `pkg/gfm2pdf-X.Y.Z.gem` (`rake gem:build`).
1. If the remote `origin` exists: push, and GitHub release with the changes of the version and the gem (`gh`).
1. Next version: `X.Y+1.0.pre` in `VERSION`, new section in `CHANGELOG.md`, commit
   `Prepare for next development cycle (X.Y+1.0.pre)`, push.

The versions can be given: `rake 'release:run[1.0.1,1.0.2]'` releases `1.0.1`, then `1.0.2.pre`.
A release made without remote is published later with `rake 'release:publish[1.0.0]'`.
With `DRY_RUN=1`, the `git` and `gh` commands that change something are displayed, not executed: `VERSION` and
`CHANGELOG.md` are still modified, restore them with `git checkout VERSION CHANGELOG.md`.

The gem is published on [rubygems.org](https://rubygems.org/gems/gfm2pdf) by the job `publish` of the workflow, after
the release, unless **Publish the gem** is unchecked. It needs no API key and no MFA code: the workflow is a
[trusted publisher](https://guides.rubygems.org/trusted-publishing/) of the gem. Setup, once:

- rubygems.org: a trusted publisher of the gem (gem page, **Trusted publishers**), or, before the first publication,
  a [pending trusted publisher](https://rubygems.org/profile/oidc/pending_trusted_publishers) for the gem name
  `gfm2pdf`: repository owner and name, workflow `release.yml`, environment `rubygems`.
- First publication only: the ID of the rubygems.org account that will own the gem, shown on the page of pending
  trusted publishers, in the repository variable `RUBYGEMS_OWNER_ID` (GitHub: Settings, Secrets and variables, Actions,
  Variables). Delete the variable afterwards.
- Optional, GitHub: Settings, Environments, `rubygems`, **Required reviewers**: the job then waits for an approval
  before it publishes.

Without the workflow, or if the job fails: an owner of the gem publishes it with the MFA code,
`rake 'gem:push[1.0.0]'` pushes `pkg/gfm2pdf-1.0.0.gem`, or, if missing, the gem of the GitHub release. `rake gem:build`
builds the gem of the version in `VERSION` into `pkg/`.

## License

[Apache-2.0](LICENSE)
