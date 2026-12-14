# frozen_string_literal: true

require 'benchmark'
require 'fixture'

Benchmark.bm(12) do |x|
  x.report('stdlib: bm parse') { Fixture.parse('1,2,3') }
end

Benchmark.bmbm do |x|
  x.report('stdlib: bmbm parse') { Fixture.parse('1,2,3') }
end
