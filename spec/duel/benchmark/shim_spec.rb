# frozen_string_literal: true

require 'spec_helper'
require 'open3'
require 'rbconfig'

RSpec.describe Duel::Benchmark::Shim do
  let(:dsl) do
    Class.new do
      attr_reader :benchmarks

      def initialize
        @benchmarks = []
      end

      def duel(name, **options, &block)
        @benchmarks << { name: name, options: options, block: block }
      end
    end.new
  end

  let(:job) { described_class::Job.new(dsl) }

  describe 'Job#report' do
    it 'defines a benchmark of the label and the block' do
      block = proc { 1 }
      job.report('parse', &block)
      expect(dsl.benchmarks.map { |b| [b[:name], b[:block]] }).to eq([['parse', block]])
    end

    it 'names the benchmark by the label as a string' do
      job.report(:symbol) { 1 }
      expect(dsl.benchmarks.first[:name]).to eq('symbol')
    end

    it 'defines a benchmark with item as well' do
      job.item('parse') { 1 }
      expect(dsl.benchmarks.size).to eq(1)
    end

    it 'fails for a string of code, which Duel cannot run' do
      expect { job.report('parse', '1 + 1') }.to raise_error(ArgumentError, /give a block/)
    end

    it 'fails without a block' do
      expect { job.report('parse') }.to raise_error(ArgumentError, /give a block/)
    end

    it 'fails without a label' do
      expect { job.report { 1 } }.to raise_error(ArgumentError, /give a label/)
    end

    it "gives the benchmark a setup hook with the script's instance variables" do
      dsl.instance_variable_set(:@input, 'a,b')
      job.report('parse') { 1 }
      job.capture_instance_variables
      context = Object.new
      context.instance_exec(&dsl.benchmarks.first[:options].fetch(:setup))
      expect(context.instance_variable_get(:@input)).to eq('a,b')
    end

    it 'shares one hook, and so one copy of the instance variables, between the reports' do
      job.report('one') { 1 }
      job.report('two') { 1 }
      hooks = dsl.benchmarks.map { |b| b[:options].fetch(:setup) }
      expect(hooks.first).to equal(hooks.last)
    end
  end

  describe 'Labels' do
    let(:labels) { described_class::Labels.new }

    it 'lets the first kind of job claim a label, however often' do
      expect([labels.claim?('parse', :ips), labels.claim?('parse', :ips)]).to eq([true, true])
    end

    it 'leaves a label that another kind of job has claimed to it' do
      labels.claim?('parse', :ips)
      expect(labels.claim?('parse', :memory)).to be(false)
    end

    it 'keeps labels apart' do
      labels.claim?('parse', :ips)
      expect(labels.claim?('render', :memory)).to be(true)
    end
  end

  describe 'a job of another kind' do
    let(:labels) { described_class::Labels.new }
    let(:ips) { described_class::Job.new(dsl, kind: :ips, labels: labels) }
    let(:memory) { described_class::Job.new(dsl, kind: :memory, labels: labels) }

    it 'defines a benchmark for a report that nothing has defined' do
      memory.report('parse') { 1 }
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(['parse'])
    end

    it 'defines nothing for a report that another kind has defined, whichever comes first' do
      ips.report('parse') { 1 }
      memory.report('parse') { 1 }
      memory.report('render') { 1 }
      ips.report('render') { 1 }
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(%w[parse render])
    end

    it 'leaves a label that one kind defines twice to Duel, which refuses it' do
      memory.report('parse') { 1 }
      memory.report('parse') { 1 }
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(%w[parse parse])
    end

    it 'refuses an empty label, which benchmark-memory defaults to' do
      expect { memory.report('') { 1 } }.to raise_error(ArgumentError, 'report: give a label')
    end
  end

  describe '.run' do
    def hooked(dsl, index = 0)
      context = Object.new
      context.instance_exec(&dsl.benchmarks.fetch(index)[:options].fetch(:setup))
      context
    end

    it 'yields a job and returns it' do
      yielded = nil
      job = described_class.run(dsl) { |x| yielded = x }
      expect([yielded, job.class]).to eq([job, described_class::Job])
    end

    it 'works without a block' do
      expect(described_class.run(dsl)).to be_a(described_class::Job)
    end

    it 'gives the reports the instance variables as they are when the block ends, as benchmark-ips runs them' do
      dsl.instance_variable_set(:@input, 'before')
      described_class.run(dsl) do |x|
        x.report('parse') { 1 }
        dsl.instance_variable_set(:@input, 'after')
      end
      expect(hooked(dsl).instance_variable_get(:@input)).to eq('after')
    end

    it 'leaves out instance variables that are set after the block' do
      described_class.run(dsl) { |x| x.report('parse') { 1 } }
      dsl.instance_variable_set(:@late, 'late')
      expect(hooked(dsl).instance_variable_defined?(:@late)).to be(false)
    end
  end

  describe 'the calls that Duel does by itself' do
    described_class::IGNORED.each do |name|
      it "ignores #{name}" do
        expect(job.public_send(name, 1, key: 2)).to be_nil
      end
    end

    it 'defines no benchmark for them' do
      job.config(time: 5)
      job.compare!
      expect(dsl.benchmarks).to be_empty
    end
  end

  describe '.install in this process' do
    before { stub_const('Benchmark', Module.new) }

    after { described_class::FEATURES.each { |feature| $LOADED_FEATURES.delete(feature) } }

    it 'defines Benchmark.ips, yielding a job of the dsl, and returning it' do
      described_class.install(dsl: dsl)
      yielded = nil
      job = Benchmark.ips(5, time: 1) { |x| yielded = x }
      expect([yielded, job.class]).to eq([job, described_class::Job])
    end

    it 'defines Benchmark.ips for a call without a block' do
      described_class.install(dsl: dsl)
      expect(Benchmark.ips).to be_a(described_class::Job)
    end

    it 'keeps a Benchmark module that is defined already' do
      existing = Module.new
      stub_const('Benchmark', existing)
      described_class.install(dsl: dsl)
      expect(Benchmark).to equal(existing)
      expect(existing).to respond_to(:ips)
    end

    it 'defines the Benchmark module where there is none, as on Ruby 4 without the library' do
      hide_const('Benchmark')
      described_class.install(dsl: dsl)
      expect(Benchmark).to respond_to(:ips, :memory, :bm, :bmbm, :benchmark)
    end

    it 'marks benchmark/ips and benchmark/memory as loaded once, however often it is installed' do
      2.times { described_class.install(dsl: dsl) }
      expect(described_class::FEATURES.map { |feature| $LOADED_FEATURES.count(feature) }).to eq([1, 1])
    end

    it 'defines Benchmark.memory, which defines a benchmark for a report that Benchmark.ips has not' do
      described_class.install(dsl: dsl)
      Benchmark.ips { |x| x.report('parse') { 1 } }
      Benchmark.memory(quiet: true) do |x|
        x.report('parse') { 1 }
        x.report('memory only') { 1 }
        x.compare!
      end
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(['parse', 'memory only'])
    end

    it 'defines Benchmark.bm, bmbm and benchmark of the standard library, whose arguments it ignores' do
      described_class.install(dsl: dsl)
      Benchmark.bm(7) { |x| x.report('bm') { 1 } }
      Benchmark.bmbm(7) { |x| x.item('bmbm') { 1 } }
      Benchmark.benchmark(Benchmark::CAPTION, 7, Benchmark::FORMAT, 'total:') { |x| x.report('benchmark') { 1 } } if defined?(Benchmark::CAPTION)
      Benchmark.benchmark('', 7, '', 'total:') { |x| x.report('benchmark') { 1 } }
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(%w[bm bmbm benchmark])
    end

    it 'defines a report of the standard library once with the same report of the gems, in either order' do
      described_class.install(dsl: dsl)
      Benchmark.bm { |x| x.report('parse') { 1 } }
      Benchmark.ips { |x| x.report('parse') { 1 } }
      Benchmark.memory { |x| x.report('render') { 1 } }
      Benchmark.bmbm { |x| x.report('render') { 1 } }
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(%w[parse render])
    end

    it 'refuses a report of the standard library without a label, which it defaults to an empty one' do
      described_class.install(dsl: dsl)
      expect { Benchmark.bm { |x| x.report { 1 } } }.to raise_error(ArgumentError, 'report: give a label')
    end

    it 'keeps its calls when the standard library defines them again, as a script that requires it does' do
      described_class.install(dsl: dsl)
      Benchmark.define_singleton_method(:bm) { |*| raise 'the real Benchmark.bm ran' }
      Benchmark.bm { |x| x.report('parse') { 1 } }
      expect(dsl.benchmarks.map { |b| b[:name] }).to eq(['parse'])
    end

    it 'returns the module of its calls, whose removal puts Benchmark back' do
      Benchmark.define_singleton_method(:bm) { |*| :real }
      entry_points = described_class.install(dsl: dsl)
      during = Benchmark.bm.class
      entry_points.instance_methods(false).each { |name| entry_points.send(:remove_method, name) }
      expect([during, Benchmark.bm]).to eq([described_class::Job, :real])
    end

    it 'defaults to the dsl of the top level' do
      described_class.install
      expect(Benchmark.ips.instance_variable_get(:@dsl)).to equal(TOPLEVEL_BINDING.receiver)
    end
  end

  describe '.install' do
    let(:lib) { File.expand_path('../../../lib', __dir__) }

    def ruby(code)
      Open3.capture3(RbConfig.ruby, '--disable-gems', '-I', lib, '-e', code)
    end

    it 'defines Benchmark.ips without the benchmark library' do
      out, err, status = ruby(<<~RUBY)
        require 'duel/benchmark/shim'
        class Recorder; def duel(name, **, &) = puts("duel \#{name}"); end
        Duel::Benchmark::Shim.install(dsl: Recorder.new)
        Benchmark.ips { |x| x.config(time: 1); x.report('one') { 1 }; x.compare! }
      RUBY
      expect([out, status.success?, err]).to eq(["duel one\n", true, ''])
    end

    it "keeps a script's own require from loading another benchmark/ips" do
      out, err, status = ruby(<<~RUBY)
        require 'duel/benchmark/shim'
        Duel::Benchmark::Shim.install
        puts require('benchmark/ips')
      RUBY
      expect([out, status.success?, err]).to eq(["false\n", true, ''])
    end

    it 'marks benchmark/ips as loaded once' do
      out, = ruby(<<~RUBY)
        require 'duel/benchmark/shim'
        2.times { Duel::Benchmark::Shim.install }
        puts $LOADED_FEATURES.count('benchmark/ips.rb')
      RUBY
      expect(out).to eq("1\n")
    end

    it "keeps a script's own require from loading another benchmark/memory, and defines its reports" do
      out, err, status = ruby(<<~RUBY)
        require 'duel/benchmark/shim'
        class Recorder; def duel(name, **, &) = puts("duel \#{name}"); end
        Duel::Benchmark::Shim.install(dsl: Recorder.new)
        puts require('benchmark/memory')
        Benchmark.memory { |x| x.report('one') { 1 }; x.compare! }
      RUBY
      expect([out, status.success?, err]).to eq(["false\nduel one\n", true, ''])
    end
  end
end
