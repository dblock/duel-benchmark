# frozen_string_literal: true

require 'spec_helper'
require 'fileutils'
require 'open3'
require 'tmpdir'

# Runs a real duel, which measures a project's two commits in worker processes.
RSpec.describe 'duel with benchmark-ips scripts' do
  let(:root) { File.expand_path('../..', __dir__) }
  let(:fixture) { File.join(root, 'spec', 'fixtures', 'project') }
  let(:env) { { 'BUNDLE_GEMFILE' => File.join(root, 'Gemfile') } }

  def git(dir, *args)
    out, status = Open3.capture2e('git', '-c', 'user.name=Test', '-c', 'user.email=test@example.com', *args, chdir: dir)
    raise "git #{args.join(' ')}: #{out}" unless status.success?
  end

  def duel(dir, *args)
    Open3.capture3(env, 'bundle', 'exec', 'duel', '--base', 'base', '--processes', '5', '--limit', '1.5', *args, chdir: dir)
  end

  def project(dir)
    FileUtils.cp_r(Dir.children(fixture).map { |name| File.join(fixture, name) }, dir)
    FileUtils.mv(File.join(dir, 'duel.rb'), File.join(dir, '.duel.rb'))
    git(dir, 'init', '-q', '-b', 'master')
    git(dir, 'add', '-A')
    git(dir, 'commit', '-qm', 'base')
    git(dir, 'branch', 'base')
    File.write(File.join(dir, 'lib', 'fixture.rb'), "# changed\n", mode: 'a')
    git(dir, 'commit', '-qam', 'change')
  end

  it 'runs each report of an unchanged script as a benchmark, with benchmark-ips installed' do
    Dir.mktmpdir do |dir|
      project(dir)
      out, err, status = duel(dir)
      expect(status).to be_success, "#{out}\n#{err}"
      expect(out).to include('with plugins benchmark', 'parse: small', 'parse: large', 'parse: times', 'parse: instance variable')
      expect(out).to include('8 benchmarks', '0 regressed', '0 errors')
    end
  end

  it 'does not run benchmark-memory, and measures its report once, with the report of benchmark-ips' do
    Dir.mktmpdir do |dir|
      project(dir)
      out, err, status = duel(dir, '--filter', '^memory:')
      expect(status).to be_success, "#{out}\n#{err}"
      expect(out).to include('memory: parse', '1 benchmark in')
      expect(out).not_to include('memsize')
    end
  end

  it 'defines a benchmark for the report of a script that only has benchmark-memory' do
    Dir.mktmpdir do |dir|
      project(dir)
      out, err, status = duel(dir, '--filter', '^memory only:')
      expect(status).to be_success, "#{out}\n#{err}"
      expect(out).to include('memory only: parse', '1 benchmark in')
      expect(out).not_to include('memsize')
    end
  end

  it 'runs the reports of Benchmark.bm and bmbm as benchmarks, with the standard library required as scripts do' do
    Dir.mktmpdir do |dir|
      project(dir)
      out, err, status = duel(dir, '--filter', '^stdlib:')
      expect(status).to be_success, "#{out}\n#{err}"
      expect(out).to include('stdlib: bm parse', 'stdlib: bmbm parse', '2 benchmarks in')
      expect(out).not_to include('user     system')
    end
  end

  it 'fails a report that got slower' do
    Dir.mktmpdir do |dir|
      project(dir)
      File.write(File.join(dir, 'lib', 'fixture.rb'), <<~RUBY)
        module Fixture
          def self.parse(text)
            2_000.times { |i| i * i }
            text.split(',').map(&:to_i)
          end
        end
      RUBY
      git(dir, 'commit', '-qam', 'slower')
      # A time limit ends Duel's re-measuring of a slowdown, which takes minutes otherwise.
      out, _err, status = duel(dir, '--filter', '^parse: small', '--time-limit', '10')
      expect(status).not_to be_success
      expect(out).to include('REGRESSION parse: small')
    end
  end
end
