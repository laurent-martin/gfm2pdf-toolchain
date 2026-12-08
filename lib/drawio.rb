#!/usr/bin/env ruby
# frozen_string_literal: true

# Deprecated since 1.1.0, kept for compatibility with 1.0: use Gfm2Pdf::Drawio (`require 'gfm2pdf/drawio'`) and the
# command `gfm2pdf drawio list|export`. Defines the top-level functions of 1.0 (tab_names, drawio_path, list_images,
# export_tab), with Gfm2Pdf::Drawio; run as a script, the commands list and export of 1.0.

require_relative 'gfm2pdf/drawio'

USAGE = <<~TEXT
  Usage:
    drawio.rb list <file.drawio> <format>             print the image paths, e.g. images/topology.svg
    drawio.rb export <file.drawio> <image> [options]  export the tab named like the image, in the format of its
                                                      extension; options go to the draw.io CLI, e.g. --scale 2;
                                                      a PDF is cropped to the diagram
TEXT

# Deprecated: Gfm2Pdf::Drawio::SVG_TEXT_WARNING
SVG_TEXT_WARNING = Gfm2Pdf::Drawio::SVG_TEXT_WARNING

# Deprecated: Gfm2Pdf::Drawio.tabs
# @return [Array<String>] Names of the tabs of a .drawio file, in order
def tab_names(drawio_file)
  Gfm2Pdf::Drawio.tabs(drawio_file)
end

# Deprecated: Gfm2Pdf::Drawio.executable
# @return [String, nil] Path of the draw.io desktop executable, nil if not found
def drawio_path
  Gfm2Pdf::Drawio.executable
end

# Deprecated: Gfm2Pdf::Drawio.images. Print the path of the image of each tab.
# @return [Array<String>] Names of the tabs
def list_images(drawio_file, format)
  Gfm2Pdf::Drawio.images(drawio_file, format).each { |image| puts(image) }
  tab_names(drawio_file)
end

# Deprecated: Gfm2Pdf::Drawio.export. Export the tab named like the image file, even if up to date; exit with a message
# if the tab or draw.io desktop is not found.
# @return [nil]
# @raise [RuntimeError] if draw.io fails, or does not write the image
def export_tab(drawio_file, image_file, *drawio_options)
  tab_name = File.basename(image_file, '.*')
  abort("tab not found: #{tab_name} in #{drawio_file}") unless tab_names(drawio_file).include?(tab_name)
  abort('draw.io desktop not found') if drawio_path.nil?
  Gfm2Pdf::Drawio.export(drawio_file, image_file, drawio_options, force: true)
  nil
end

if $PROGRAM_NAME == __FILE__
  command, *args = ARGV
  case command
  when 'list' then args.length.eql?(2) ? list_images(*args) : abort(USAGE)
  when 'export' then args.length >= 2 ? export_tab(*args) : abort(USAGE)
  else abort(USAGE)
  end
end
