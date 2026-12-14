# Working on Duel-Benchmark

Read [CONTRIBUTING](CONTRIBUTING.md) and [DESIGN](DESIGN.md) before changing anything.

## Purpose

A Duel plugin that runs existing benchmark-ips scripts as Duel benchmarks. It is a runtime shim, not a converter. Non-goals are in DESIGN.

## Documentation

README has the installation and the first steps. Options and behavior are one page per topic in `docs/`, linked from README. DESIGN keeps the design and rationale, and links to them.

## Layout

- `lib/duel/benchmark.rb` is the entry point that `c.use :benchmark` requires. It registers the plugin and adds the scripts to Duel's benchmarks.
- `lib/duel/benchmark/shim.rb` defines `Benchmark.ips` and the job it yields.
- Unit specs are in `spec/duel/`, mirroring `lib/`. `spec/integration/` runs a real `duel` on `spec/fixtures/project`, which takes tens of seconds.

## Invariant

- The plugin never modifies a user's benchmark-ips scripts.
- A script's own `require 'benchmark/ips'` or `require 'benchmark/memory'` must not replace the shim, with or without those gems installed. Neither gem may become a dependency of the gem, nor be required by `lib/`: a project that does not use benchmark-memory must not get it. The entry points go in a module that `Benchmark`'s singleton class prepend, so a script's own `require 'benchmark'` cannot define them over again, and the shim never requires the library. Only add an adapter for a gem or library with labeled reports that Duel can run and measure.
- Do not require the `benchmark` library. It is not a default gem on Ruby 4.
- Use only Duel's public plugin API: `Duel.plugin`, `configure` and the `duel` DSL.
- Supported Rubies are 3.3 and later, the floor of Duel 0.3.

## Benchmarks

`benchmarks/` holds the benchmark-ips benchmarks, run with `bundle exec rake bench`. Keep them working when you change the shim, and report measured before and after numbers for a performance change. A benchmark process must not install the shim globally, as its own Benchmark.ips would stop working, so `benchmarks/support.rb` swaps it in around the measured block.

## Continuous Integration

Keep Test, Lint, Package and Danger as separate workflows, with actions pinned to commit SHAs and a `concurrency` group on each. Keep the matrix at the Ruby floor and the newest release. A spec that expects a Duel regression must burn CPU, as `sleep` adds none, and give `duel` a `--time-limit`, as re-measuring takes minutes.

## Logo

`assets/generate_logo.rb` is the source of `assets/logo.svg`. Change the script and regenerate, never edit the SVG by hand.

## Documentation Checks

Lint and `spec/documentation_spec.rb` are the documentation checks. When you add a page to `docs/`, link it from README. When you change which calls the shim ignores, update `docs/scripts.md`. Do not suppress a documentation check to pass it.

## Releasing

Releases run only through the Release workflow, from `.github/workflows/release.yml`, which calls ruby-gem-release at the version it pins, and `Rakefile` installs its tasks and disables the Bundler `rake release`. Never dispatch the workflow, publish, tag, or change the trusted publisher without explicit authorization, and never publish or tag by hand. Keep the `- Your contribution here.` placeholder in the changelog, as release validation needs it. See RELEASING.

## Validation

Run `bundle exec rake spec`, `bundle exec rubocop` and `bundle exec rake build` before every push. Danger runs only in pull request CI. Branch, stacked pull request, rebase-only merge, changelog and attribution rules are in CONTRIBUTING. Release safety is in RELEASING. The `master` ruleset has no pull request requirement.
