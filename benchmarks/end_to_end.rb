# frozen_string_literal: true

require_relative 'support'
require 'open3'

# A real duel over the same benchmarks, as ips scripts and as native Duel files, so that the cost of the
# shim shows against the cost of Duel's own measuring. It starts worker processes, so it takes a while.
ROOT = File.expand_path('..', __dir__)
COUNT = 6
RUNS = Benchmarks.quick? ? 1 : 3

def git(dir, *args)
  out, status = Open3.capture2e('git', '-c', 'user.name=Bench', '-c', 'user.email=bench@example.com', *args, chdir: dir)
  raise "git #{args.join(' ')}: #{out}" unless status.success?
end

def project(dir, files)
  FileUtils.mkdir_p(File.join(dir, 'lib'))
  File.write(File.join(dir, 'lib', 'fixture.rb'), "module Fixture; def self.run = 1 + 1; end\n")
  files.each do |path, source|
    FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
    File.write(File.join(dir, path), source)
  end
  git(dir, 'init', '-q', '-b', 'master')
  git(dir, 'add', '-A')
  git(dir, 'commit', '-qm', 'base')
  git(dir, 'branch', 'base')
  File.write(File.join(dir, 'lib', 'fixture.rb'), "# changed\n", mode: 'a')
  git(dir, 'commit', '-qam', 'change')
end

def duel(dir)
  env = { 'BUNDLE_GEMFILE' => File.join(ROOT, 'Gemfile') }
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  out, err, status = Open3.capture3(env, 'bundle', 'exec', 'duel', '--base', 'base', '--processes', '5', '--limit', '1.5', chdir: dir)
  raise "duel failed:\n#{out}\n#{err}" unless status.success?
  raise "expected #{COUNT} benchmarks:\n#{out}" unless out.include?("#{COUNT} benchmarks")

  Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
end

labels = Benchmarks.labels(COUNT)
config = ->(extra) { "Duel.configure do |c|\n  c.library = 'fixture'\n#{extra}end\n" }
ips = { '.duel.rb' => config.call("  c.use :benchmark, scripts: 'bench/**/*.rb'\n"), 'bench/all.rb' => Benchmarks.script(COUNT) }
native = {
  '.duel.rb' => config.call(''),
  'duel/all_duel.rb' => "require 'fixture'\n#{labels.map { |label| "duel(#{label.inspect}) { Fixture.run }" }.join("\n")}\n"
}

puts "\n== A duel over #{COUNT} benchmarks, median of #{RUNS} runs (seconds) =="
{ 'ips scripts through the plugin' => ips, 'native Duel files' => native }.each do |name, files|
  Dir.mktmpdir('duel-benchmark-bench') do |dir|
    project(dir, files)
    times = Array.new(RUNS) { duel(dir) }.sort
    puts format('%-34<name>s %<median>6.2f', name: name, median: times[times.size / 2])
  end
end
