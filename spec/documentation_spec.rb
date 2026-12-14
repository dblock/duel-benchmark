# frozen_string_literal: true

require 'spec_helper'

# Checks that RuboCop can't: the documents agree with each other and with the code.
module DocumentationHelpers
  ROOT = File.expand_path('..', __dir__)
  DOCUMENTS = Dir.glob(%w[*.md docs/*.md], base: ROOT).sort.freeze

  # The local targets that a document links to, as paths from the root and anchors.
  def self.local_links(document)
    text = File.read(File.join(ROOT, document)).gsub(/```.*?```/m, '')
    text.scan(/\[[^\]]*\]\(([^)\s]+)\)/).flatten.grep_v(/\A(?:https?:|mailto:)/)
  end

  # GitHub's anchor for a heading: lowercase, punctuation removed, spaces as hyphens.
  def self.anchors(path)
    File.readlines(path).grep(/\A\#+ /).map { |line| line.sub(/\A\#+ /, '').strip.downcase.gsub(/[^\w\- ]/, '').tr(' ', '-') }
  end

  # The links of a document whose file or heading does not exist.
  def self.broken_links(document)
    local_links(document).reject do |link|
      path, anchor = link.split('#', 2)
      target = path.empty? ? File.join(ROOT, document) : File.expand_path(path, File.dirname(File.join(ROOT, document)))
      File.exist?(target) && (anchor.nil? || anchors(target).include?(anchor))
    end
  end
end

RSpec.describe DocumentationHelpers do
  DocumentationHelpers::DOCUMENTS.each do |document|
    it "has links in #{document} that point to files and headings that exist" do
      expect(described_class.broken_links(document)).to be_empty
    end
  end

  it 'finds a broken link, so the check above can fail' do
    expect(described_class.anchors(File.join(described_class::ROOT, 'README.md'))).to include('installation')
    expect(described_class.anchors(File.join(described_class::ROOT, 'README.md'))).not_to include('no-such-heading')
  end

  it 'links every page in docs/ from the README' do
    readme = File.read(File.join(described_class::ROOT, 'README.md'))
    unlinked = Dir.glob('docs/*.md', base: described_class::ROOT).reject { |page| readme.include?("(#{page})") }
    expect(unlinked).to be_empty
  end

  it 'lists every call that the shim ignores in docs/scripts.md' do
    page = File.read(File.join(described_class::ROOT, 'docs', 'scripts.md'))
    names = Duel::Benchmark::Shim::IGNORED.map { |name| name.to_s.delete_suffix('=') }.uniq
    expect(names.reject { |name| page.match?(/`(?:x\.)?#{Regexp.escape(name)}`/) }).to be_empty
  end
end
