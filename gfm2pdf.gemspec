# frozen_string_literal: true

# Gem of the toolchain: the Ruby library, the command gfm2pdf, and the data folders and make files it uses, see README.md

Gem::Specification.new do |spec|
  spec.name = 'gfm2pdf'
  # `x.y.z` for a release, `x.y.z.pre` between releases: a prerelease for RubyGems
  spec.version = File.read(File.join(__dir__, 'VERSION')).strip
  spec.authors = ['Laurent Martin']
  spec.summary = 'Generate a PDF manual, or an HTML page, from a GitHub-flavored Markdown file, using pandoc'
  spec.description = <<~TEXT.tr("\n", ' ').strip
    The same Markdown file renders on GitHub, and as a PDF report with a cover page, a table of contents, numbered
    chapters, admonition boxes, tables and code that fit the page, and Mermaid and draw.io diagrams. The PDF engine is
    LuaLaTeX or Typst. Includes make rules (pandoc.mak, drawio.mak), themes, and the command gfm2pdf.
  TEXT
  spec.homepage = 'https://github.com/laurent-martin/gfm2pdf-toolchain'
  spec.license = 'Apache-2.0'
  spec.metadata = {
    'source_code_uri'       => spec.homepage,
    'changelog_uri'         => "#{spec.homepage}/blob/main/CHANGELOG.md",
    'rubygems_mfa_required' => 'true'
  }
  # Array#intersect?
  spec.required_ruby_version = '>= 3.1'
  # Files tracked by git: the data folders (common, html, latex, typst) and the make files are used from Gfm2Pdf::ROOT
  data = %w[lib/ exe/ common/ html/ latex/ typst/]
  top = %w[pandoc.mak drawio.mak VERSION README.md CHANGELOG.md LICENSE]
  spec.files = Dir.chdir(__dir__) do
    %x(git ls-files -z).split("\x0").select { |file| file.start_with?(*data) || top.include?(file) }
  end
  spec.bindir = 'exe'
  spec.executables = ['gfm2pdf']
  spec.require_paths = ['lib']
  # Not default gems in all the Rubies supported: rexml since Ruby 3.0, logger since Ruby 3.5
  spec.add_dependency('logger', '~> 1.5')
  spec.add_dependency('rexml', '~> 3.2')
end
