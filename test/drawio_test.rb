# frozen_string_literal: true

require_relative 'test_helper'
require_relative '../lib/gfm2pdf/drawio'

# lib/gfm2pdf/drawio.rb and `gfm2pdf drawio`, without draw.io desktop
class DrawioTest < Minitest::Test
  include TestHelper

  def drawio(*args, chdir: FIXTURES)
    gfm2pdf('drawio', *args, chdir: chdir)
  end

  def test_list_images_named_after_tabs
    out, err, status = drawio('list', 'diagrams.drawio', 'svg')
    assert(status.success?, err)
    assert_equal("topology.svg\nflow.svg\n", out)
  end

  def test_list_images_in_folder_of_drawio_file
    out, _err, status = drawio('list', 'fixtures/diagrams.drawio', 'png', chdir: FIXTURES.parent)
    assert(status.success?)
    assert_equal("fixtures/topology.png\nfixtures/flow.png\n", out)
  end

  # draw.io files are UTF-8, whatever the locale
  def test_list_no_utf8_locale
    Dir.mktmpdir('test') do |dir|
      File.write(File.join(dir, 'accents.drawio'), %(<mxfile host="test"><diagram id="tab1" name="schéma"><mxGraphModel/></diagram></mxfile>\n))
      out, err, status = gfm2pdf('drawio', 'list', 'accents.drawio', 'svg', env: NO_UTF8_LOCALE, chdir: dir)
      assert(status.success?, err)
      assert_equal("schéma.svg\n", out)
    end
  end

  def test_usage
    _out, err, status = drawio
    refute(status.success?)
    assert_includes(err, 'Usage:')
  end

  def test_svg_text_warning_removed
    svg = '<svg><g/><switch><g requiredFeatures="http://www.w3.org/TR/SVG11/feature#Extensibility"/>' \
      '<a transform="translate(0,-5)" xlink:href="https://www.drawio.com/doc/faq/svg-export-text-problems" target="_blank">' \
      '<text text-anchor="middle" font-size="10px" x="50%" y="100%">Text is not SVG - cannot display</text></a></switch></svg>'
    assert_equal('<svg><g/></svg>', svg.sub(Gfm2Pdf::Drawio::SVG_TEXT_WARNING, ''))
  end

  # Loads without lib/gfm2pdf.rb
  def test_standalone
    out, err, status = Open3.capture3(RbConfig.ruby, '-I', (ROOT / 'lib').to_s, '-e', "require 'gfm2pdf/drawio'; p Gfm2Pdf::Drawio.tabs(ARGV[0]); p defined?(Gfm2Pdf::ROOT)", (FIXTURES / 'diagrams.drawio').to_s)
    assert(status.success?, err)
    assert_equal(%(["topology", "flow"]\nnil\n), out)
  end

  def test_tabs_and_images
    assert_equal(%w[topology flow], Gfm2Pdf::Drawio.tabs(FIXTURES / 'diagrams.drawio'))
    assert_equal(
      %w[topology.svg flow.svg topology.pdf flow.pdf].map { |name| FIXTURES / name },
      Gfm2Pdf::Drawio.images(FIXTURES / 'diagrams.drawio', %w[svg pdf])
    )
    Dir.chdir(FIXTURES) { assert_equal([Pathname.new('topology.png'), Pathname.new('flow.png')], Gfm2Pdf::Drawio.images('diagrams.drawio', 'png')) }
  end

  # Fake draw.io desktop: writes its arguments to the output file, and an SVG text warning
  # @yieldparam dir    [Pathname] Copy of the fixtures
  # @yieldparam script [Pathname] Fake executable
  def with_fake_drawio
    with_fixtures do |dir|
      script = dir / 'fake-drawio'
      script.write(<<~SH)
        #!/bin/sh
        args="$*"
        while [ $# -gt 0 ]; do case "$1" in --output) o=$2; shift;; esac; shift; done
        printf '<svg>%s<switch><g requiredFeatures="x"/><a href="svg-export-text-problems">Text</a></switch></svg>' "$args" > "$o"
      SH
      script.chmod(0o755)
      yield(dir, script)
    ensure
      Gfm2Pdf::Drawio.executable = nil
    end
  end

  def test_export
    with_fake_drawio do |dir, script|
      drawio = dir / 'diagrams.drawio'
      Gfm2Pdf::Drawio.executable = script.to_s
      svg = dir / 'flow.svg'
      assert(Gfm2Pdf::Drawio.export(drawio, svg))
      assert_equal("<svg>--export --page-index 1 --scale 2 --output #{svg} #{drawio}</svg>", svg.read, 'warning removed')
      pdf = dir / 'topology.pdf'
      assert(Gfm2Pdf::Drawio.export(drawio, pdf, %w[--border 1]))
      assert_includes(pdf.read, "--export --page-index 0 --border 1 --crop --output #{pdf} #{drawio}")
      # up to date: not exported, unless forced
      assert_equal(false, Gfm2Pdf::Drawio.export(drawio, svg))
      File.utime(Time.now - 60, Time.now - 60, svg)
      svg.write('older')
      File.utime(Time.now - 60, Time.now - 60, svg)
      assert(Gfm2Pdf::Drawio.export(drawio, svg))
      assert(Gfm2Pdf::Drawio.export(drawio, svg, force: true))
      error = assert_raises(ArgumentError) { Gfm2Pdf::Drawio.export(drawio, dir / 'missing.svg') }
      assert_equal("tab not found: missing in #{drawio}", error.message)
    end
  end

  # draw.io desktop exits 0 without writing the image, e.g. "Error: Export failed" on an empty tab
  def test_export_not_written
    with_fixtures do |dir|
      script = dir / 'fake-drawio'
      script.write("#!/bin/sh\necho 'Error: Export failed'\n")
      script.chmod(0o755)
      Gfm2Pdf::Drawio.executable = script.to_s
      svg = dir / 'flow.svg'
      svg.write('<svg>stale</svg>')
      error = assert_raises(RuntimeError) { Gfm2Pdf::Drawio.export(dir / 'diagrams.drawio', svg, force: true) }
      assert_equal("draw.io did not write #{svg}: Error: Export failed", error.message)
      refute(svg.exist?, 'stale image removed')
    ensure
      Gfm2Pdf::Drawio.executable = nil
    end
  end

  def test_uptodate
    with_fixtures do |dir|
      drawio = dir / 'diagrams.drawio'
      svg = dir / 'flow.svg'
      refute(Gfm2Pdf::Drawio.uptodate?(drawio, svg), 'no image')
      svg.write('<svg/>')
      File.utime(Time.now - 60, Time.now - 60, drawio)
      assert(Gfm2Pdf::Drawio.uptodate?(drawio.to_s, svg.to_s))
      File.utime(Time.now - 120, Time.now - 120, svg)
      refute(Gfm2Pdf::Drawio.uptodate?(drawio, svg), 'image older')
    end
  end

  def test_executable
    with_fake_drawio do |dir, script|
      with_env('GFM2PDF_DRAWIO' => script.to_s) do
        assert_equal(script.to_s, Gfm2Pdf::Drawio.executable)
        Gfm2Pdf::Drawio.executable = '/nonexistent/drawio'
        assert_equal('/nonexistent/drawio', Gfm2Pdf::Drawio.executable)
        error = assert_raises(RuntimeError) { Gfm2Pdf::Drawio.export(dir / 'diagrams.drawio', dir / 'flow.svg') }
        assert_match(%r{draw.io desktop not found: /nonexistent/drawio: .*set GFM2PDF_DRAWIO}, error.message)
        Gfm2Pdf::Drawio.executable = nil
        # script: same arguments, same output as draw.io
        out, err, status = drawio('export', 'diagrams.drawio', 'flow.svg', '--scale', '2', chdir: dir)
        assert(status.success?, err)
        assert_equal("diagrams.drawio -> flow.svg\n", out)
        assert_includes((dir / 'flow.svg').read, '--page-index 1 --scale 2 --output flow.svg diagrams.drawio')
        _out, err, status = drawio('export', 'diagrams.drawio', 'missing.svg', chdir: dir)
        refute(status.success?)
        assert_equal("tab not found: missing in diagrams.drawio\n", err)
      end
    end
  end

  def test_make_images_with_pdf_for_svg
    require_command('make')
    with_fixtures do |dir|
      (dir / 'Makefile').write(<<~MAKEFILE)
        DRAWIO_FILE = diagrams.drawio
        include #{ROOT}/drawio.mak
        show:
        \t@echo $(DRAWIO_IMAGES)
      MAKEFILE
      make = ->(*args) { Open3.capture2e('make', *args, chdir: dir.to_s) }
      out, status = make.call('show')
      assert(status.success?, out)
      assert_equal("topology.svg flow.svg topology.pdf flow.pdf\n", out)
      out, status = make.call('-n', 'topology.pdf')
      assert(status.success?, out)
      assert_match(%r{^ruby \S+/exe/gfm2pdf drawio export diagrams.drawio topology.pdf --scale 2$}, out)
      out, status = make.call('show', 'DRAWIO_FORMAT=png')
      assert(status.success?, out)
      assert_equal("topology.png flow.png\n", out)
    end
  end

  # With draw.io desktop: the PDF is cropped to the diagram, with the text of the HTML labels
  def test_export_pdf
    skip('draw.io desktop not found') if Gfm2Pdf::Drawio.executable.nil?
    require_command('pdfinfo')
    with_fixtures do |dir|
      _out, err, status = drawio('export', 'diagrams.drawio', 'topology.pdf', chdir: dir)
      assert(status.success?, err)
      pdf = dir / 'topology.pdf'
      assert_equal('Client ascli', pdf_text(pdf).strip)
      info, = Open3.capture2('pdfinfo', pdf.to_s)
      width = info[/^Page size:\s+([\d.]+)/, 1].to_f
      assert_operator(width, :<, 200, 'cropped to the diagram')
    end
  end
end
