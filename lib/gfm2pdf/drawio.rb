# frozen_string_literal: true

# Export the tabs of a draw.io file as images: one image per tab, next to the file, named after the tab.
# Command line: `gfm2pdf drawio` (exe/gfm2pdf), make rules: drawio.mak. Loads alone (`require 'gfm2pdf/drawio'`), or
# with gfm2pdf.rb.

require 'open3'
require 'pathname'
require 'rexml/document'

module Gfm2Pdf
  # Export of draw.io diagrams with draw.io desktop, see README.md
  module Drawio
    # Link added by draw.io at the end of SVG exports with HTML labels: "Text is not SVG - cannot display".
    # Renderers without foreignObject support display it, e.g. librsvg used for the PDF.
    SVG_TEXT_WARNING = %r{<switch><g requiredFeatures="[^"]*"/><a [^>]*svg-export-text-problems[^>]*>.*?</switch>}m
    # Options of the draw.io CLI, as `DRAWIO_OPTIONS` of drawio.mak
    DEFAULT_OPTIONS = %w[--scale 2].freeze

    extend self

    # @param path [String, nil] draw.io desktop executable, nil for the default one, see #executable
    attr_writer :executable

    # @return [String, nil] draw.io desktop executable: set by `executable=`, else env var `GFM2PDF_DRAWIO`, else the
    #   application installed (macOS, Windows) or `drawio` in the PATH, nil if not found
    def executable
      return @executable if @executable
      env = ENV.fetch('GFM2PDF_DRAWIO', '')
      return env unless env.empty?
      candidates =
        case RUBY_PLATFORM
        when /darwin/ then ['/Applications/draw.io.app/Contents/MacOS/draw.io']
        when /mswin|mingw|cygwin/ then ['C:\Program Files\draw.io\draw.io.exe']
        else []
        end
      candidates += ENV.fetch('PATH', '').split(File::PATH_SEPARATOR).map { |dir| File.join(dir, 'drawio') }
      candidates.find { |path| File.executable?(path) }
    end

    # @param file [String, Pathname] draw.io file
    # @return [Array<String>] Names of its tabs, in order
    def tabs(file)
      REXML::Document.new(File.read(file, encoding: Encoding::UTF_8)).get_elements('//diagram').map { |diagram| diagram.attributes['name'] }
    end

    # @param file    [String, Pathname]        draw.io file
    # @param formats [Array<String>, String]   Image formats, e.g. `svg`, `pdf`
    # @return [Array<Pathname>] One image per format and tab, in this order: next to the file, named after the tab
    def images(file, formats)
      folder = Pathname.new(file).dirname
      names = tabs(file)
      Array(formats).flat_map { |format| names.map { |name| folder + "#{name}.#{format}" } }
    end

    # @param file  [String, Pathname] draw.io file
    # @param image [String, Pathname] Image of a tab
    # @return [Boolean] true if the image exists and is not older than the draw.io file
    def uptodate?(file, image)
      image = Pathname.new(image)
      image.exist? && image.mtime >= File.mtime(file)
    end

    # Export the tab named like the image, in the format of its extension. A PDF is cropped to the diagram, the
    # warning link of draw.io is removed from an SVG.
    # @param file    [String, Pathname] draw.io file
    # @param image   [String, Pathname] Image, e.g. `images/topology.svg` for tab `topology`
    # @param options [Array<String>]    Options of the draw.io CLI
    # @param force   [Boolean]          Export even if the image is up to date
    # @return [Boolean] true if exported, false if the image is up to date, see #uptodate?
    # @raise [ArgumentError] if the draw.io file has no such tab
    # @raise [RuntimeError] if draw.io desktop is not found, fails, or does not write the image
    def export(file, image, options = DEFAULT_OPTIONS, force: false)
      file = Pathname.new(file)
      image = Pathname.new(image)
      tab = image.basename('.*').to_s
      # Page indexes are 0-based (an index out of range silently selects the last page)
      index = tabs(file).index(tab)
      raise ArgumentError, "tab not found: #{tab} in #{file}" if index.nil?
      return false if !force && uptodate?(file, image)
      drawio = executable
      raise 'draw.io desktop not found: install it, or set GFM2PDF_DRAWIO' if drawio.nil?
      # A PDF has a page size, an image has the size of the diagram
      options += ['--crop'] if image.extname.eql?('.pdf')
      # Removed first: draw.io may exit 0 without writing the image, e.g. "Error: Export failed" on an empty tab
      image.delete if image.exist?
      command = [drawio, '--export', '--page-index', index.to_s, *options, '--output', image.to_s, file.to_s]
      begin
        out, status = Open3.capture2e(*command.map(&:to_s))
      rescue SystemCallError => e
        raise "draw.io desktop not found: #{drawio}: #{e.message}, install it, or set GFM2PDF_DRAWIO"
      end
      # draw.io files, SVG images and the output of draw.io are UTF-8, whatever the locale
      out = out.force_encoding(Encoding::UTF_8).scrub
      raise "#{command.join(' ')}: failed: #{out.strip}" unless status.success?
      raise "draw.io did not write #{image}: #{out.strip}" unless image.exist?
      image.write(image.read(encoding: Encoding::UTF_8).sub(SVG_TEXT_WARNING, '')) if image.extname.eql?('.svg')
      true
    end
  end
end
