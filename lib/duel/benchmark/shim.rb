# frozen_string_literal: true

module Duel
  module Benchmark
    # A stand-in for Benchmark.ips of benchmark-ips, Benchmark.memory of benchmark-memory and Benchmark.bm,
    # bmbm and benchmark of the standard library, which define each report as a Duel benchmark.
    module Shim
      # Calls of benchmark-ips that Duel does by itself: settings, and the output of a run.
      IGNORED = %i[
        config warmup warmup= time time= iterations iterations= quiet quiet= suite suite=
        compare! hold! json! save! stats stats=
      ].freeze

      # The labels of the benchmarks that the jobs of a script have defined, and by which kind of job
      # (:ips, :memory or :stdlib). Scripts often run one set of reports through several gems, as in
      # %i[ips memory].each { |type| Benchmark.public_send(type) { ... } }, so a label that another kind of
      # job has defined is the same benchmark, and Duel measures it once. A label that a job of the same
      # kind defines twice goes to Duel, which refuses it as a duplicate.
      class Labels
        def initialize
          @kinds = {}
        end

        # Whether the job of +kind+ should define the benchmark of +label+, and takes the label if so.
        def claim?(label, kind)
          @kinds[label] ||= kind
          @kinds[label] == kind
        end
      end

      # What Benchmark.ips, memory, bm, bmbm and benchmark yield. It defines a benchmark for each report, and ignores
      # the rest.
      class Job
        def initialize(dsl, kind: :ips, labels: Labels.new)
          @dsl = dsl
          @kind = kind
          @labels = labels
          @variables = {}
          @inherit = inherit_instance_variables
        end

        # Defines a benchmark named +label+ from the block, which Duel runs once per iteration or,
        # given a parameter, once per sample with the iterations, as benchmark-ips does. A report that
        # another kind of job has defined already is the same benchmark, and defines nothing.
        def report(label = nil, str = nil, &block)
          raise ArgumentError, "report #{label.inspect}: give a block, as Duel can't run a string" if str || !block
          raise ArgumentError, 'report: give a label' if label.nil? || label.to_s.empty?

          name = label.to_s
          @dsl.duel(name, setup: @inherit, &block) if @labels.claim?(name, @kind)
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

      # Runs a block of Benchmark.ips, memory, bm, bmbm or benchmark of a script on a job of +dsl+, and captures the
      # instance variables.
      def self.run(dsl, kind: :ips, labels: Labels.new, &block)
        job = Job.new(dsl, kind: kind, labels: labels)
        block&.call(job)
        job.capture_instance_variables
      end

      # What install marks as loaded, so that a script's own require does not replace the shim with the
      # gems', installed or not.
      FEATURES = %w[benchmark/ips.rb benchmark/memory.rb].freeze

      # The calls of Benchmark that define benchmarks, by the kind of job they run. Each report is a
      # benchmark that Duel can run and measure. benchmark-perf, benchmark-malloc and the like have no labeled
      # reports, or take a string, and are not here.
      ENTRY_POINTS = { ips: %i[ips], memory: %i[memory], stdlib: %i[bm bmbm benchmark] }.freeze

      # Defines Benchmark.ips and Benchmark.memory, of benchmark-ips and benchmark-memory, and Benchmark.bm,
      # bmbm and benchmark, of the standard library, and marks benchmark/ips and benchmark/memory as loaded.
      # They are in a module that Benchmark's singleton class prepend, so that the real library, which a
      # script may load later, does not define them over again. Ruby 4 has no benchmark library to require,
      # so this defines the module, which a script that loads the library later reopens. It returns the
      # module, whose methods can be removed to put Benchmark back.
      def self.install(dsl: TOPLEVEL_BINDING.receiver)
        Object.const_set(:Benchmark, Module.new) unless Object.const_defined?(:Benchmark)
        entry_points = entry_points(dsl, Labels.new)
        ::Benchmark.singleton_class.prepend(entry_points)
        FEATURES.each { |feature| $LOADED_FEATURES << feature unless $LOADED_FEATURES.include?(feature) }
        entry_points
      end

      # A module of the calls of ENTRY_POINTS, which run their blocks on jobs of +dsl+ that share +labels+.
      def self.entry_points(dsl, labels)
        Module.new.tap do |entry_points|
          ENTRY_POINTS.each do |kind, names|
            names.each do |name|
              entry_points.define_method(name) { |*_args, **_options, &block| Shim.run(dsl, kind: kind, labels: labels, &block) }
            end
          end
        end
      end
    end
  end
end
