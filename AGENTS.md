# Working on Duel-Benchmark-Ips

Read [CONTRIBUTING](CONTRIBUTING.md) and [DESIGN](DESIGN.md) before changing anything.

## Purpose

A Duel plugin that runs existing benchmark-ips scripts as Duel benchmarks. It is a runtime shim, not a converter. Non-goals are in DESIGN.

## Layout

- `lib/duel/ips.rb` is the entry point that `c.use :ips` requires. Code goes under `lib/duel/ips/`.
- Specs are in `spec/`, mirroring `lib/`.

## Invariant

- The plugin never modifies a user's benchmark-ips scripts.
- A script's own `require 'benchmark/ips'` must not replace the shim, with or without the benchmark-ips gem installed.
- Do not require the `benchmark` library. It is not a default gem on Ruby 4.
- Use only Duel's public plugin API: `Duel.plugin`, `configure` and the `duel` DSL.
- Supported Rubies are 3.3 and later, the floor of Duel 0.3.

## Validation

Run `bundle exec rake spec`, `bundle exec rubocop` and `bundle exec rake build` before every push. Danger runs only in pull request CI. Branch, stacked pull request, rebase-only merge, changelog and attribution rules are in CONTRIBUTING. Release safety is in RELEASING. The `master` ruleset has no pull request requirement.
