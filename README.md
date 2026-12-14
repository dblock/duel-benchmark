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

Usage is not implemented yet. See [DESIGN](DESIGN.md) for the planned behavior.

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md), [DESIGN](DESIGN.md), [RELEASING](RELEASING.md), [CHANGELOG](CHANGELOG.md) and [SECURITY](SECURITY.md).

## License

See [LICENSE](LICENSE).
