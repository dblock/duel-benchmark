<img src="assets/logo.svg" alt="Two crossed swords, the logo of duel-benchmark" width="107">

# duel-benchmark

[![Test](https://github.com/dblock/duel-benchmark/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/duel-benchmark/actions/workflows/test.yml) [![Lint](https://github.com/dblock/duel-benchmark/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/duel-benchmark/actions/workflows/lint.yml) [![Package](https://github.com/dblock/duel-benchmark/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/duel-benchmark/actions/workflows/package.yml) [![Coverage Status](https://coveralls.io/repos/github/dblock/duel-benchmark/badge.svg?branch=master)](https://coveralls.io/github/dblock/duel-benchmark?branch=master) [![Gem Version](https://badge.fury.io/rb/duel-benchmark.svg)](https://rubygems.org/gems/duel-benchmark)

Already have [benchmark-ips](https://github.com/evanphx/benchmark-ips) or [benchmark-memory](https://github.com/michaelherold/benchmark-memory) scripts, or scripts that use `Benchmark.bm` of Ruby's standard library? This [Duel](https://github.com/sferik/duel-ruby) plugin runs them, unchanged, as Duel benchmarks, so a pull request that makes your code slower fails CI. You keep your scripts and add one line to your Duel configuration.

benchmark-ips tells you how fast code is. Duel tells you whether a change made it slower, by running the old and the new code side by side and comparing them with a confidence interval. Duel also counts the allocations of every benchmark, and the plugin connects the two.

## Installation

You need Ruby 3.3 or later and Duel 0.3.2 or later, in a project with a Git history.

```sh
bundle add duel duel-benchmark --group development
```

## Usage

Start with a project that has a benchmark-ips script, such as `bench/parse.rb`.

```ruby
# bench/parse.rb
require 'benchmark/ips'

Benchmark.ips do |x|
  x.report('parse: small') { MyParser.parse('[1, 2, 3]') }
  x.report('parse: large') { MyParser.parse(File.read('test/fixtures/large.json')) }
  x.compare!
end
```

1. Set Duel up with `bundle exec duel init`. It writes `.duel.rb`, an example benchmark in `duel/`, and a GitHub Actions workflow. Delete the example in `duel/`.
2. Add the plugin to `.duel.rb`, with the glob of your scripts, as below.
3. Run `bundle exec duel --force`. It compares your code with itself.

```ruby
# .duel.rb
Duel.configure do |c|
  c.use :benchmark, scripts: 'bench/**/*.rb'
end
```

You should see one line for each `x.report`, such as `parse: small`, marked `same`, and a summary like `2 benchmarks in 3s: 0 regressed, 0 faster, 0 errors`. From now on, `bundle exec duel` compares your branch with the commit where it left your main branch, and fails if a benchmark got slower.

## Memory Reports

A script that measures memory with benchmark-memory runs as it is, and its reports are Duel benchmarks too. Duel counts the allocations of each benchmark, so it needs no report of its own, and you don't have to add benchmark-memory to your bundle. A script that runs the same reports through both gems, as below, defines each one once.

```ruby
# bench/parse.rb
require 'benchmark/ips'
require 'benchmark/memory'

%i[ips memory].each do |type|
  Benchmark.public_send(type) do |x|
    x.report('parse: small') { MyParser.parse('[1, 2, 3]') }
    x.compare!
  end
end
```

## Standard Library Reports

The reports of `Benchmark.bm`, `bmbm` and `benchmark` of Ruby's standard library, the benchmark gem on Ruby 4, are Duel benchmarks too, and the script runs as it is. Duel measures them as it does the others, so the table of wall-clock times that the script printed does not print. `Benchmark.realtime` and `measure` have no label, so they run as written.

```ruby
# bench/parse.rb
require 'benchmark'

Benchmark.bm(12) do |x|
  x.report('parse: small') { MyParser.parse('[1, 2, 3]') }
end
```

## Documentation

- [Configuration](docs/configuration.md) covers the `scripts` option and where scripts live.
- [How Scripts Run](docs/scripts.md) covers which calls of benchmark-ips and benchmark-memory do what, which other benchmark gems and libraries run, and what to change in a script that Duel can't run as it is.

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md), [DESIGN](DESIGN.md), [RELEASING](RELEASING.md), [CHANGELOG](CHANGELOG.md) and [SECURITY](SECURITY.md).

## License

See [LICENSE](LICENSE).
