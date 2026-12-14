# frozen_string_literal: true

require_relative 'support'

# The phases of the shim, apart from Duel: registering reports, and loading a whole script.
Benchmarks.sizes.each do |count|
  labels = Benchmarks.labels(count)

  [0, 20].each do |variables|
    recorder = Benchmarks::Recorder.new(variables)
    job = Duel::Ips::Shim::Job.new(recorder)
    labels.each { |label| job.report(label) { 1 } }
    Benchmarks.check!(recorder, count)

    puts "\n== Registering #{count} reports with #{variables} instance variables =="
    Benchmark.ips do |x|
      x.config(**Benchmarks.timing)
      x.report("#{count} reports, #{variables} variables") do
        job = Duel::Ips::Shim::Job.new(Benchmarks::Recorder.new(variables))
        labels.each { |label| job.report(label) { 1 } }
      end
    end
  end

  Dir.mktmpdir('duel-ips-bench') do |dir|
    path = File.join(dir, 'script.rb')
    File.write(path, Benchmarks.script(count, variables: 20))
    recorder = Benchmarks::Recorder.new(20)
    Benchmarks.with_shim(recorder) { load path }
    Benchmarks.check!(recorder, count)

    puts "\n== Loading a script of #{count} reports =="
    Benchmark.ips do |x|
      x.config(**Benchmarks.timing)
      x.report("load #{count} reports") do
        Benchmarks.with_shim(Benchmarks::Recorder.new(20)) { load path }
      end
    end
  end
end
