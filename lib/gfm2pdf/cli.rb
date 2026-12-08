# frozen_string_literal: true

# Command line of the toolchain: exe/gfm2pdf, and lib/pandoc.rb run as a script (deprecated)

require_relative '../gfm2pdf'

module Gfm2Pdf
  # Command line, see README.md
  module Cli
    extend self

    # @param program [String] Name of the command, for the usage
    # @return [String] Usage
    def usage(program)
      <<~TEXT
        Usage: #{program} <command> [arguments]

        Commands:
          deps                           list the files the generated documents depend on, for make
          themes [<folder>...]           list the themes found in the folders (default: current directory): name, folder, outputs
          pdf <input.md> <output.pdf>    convert Markdown to PDF, engine from env var GFM2PDF_ENGINE: latex (default) or typst
          html <input.md> <output.html>  convert Markdown to HTML
          check-anchors <input.md>       check that internal links match a heading, on GitHub and in the PDF
          renumber-figures <input.md>    renumber the figures 1, 2, 3... and their mentions `Figure <number>`, in place
          version [<requirement>]        display the version, check that it meets the requirement, e.g. '~> 1.1'
          home                           display the folder of the toolchain, e.g. for GFM2PDF_HOME in a Makefile
          drawio list <file.drawio> <format>
                                         print the images of the tabs of a draw.io file, e.g. images/topology.svg
          drawio export <file.drawio> <image> [options]
                                         export the tab named like the image, in the format of its extension; options go
                                         to the draw.io CLI, e.g. --scale 2; a PDF is cropped to the diagram

        Env var GFM2PDF_THEME: theme folder (cover, fonts, ...) for deps, pdf and html, see README.md
        Env var GFM2PDF_MODE for pdf and html: build (default), check (a warning is an error, no output) or fix (renumber
        the figures of the Markdown file, then build)
        Env var GFM2PDF_DRAWIO: draw.io desktop executable (default: the one installed, or drawio in the PATH)
      TEXT
    end

    # Run a command, exit with status 1 and a message on error
    # @param argv    [Array<String>] Command and arguments
    # @param program [String]        Name of the command, for the usage
    def run(argv, program: 'gfm2pdf')
      command, *args = argv
      text = usage(program)
      begin
        case command
        when 'version'
          abort(text) if args.length > 1
          Gfm2Pdf.check_version(args.first) unless args.empty?
          puts(Gfm2Pdf::VERSION)
        when 'home' then args.empty? ? puts(Gfm2Pdf::ROOT) : abort(text)
        when 'deps' then args.empty? ? puts(Gfm2Pdf.dependencies.join(' ')) : abort(text)
        when 'themes'
          themes = args.empty? ? Gfm2Pdf.themes : Gfm2Pdf.themes(args)
          themes.each { |theme| puts([theme['name'], theme['folder'], theme['outputs'].join(',')].join("\t")) }
        when 'pdf' then args.length.eql?(2) ? Gfm2Pdf.markdown_to_pdf(md: args[0], pdf: args[1]) : abort(text)
        when 'html' then args.length.eql?(2) ? Gfm2Pdf.markdown_to_html(md: args[0], html: args[1]) : abort(text)
        when 'check-anchors' then args.length.eql?(1) ? Gfm2Pdf.check_markdown_anchors(Pathname.new(args[0])) : abort(text)
        when 'renumber-figures' then args.length.eql?(1) ? Gfm2Pdf.renumber_figures(args[0]) : abort(text)
        when 'drawio' then drawio(args, text)
        else abort(text)
        end
      rescue StandardError => e
        warn(e.backtrace.join("\n")) if ENV['DEBUG']
        # drawio: the message alone, as lib/drawio.rb
        abort(command.eql?('drawio') ? e.message : "Error: #{e.message}")
      end
    end

    private

    # @param args [Array<String>] Subcommand and arguments
    # @param text [String]        Usage
    def drawio(args, text)
      subcommand, *args = args
      case subcommand
      when 'list' then args.length.eql?(2) ? puts(Gfm2Pdf::Drawio.images(args[0], args[1])) : abort(text)
      when 'export'
        abort(text) if args.length < 2
        # make decides whether the image is up to date
        Gfm2Pdf::Drawio.export(args[0], args[1], args[2..], force: true)
        puts("#{args[0]} -> #{args[1]}")
      else abort(text)
      end
    end
  end
end
