# frozen_string_literal: true

require 'benchmark/ips'
require 'benchmark/memory'
require_relative 'support'

# The timing and the allocations of the same reports, which Duel defines once, as the plugin's own scripts do.
%i[ips memory].each do |type|
  Benchmark.public_send(type) do |x|
    x.report('shim: define 100 reports') { Bench.define(100) }
    x.report('shim: define 1,000 reports') { Bench.define(1_000) }
    x.report('shim: define 1,000 reports after 20 instance variables') { Bench.define(1_000, variables: 20) }
    x.compare!
  end
end
