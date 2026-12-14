# frozen_string_literal: true

require 'benchmark/memory'
require_relative 'support'

# Reports that only benchmark-memory has, which Duel defines as benchmarks of their own.
Benchmark.memory do |x|
  x.report('labels: claim 1,000 labels for one kind of job') { Bench.claim(kinds: %i[ips]) }
  x.report('labels: claim 1,000 labels for two kinds of job') { Bench.claim }
  x.compare!
end
