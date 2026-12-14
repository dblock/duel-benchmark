# Duel-Benchmark-Ips

[![Test](https://github.com/dblock/duel-benchmark-ips/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/duel-benchmark-ips/actions/workflows/test.yml) [![Lint](https://github.com/dblock/duel-benchmark-ips/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/duel-benchmark-ips/actions/workflows/lint.yml) [![Package](https://github.com/dblock/duel-benchmark-ips/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/duel-benchmark-ips/actions/workflows/package.yml) [![Coverage Status](https://coveralls.io/repos/github/dblock/duel-benchmark-ips/badge.svg?branch=master)](https://coveralls.io/github/dblock/duel-benchmark-ips?branch=master)

A [Duel](https://github.com/sferik/duel-ruby) plugin that runs existing [benchmark-ips](https://github.com/evanphx/benchmark-ips) scripts as Duel benchmarks, so a project that has them can guard against slowdowns without rewriting them.

## Installation

Add the plugin to the `development` group of your `Gemfile`, next to `duel`.

```ruby
group :development do
  gem 'duel'
  gem 'duel-benchmark-ips'
end
```

## Usage

Enable the plugin in `.duel.rb` and give it a glob of your benchmark-ips scripts. The scripts stay as they are.

```ruby
# .duel.rb
Duel.configure do |c|
  c.use :ips, scripts: 'bench/**/*.rb'
end
```

A script like the following runs under `duel` with no change.

```ruby
# bench/parse.rb
require 'benchmark/ips'

Benchmark.ips do |x|
  x.report('parse: small') { MyParser.parse('[1, 2, 3]') }
  x.report('parse: large') { MyParser.parse(File.read('test/fixtures/large.json')) }
  x.compare!
end
```

Each `x.report` becomes a Duel benchmark named by its label, so give every report in the project its own label.

```sh
bundle exec duel
```

Duel compares the benchmarks in your working tree with a baseline and fails if any got slower. See [Duel's documentation](https://github.com/sferik/duel-ruby) for baselines, limits and CI.

## Configuration

`scripts` takes a glob, or a list of them, from the project's root. The files they match are added to Duel's own benchmarks, so keep them out of `duel/**/*_duel.rb` to load each once.

## How Scripts Run

- `x.report` and `x.item` define benchmarks. A block that takes `times` runs once per sample with the number of iterations, as in benchmark-ips.
- `x.config`, `warmup`, `time`, `iterations`, `quiet`, `suite`, `compare!`, `hold!`, `json!`, `save!` and `stats` do nothing, as Duel measures and reports by itself.
- Setup above the `Benchmark.ips` call runs in every Duel worker. Instance variables set there are copied into each benchmark, as they are on `main`.
- A report needs a block. Duel can't run a string of code.
- Duel needs identical iterations, so seed randomness and warm caches in the script, or the benchmark fails as unstable.
- A script's `require 'benchmark/ips'` does nothing under Duel, with or without the gem installed.

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md), [DESIGN](DESIGN.md), [RELEASING](RELEASING.md), [CHANGELOG](CHANGELOG.md) and [SECURITY](SECURITY.md).

## License

See [LICENSE](LICENSE).
