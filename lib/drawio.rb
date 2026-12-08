#!/usr/bin/env ruby
# frozen_string_literal: true

# Export the tabs of a draw.io file as images: one image per tab, next to the file, named after the tab.
# Make rules using it: drawio.mak. Loads with or without lib/pandoc.rb.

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
      REXML::Document.new(File.read(file)).get_elements('//diagram').map { |diagram| diagram.attributes['name'] }
    end

    # @param file    [String, Pathname]        draw.io file
    # @param formats [Array<String>, String]   Image formats, e.g. `svg`, `pdf`
    # @return [Array<Pathname>] One image per format and tab, in this order: next to the file, named after the tab
    def images(file, formats)
      folder = Pathname.new(file).dirname
      names = tabs(file)
      Array(formats).flat_map { |format| names.map { |name| folder + "#{name}.#{format}" } }
    end

    # Export the tab named like the image, in the format of its extension. A PDF is cropped to the diagram, the
    # warning link of draw.io is removed from an SVG.
    # @param file    [String, Pathname] draw.io file
    # @param image   [String, Pathname] Image, e.g. `images/topology.svg` for tab `topology`
    # @param options [Array<String>]    Options of the draw.io CLI
    # @param force   [Boolean]          Export even if the image is up to date
    # @return [Boolean] true if exported, false if the image is up to date: not older than the draw.io file
    # @raise [ArgumentError] if the draw.io file has no such tab
    # @raise [RuntimeError] if draw.io desktop is not found or fails
    def export(file, image, options = DEFAULT_OPTIONS, force: false)
      file = Pathname.new(file)
      image = Pathname.new(image)
      tab = image.basename('.*').to_s
      # Page indexes are 0-based (an index out of range silently selects the last page)
      index = tabs(file).index(tab)
      raise ArgumentError, "tab not found: #{tab} in #{file}" if index.nil?
      return false if !force && image.exist? && image.mtime >= file.mtime
      drawio = executable
      raise 'draw.io desktop not found: install it, or set GFM2PDF_DRAWIO' if drawio.nil?
      # A PDF has a page size, an image has the size of the diagram
      options += ['--crop'] if image.extname.eql?('.pdf')
      command = [drawio, '--export', '--page-index', index.to_s, *options, '--output', image.to_s, file.to_s]
      begin
        out, status = Open3.capture2e(*command.map(&:to_s))
      rescue SystemCallError => e
        raise "draw.io desktop not found: #{drawio}: #{e.message}, install it, or set GFM2PDF_DRAWIO"
      end
      raise "#{command.join(' ')}: failed: #{out.strip}" unless status.success?
      image.write(image.read.sub(SVG_TEXT_WARNING, '')) if image.extname.eql?('.svg')
      true
    end
  end
end

if $PROGRAM_NAME == __FILE__
  usage = <<~TEXT
    Usage:
      drawio.rb list <file.drawio> <format>             print the image paths, e.g. images/topology.svg
      drawio.rb export <file.drawio> <image> [options]  export the tab named like the image, in the format of its
                                                        extension; options go to the draw.io CLI, e.g. --scale 2;
                                                        a PDF is cropped to the diagram

    Env var GFM2PDF_DRAWIO: draw.io desktop executable (default: the one installed, or drawio in the PATH)
  TEXT
  command, *args = ARGV
  begin
    case command
    when 'list' then args.length.eql?(2) ? puts(Gfm2Pdf::Drawio.images(args[0], args[1])) : abort(usage)
    when 'export'
      abort(usage) if args.length < 2
      # make decides whether the image is up to date
      Gfm2Pdf::Drawio.export(args[0], args[1], args[2..], force: true)
      puts("#{args[0]} -> #{args[1]}")
    else abort(usage)
    end
  rescue StandardError => e
    abort(e.message)
  end
end
