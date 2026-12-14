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

  describe 'Benchmark.memory' do
    let(:job) { described_class::MemoryJob.new }

    it 'ignores a report and an item, which Duel measures as part of the benchmarks of the script' do
      expect([job.report('parse') { 1 }, job.item('parse') { 1 }]).to eq([nil, nil])
    end

    it 'ignores the calls that Duel does by itself' do
      expect(described_class::IGNORED.map { |name| job.public_send(name, 1, key: 2) }.uniq).to eq([nil])
    end

    it 'yields a job and returns it' do
      yielded = nil
      job = described_class.memory { |x| yielded = x }
      expect([yielded, job.class]).to eq([job, described_class::MemoryJob])
    end

    it 'works without a block' do
      expect(described_class.memory).to be_a(described_class::MemoryJob)
    end
  end

  describe '.ips' do
    def hooked(dsl, index = 0)
      context = Object.new
      context.instance_exec(&dsl.benchmarks.fetch(index)[:options].fetch(:setup))
      context
    end

    it 'yields a job and returns it' do
      yielded = nil
      job = described_class.ips(dsl) { |x| yielded = x }
      expect([yielded, job.class]).to eq([job, described_class::Job])
    end

    it 'works without a block' do
      expect(described_class.ips(dsl)).to be_a(described_class::Job)
    end

    it 'gives the reports the instance variables as they are when the block ends, as benchmark-ips runs them' do
      dsl.instance_variable_set(:@input, 'before')
      described_class.ips(dsl) do |x|
        x.report('parse') { 1 }
        dsl.instance_variable_set(:@input, 'after')
      end
      expect(hooked(dsl).instance_variable_get(:@input)).to eq('after')
    end

    it 'leaves out instance variables that are set after the block' do
      described_class.ips(dsl) { |x| x.report('parse') { 1 } }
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
    after do
      %i[ips memory].each { |name| Benchmark.singleton_class.send(:remove_method, name) if Benchmark.respond_to?(name) }
      described_class::FEATURES.each { |feature| $LOADED_FEATURES.delete(feature) }
    end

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

    it 'marks benchmark/ips and benchmark/memory as loaded once, however often it is installed' do
      2.times { described_class.install(dsl: dsl) }
      expect(described_class::FEATURES.map { |feature| $LOADED_FEATURES.count(feature) }).to eq([1, 1])
    end

    it 'defines Benchmark.memory, which yields a job that defines no benchmark' do
      described_class.install(dsl: dsl)
      yielded = nil
      Benchmark.memory(quiet: true) { |x| yielded = x.tap { |job| job.report('parse') { 1 } } }
      expect([yielded.class, dsl.benchmarks]).to eq([described_class::MemoryJob, []])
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

    it "keeps a script's own require from loading another benchmark/memory, and runs Benchmark.memory" do
      out, err, status = ruby(<<~RUBY)
        require 'duel/benchmark/shim'
        Duel::Benchmark::Shim.install
        puts require('benchmark/memory')
        Benchmark.memory { |x| x.report('one') { 1 }; x.compare! }
        puts 'done'
      RUBY
      expect([out, status.success?, err]).to eq(["false\ndone\n", true, ''])
    end
  end
end
