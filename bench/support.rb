# frozen_string_literal: true

require 'duel/benchmark'

# What the scripts in bench/ share. Their numbers are the plugin's own: defining reports, and claiming labels.
module Bench
  # A stand-in for the top-level DSL of a Duel worker, with +variables+ instance variables like a script that
  # sets them above its reports.
  class Recorder
    def initialize(variables)
      variables.times { |i| instance_variable_set(:"@variable_#{i}", "value #{i}") }
    end

    def duel(_name, **_options, &); end
  end

  # The same labels in every run.
  LABELS = Array.new(1_000) { |i| "area #{i % 20}: report #{i}" }.freeze

  # Defines +count+ reports through the shim, as a script of that many reports does in a Duel worker.
  def self.define(count, variables: 0)
    Duel::Benchmark::Shim.run(Recorder.new(variables)) do |job|
      LABELS.first(count).each { |label| job.report(label) { 1 } }
    end
  end

  # Claims every label for one kind of job, and then for the other, as a script that runs its reports through
  # benchmark-ips and benchmark-memory does.
  def self.claim(kinds: %i[ips memory])
    labels = Duel::Benchmark::Shim::Labels.new
    kinds.each { |kind| LABELS.each { |label| labels.claim?(label, kind) } }
  end
end
