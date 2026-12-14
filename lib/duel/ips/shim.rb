# frozen_string_literal: true

module Duel
  module Ips
    # A stand-in for Benchmark.ips of benchmark-ips, which defines each report as a Duel benchmark.
    module Shim
      # Calls of benchmark-ips that Duel does by itself: settings, and the output of a run.
      IGNORED = %i[
        config warmup warmup= time time= iterations iterations= quiet quiet= suite suite=
        compare! hold! json! save! stats stats=
      ].freeze

      # What Benchmark.ips yields. It defines a benchmark for each report, and ignores the rest.
      class Job
        def initialize(dsl)
          @dsl = dsl
          @variables = {}
          @inherit = inherit_instance_variables
        end

        # Defines a benchmark named +label+ from the block, which Duel runs once per iteration or,
        # given a parameter, once per sample with the iterations, as benchmark-ips does.
        def report(label = nil, str = nil, &block)
          raise ArgumentError, "report #{label.inspect}: give a block, as Duel can't run a string" if str || !block
          raise ArgumentError, 'report: give a label' if label.nil?

          @dsl.duel(label.to_s, setup: @inherit, &block)
        end
        alias item report

        IGNORED.each { |name| define_method(name) { |*, **| nil } }

        # Takes the instance variables of the script as they are now, for the hook of every report. Like
        # benchmark-ips, which runs the reports once the block of Benchmark.ips is done, the reports see
        # them as they are then. One copy serves all reports, so a script of many reports copies them once.
        def capture_instance_variables
          @variables.replace(@dsl.instance_variables.to_h { |name| [name, @dsl.instance_variable_get(name)] })
          self
        end

        private

        # A benchmark's block runs on a context of Duel's, not on main, so the instance variables that a
        # script sets above its Benchmark.ips would be nil in it. This hook runs in the context and
        # sets the captured ones there.
        def inherit_instance_variables
          variables = @variables
          -> { variables.each { |name, value| instance_variable_set(name, value) } }
        end
      end

      # Runs a Benchmark.ips block of a script on a job of +dsl+, and captures the instance variables.
      def self.ips(dsl, &block)
        job = Job.new(dsl)
        block&.call(job)
        job.capture_instance_variables
      end

      # Defines Benchmark.ips, and marks benchmark/ips as loaded so that a script's own require does not
      # replace it with the gem's, installed or not. Ruby 4 has no benchmark library to require, so this
      # defines the module, which a script that loads the library later reopens.
      def self.install(dsl: TOPLEVEL_BINDING.receiver)
        Object.const_set(:Benchmark, Module.new) unless Object.const_defined?(:Benchmark)
        Benchmark.define_singleton_method(:ips) { |*_args, **_options, &block| Shim.ips(dsl, &block) }
        $LOADED_FEATURES << 'benchmark/ips.rb' unless $LOADED_FEATURES.include?('benchmark/ips.rb')
      end
    end
  end
end
