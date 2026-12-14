# frozen_string_literal: true

require 'benchmark/ips'
require 'fixture'

SMALL = '1,2,3'
LARGE = (1..1000).to_a.join(',')
@input = '4,5,6'

Benchmark.ips do |x|
  x.config(time: 5, warmup: 2)
  x.report('parse: small') { Fixture.parse(SMALL) }
  x.report('parse: large') { Fixture.parse(LARGE) }
  x.report('parse: times') do |times|
    i = 0
    while i < times
      Fixture.parse(SMALL)
      i += 1
    end
  end
  x.report('parse: instance variable') { Fixture.parse(@input) }
  x.compare!
end
