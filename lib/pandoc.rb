#!/usr/bin/env ruby
# frozen_string_literal: true

# Deprecated since 1.1.0, kept for compatibility with 1.0: use lib/gfm2pdf.rb (`require 'gfm2pdf'`) and the command
# gfm2pdf (exe/gfm2pdf). Loading this file loads Gfm2Pdf; run as a script (`ruby lib/pandoc.rb <command> ...`), it runs
# the commands of gfm2pdf, see README.md.

require_relative 'gfm2pdf'

if __FILE__ == $PROGRAM_NAME
  require_relative 'gfm2pdf/cli'
  Gfm2Pdf::Cli.run(ARGV, program: File.basename($PROGRAM_NAME))
end
