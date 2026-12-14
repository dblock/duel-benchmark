# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'

require 'ruby-gem-release/workflow/ruby_gem'
require 'ruby-gem-release/changelog'

# Releases run through the Release workflow on GitHub Actions, so the local Bundler release tasks abort.
%w[release release:rubygem_push release:source_control_push].each do |name|
  Rake::Task[name].clear
  desc 'Disabled: releases run through GitHub Actions'
  task(name) { abort "#{name} is disabled; releases run through GitHub Actions" }
end

RubyGemRelease::Workflow::RubyGem.new(
  version: RubyGemRelease::Version::RubyConstant.new(path: 'lib/duel/benchmark/version.rb', constant: 'VERSION'),
  changelog: RubyGemRelease::Changelog::Intridea.new
).install_tasks

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

desc 'Benchmark the shim and a real duel (QUICK=1 for the quick profile)'
task :bench do
  %w[shim end_to_end].each { |name| sh RbConfig.ruby, "benchmarks/#{name}.rb" }
end

namespace :bench do
  desc 'The quick profile of the benchmarks'
  task :quick do
    ENV['QUICK'] = '1'
    Rake::Task[:bench].invoke
  end
end

task default: %i[spec rubocop]
