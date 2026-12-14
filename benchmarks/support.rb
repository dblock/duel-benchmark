# frozen_string_literal: true

require 'bundler/setup'
require 'benchmark/ips'
require 'fileutils'
require 'tmpdir'
require 'duel/benchmark'

module Benchmarks
  # A stand-in for the top-level DSL of a Duel worker, which records the benchmarks defined on it.
  class Recorder
    attr_reader :names

    def initialize(variables)
      @names = []
      variables.times { |i| instance_variable_set(:"@variable_#{i}", "value #{i}") }
    end

    def duel(name, **_options, &)
      @names << name
    end
  end

  # Whether this is the quick profile, which uses fewer sizes and less time.
  def self.quick? = ENV.key?('QUICK')

  # The numbers of reports to measure.
  def self.sizes = quick? ? [100, 1_000] : [100, 1_000, 5_000]

  # Seconds to warm up, and to measure, each report.
  def self.timing = quick? ? { warmup: 0.5, time: 1 } : { warmup: 2, time: 5 }

  # Deterministic labels: the same for every run, as a seeded generator makes them.
  def self.labels(count, seed: 42)
    random = Random.new(seed)
    Array.new(count) { |i| "area #{random.rand(20)}: report #{i}" }
  end

  # The source of an ips script of +count+ reports and +variables+ instance variables set above them.
  def self.script(count, variables: 0)
    lines = ["require 'benchmark/ips'", '']
    variables.times { |i| lines << "@variable_#{i} = 'value #{i}'" }
    lines << 'Benchmark.ips do |x|'
    lines << '  x.config(time: 5, warmup: 2)'
    labels(count).each { |label| lines << "  x.report(#{label.inspect}) { 1 + 1 }" }
    lines << '  x.compare!'
    lines << 'end'
    "#{lines.join("\n")}\n"
  end

  # Raises unless +recorder+ saw exactly +count+ distinct benchmarks, so that a benchmark can't time broken behavior.
  def self.check!(recorder, count)
    return if recorder.names.size == count && recorder.names.uniq.size == count

    raise "expected #{count} distinct benchmarks, got #{recorder.names.size} (#{recorder.names.uniq.size} distinct)"
  end

  # Benchmark.ips of the gem, which measures this very run.
  REAL_IPS = Benchmark.singleton_class.instance_method(:ips)

  # Runs the block with Benchmark.ips of the shim in place of the gem's, and puts the gem's back after.
  def self.with_shim(recorder)
    Duel::Benchmark::Shim.install(dsl: recorder)
    yield
  ensure
    Benchmark.singleton_class.define_method(:ips, REAL_IPS)
  end
end
