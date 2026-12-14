# frozen_string_literal: true

require 'bundler/setup'
require_relative 'coverage_setup'

SimpleCov.start do
  enable_coverage :branch
  skip '/spec/'
  skip 'lib/duel/benchmark/version.rb'
  cover 'lib/**/*.rb'
end

require 'duel/benchmark'

RSpec.configure do |config|
  config.filter_run_when_matching :focus
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
end
