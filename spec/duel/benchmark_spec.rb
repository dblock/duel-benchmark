# frozen_string_literal: true

require 'spec_helper'
require 'open3'
require 'rbconfig'

RSpec.describe Duel::Benchmark do
  it 'has a version' do
    expect(Duel::Benchmark::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end

  it 'registers the plugin with Duel' do
    expect(Duel.plugins.fetch(:benchmark)).to equal(described_class)
  end

  describe '.configure' do
    let(:config) { Struct.new(:benchmarks).new('duel/**/*_duel.rb') }

    before { allow(Duel::Benchmark::Shim).to receive(:install) }

    it 'adds a glob to the benchmark files, and installs the shim' do
      described_class.configure(config, scripts: 'bench/**/*.rb')
      expect(config.benchmarks).to eq(['duel/**/*_duel.rb', 'bench/**/*.rb'])
      expect(Duel::Benchmark::Shim).to have_received(:install)
    end

    it 'adds a list of globs' do
      described_class.configure(config, scripts: ['bench/*.rb', 'perf/*.rb'])
      expect(config.benchmarks).to eq(['duel/**/*_duel.rb', 'bench/*.rb', 'perf/*.rb'])
    end

    it 'returns the scripts' do
      expect(described_class.configure(config, scripts: 'bench/*.rb')).to eq('bench/*.rb')
    end
  end

  describe 'dependencies' do
    let(:lib) { File.expand_path('../../lib', __dir__) }

    it 'depends on Duel alone, so that a project does not get the gems of the scripts it runs' do
      gemspec = Gem::Specification.load(File.expand_path('../../duel-benchmark.gemspec', __dir__))
      expect(gemspec.runtime_dependencies.map(&:name)).to eq(['duel'])
    end

    it 'loads none of the gems of the scripts, with them in the bundle or not' do
      out, err, status = Open3.capture3(RbConfig.ruby, '-I', lib, '-e', <<~RUBY)
        require 'duel/benchmark'
        Duel::Benchmark::Shim.install(dsl: Object.new)
        puts $LOADED_FEATURES.grep(%r{benchmark-(ips|memory)|benchmark/(ips|memory)\\.rb\\z}).map { |f| File.basename(f) }.sort
      RUBY
      expect([out, status.success?, err]).to eq(["ips.rb\nmemory.rb\n", true, ''])
    end
  end
end
