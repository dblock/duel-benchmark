# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'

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
