# frozen_string_literal: true

require_relative 'lib/duel/benchmark/version'

Gem::Specification.new do |spec|
  spec.name = 'duel-benchmark'
  spec.version = Duel::Benchmark::VERSION
  spec.authors = ['Daniel Doubrovkine']
  spec.summary = 'Run existing benchmark-ips scripts as Duel benchmarks'
  spec.description = 'A Duel plugin: c.use :benchmark, scripts: runs benchmark-ips scripts, unchanged, as Duel benchmarks.'
  spec.homepage = 'https://github.com/dblock/duel-benchmark'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.3'
  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/master/CHANGELOG.md",
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'rubygems_mfa_required' => 'true'
  }
  spec.files = Dir['lib/**/*.rb', 'LICENSE', 'README.md', 'CHANGELOG.md']
  spec.require_paths = ['lib']
  spec.add_dependency 'duel', '~> 0.3.2'
end
