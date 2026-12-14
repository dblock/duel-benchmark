# frozen_string_literal: true

require 'spec_helper'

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
end
