# frozen_string_literal: true

require_relative 'test_helper'
require 'rubygems/package'

# Gem gfm2pdf: gfm2pdf.gemspec
class GemTest < Minitest::Test
  include TestHelper

  # The gem has the library, the command and the data it uses from Gfm2Pdf::ROOT, not the tests
  def test_gem_files
    skip('not a git clone') unless (ROOT / '.git').exist?
    Dir.mktmpdir('gem') do |dir|
      gem = Pathname.new(dir) / 'gfm2pdf.gem'
      _out, err, status = Open3.capture3('gem', 'build', (ROOT / 'gfm2pdf.gemspec').to_s, '--output', gem.to_s)
      assert(status.success?, err)
      spec = Gem::Package.new(gem.to_s).spec
      assert_equal(Gem::Version.new(Gfm2Pdf::VERSION), spec.version)
      assert_equal(['gfm2pdf'], spec.executables)
      files = %w[exe/gfm2pdf lib/gfm2pdf.rb lib/gfm2pdf/drawio.rb lib/gfm2pdf/cli.rb lib/pandoc.rb lib/drawio.rb pandoc.mak drawio.mak VERSION LICENSE common/defaults.yaml typst/report.typ]
      files.each { |file| assert_includes(spec.files, file) }
      Gfm2Pdf::DATA_FOLDERS.each do |folder|
        tracked = Open3.capture2('git', 'ls-files', folder, chdir: ROOT.to_s).first.lines(chomp: true)
        refute_empty(tracked)
        assert_empty(tracked - spec.files, folder)
      end
      assert_empty(spec.files.grep(%r{\Atest/}))
    end
  end
end
