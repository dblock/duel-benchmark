# frozen_string_literal: true

require 'benchmark/ips'
require 'benchmark/memory'
require 'fixture'

%i[ips memory].each do |type|
  Benchmark.public_send(type) do |x|
    x.report('memory: parse') { Fixture.parse('1,2,3') }
    x.compare!
  end
end
