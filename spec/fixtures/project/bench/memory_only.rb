# frozen_string_literal: true

require 'benchmark/memory'
require 'fixture'

Benchmark.memory do |x|
  x.report('memory only: parse') { Fixture.parse('1,2,3') }
  x.compare!
end
