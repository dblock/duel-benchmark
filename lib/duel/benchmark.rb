# frozen_string_literal: true

require 'duel'
require_relative 'benchmark/version'
require_relative 'benchmark/shim'

module Duel
  # Runs existing benchmark-ips scripts as Duel benchmarks.
  #
  #   # .duel.rb
  #   Duel.configure { |c| c.use :benchmark, scripts: 'bench/**/*.rb' }
  module Benchmark
    Duel.plugin(:benchmark, self)

    # Adds the +scripts+ (a glob, from the project's root, or a list of them) to Duel's benchmark files,
    # and installs the shim that defines Benchmark.ips in the worker that loads them.
    def self.configure(config, scripts:)
      config.benchmarks = Duel::Config.list(config.benchmarks) + Duel::Config.list(scripts)
      Shim.install
      scripts
    end
  end
end
