# frozen_string_literal: true

require_relative 'test_helper'

# Deprecated files kept for compatibility with 1.0: lib/pandoc.rb and lib/drawio.rb, loaded and run as scripts, in a
# subprocess (lib/drawio.rb defines top-level functions), without draw.io desktop
class CompatTest < Minitest::Test
  include TestHelper

  # Run Ruby code in a subprocess
  # @param code [String] Ruby code
  # @param args [Array<String>] Arguments of the code (ARGV)
  # @param env  [Hash<String,String>] Env vars to add
  # @param chdir [Pathname] Folder where it runs
  # @return [Array(String, String, Process::Status)] Standard output, standard error, status
  def ruby(code, *args, env: {}, chdir: FIXTURES)
    Open3.capture3(env, RbConfig.ruby, '-e', code, *args.map(&:to_s), chdir: chdir.to_s)
  end

  # Run a deprecated script, as in 1.0: `ruby <clone>/lib/<script>`
  def script(name, *args, env: {}, chdir: FIXTURES)
    Open3.capture3(env, RbConfig.ruby, (ROOT / 'lib' / name).to_s, *args.map(&:to_s), chdir: chdir.to_s)
  end

  # Fake draw.io desktop: writes its arguments to the output file
  # @yieldparam dir    [Pathname] Copy of the fixtures
  # @yieldparam script [Pathname] Fake executable
  def with_fake_drawio
    with_fixtures do |dir|
      fake = dir / 'fake-drawio'
      fake.write(<<~SH)
        #!/bin/sh
        args="$*"
        while [ $# -gt 0 ]; do case "$1" in --output) o=$2; shift;; esac; shift; done
        printf '<svg>%s</svg>' "$args" > "$o"
      SH
      fake.chmod(0o755)
      yield(dir, fake)
    end
  end

  # As 1.0: `require '<toolchain>/lib/pandoc'`, and `$LOAD_PATH` with `require 'pandoc'` and `include Gfm2Pdf`
  def test_require_pandoc
    code = "require ARGV[0]; p [Gfm2Pdf::VERSION, Gfm2Pdf.theme_folder('theme').to_s, defined?(Gfm2Pdf::Drawio)]"
    out, err, status = ruby(code, ROOT / 'lib/pandoc')
    assert(status.success?, err)
    assert_equal(%([#{Gfm2Pdf::VERSION.inspect}, #{(FIXTURES.realpath / 'theme').to_s.inspect}, "constant"]\n), out)
    code = "$LOAD_PATH.unshift(ARGV[0]); require 'pandoc'; include Gfm2Pdf; check_version('>= 1.1.0.pre, < 2'); p [VERSION, default_engine]"
    out, err, status = ruby(code, ROOT / 'lib')
    assert(status.success?, err)
    assert_equal(%([#{Gfm2Pdf::VERSION.inspect}, "latex"]\n), out)
  end

  # As 1.0: top-level functions tab_names, drawio_path, list_images, export_tab
  def test_require_drawio
    with_fake_drawio do |dir, fake|
      code = <<~RUBY
        require ARGV[0]
        p tab_names('diagrams.drawio')
        p drawio_path
        p list_images('diagrams.drawio', 'svg')
        p export_tab('diagrams.drawio', 'flow.svg', '--scale', '2')
        p export_tab('diagrams.drawio', 'topology.pdf')
        p SVG_TEXT_WARNING.equal?(Gfm2Pdf::Drawio::SVG_TEXT_WARNING)
      RUBY
      out, err, status = ruby(code, ROOT / 'lib/drawio', env: {'GFM2PDF_DRAWIO' => fake.to_s}, chdir: dir)
      assert(status.success?, err)
      assert_equal(%(["topology", "flow"]\n#{fake.to_s.inspect}\ntopology.svg\nflow.svg\n["topology", "flow"]\nnil\nnil\ntrue\n), out)
      assert_equal('<svg>--export --page-index 1 --scale 2 --output flow.svg diagrams.drawio</svg>', (dir / 'flow.svg').read)
      assert_equal('<svg>--export --page-index 0 --crop --output topology.pdf diagrams.drawio</svg>', (dir / 'topology.pdf').read)
      # exported even if up to date, as 1.0
      (dir / 'flow.svg').write('newer')
      out, err, status = ruby("require ARGV[0]; export_tab('diagrams.drawio', 'flow.svg')", ROOT / 'lib/drawio', env: {'GFM2PDF_DRAWIO' => fake.to_s}, chdir: dir)
      assert(status.success?, err)
      assert_empty(out)
      assert_includes((dir / 'flow.svg').read, '--page-index 1')
      # abort, as 1.0
      _out, err, status = ruby("require ARGV[0]; export_tab('diagrams.drawio', 'missing.svg')", ROOT / 'lib/drawio', chdir: dir)
      assert_equal(1, status.exitstatus)
      assert_equal("tab not found: missing in diagrams.drawio\n", err)
    end
  end

  def test_require_drawio_not_found
    skip('draw.io desktop installed') if File.exist?('/Applications/draw.io.app') || File.exist?('C:\Program Files\draw.io\draw.io.exe')
    code = "require ARGV[0]; p drawio_path; export_tab('diagrams.drawio', 'flow.svg')"
    out, err, status = ruby(code, ROOT / 'lib/drawio', env: {'GFM2PDF_DRAWIO' => nil, 'PATH' => ''})
    assert_equal(1, status.exitstatus)
    assert_equal("nil\n", out)
    assert_equal("draw.io desktop not found\n", err)
  end

  # As 1.0: `ruby lib/pandoc.rb <command>`, same output and exit codes
  def test_pandoc_script
    out, err, status = script('pandoc.rb', 'version')
    assert(status.success?, err)
    assert_equal("#{Gfm2Pdf::VERSION}\n", out)
    out, err, status = script('pandoc.rb', 'version', '~> 999.0')
    assert_equal(1, status.exitstatus)
    assert_empty(out)
    assert_includes(err, 'Error: gfm2pdf-toolchain')
    out, err, status = script('pandoc.rb', 'deps')
    assert(status.success?, err)
    assert_includes(out.split, (ROOT / 'lib/gfm2pdf.rb').to_s)
    out, err, status = script('pandoc.rb', 'deps', env: {'GFM2PDF_THEME' => 'theme'})
    assert(status.success?, err)
    assert_includes(out.split, (FIXTURES.realpath / 'theme/cover.tex').to_s)
    out, err, status = script('pandoc.rb', 'themes')
    assert(status.success?, err)
    assert_equal(%w[theme theme_cover], out.lines.map { |line| line.split("\t").first })
    _out, err, status = script('pandoc.rb')
    assert_equal(1, status.exitstatus)
    assert_includes(err, 'Usage: pandoc.rb <command> [arguments]')
    _out, err, status = script('pandoc.rb', 'check-anchors', 'broken_link.md')
    assert_equal(1, status.exitstatus)
    assert_includes(err, 'Error: broken_link.md: 2 broken internal link(s)')
  end

  # As 1.0: `ruby lib/drawio.rb list|export`
  def test_drawio_script
    out, err, status = script('drawio.rb', 'list', 'diagrams.drawio', 'svg')
    assert(status.success?, err)
    assert_equal("topology.svg\nflow.svg\n", out)
    out, err, status = script('drawio.rb', 'list', 'fixtures/diagrams.drawio', 'pdf', chdir: FIXTURES.parent)
    assert(status.success?, err)
    assert_equal("fixtures/topology.pdf\nfixtures/flow.pdf\n", out)
    _out, err, status = script('drawio.rb')
    assert_equal(1, status.exitstatus)
    assert_includes(err, 'drawio.rb list <file.drawio> <format>')
    with_fake_drawio do |dir, fake|
      out, err, status = script('drawio.rb', 'export', 'diagrams.drawio', 'flow.svg', '--scale', '2', env: {'GFM2PDF_DRAWIO' => fake.to_s}, chdir: dir)
      assert(status.success?, err)
      assert_empty(out)
      assert_includes((dir / 'flow.svg').read, '--page-index 1 --scale 2 --output flow.svg diagrams.drawio')
      _out, err, status = script('drawio.rb', 'export', 'diagrams.drawio', 'missing.svg', chdir: dir)
      assert_equal(1, status.exitstatus)
      assert_equal("tab not found: missing in diagrams.drawio\n", err)
    end
  end
end
