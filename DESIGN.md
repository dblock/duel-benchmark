# Design

## Purpose

Duel compares two versions of a project's code with benchmarks written in its own DSL. Many projects already have benchmark-ips scripts. This plugin runs those scripts as Duel benchmarks, unchanged, so adopting Duel does not start with a rewrite.

## Behavior

See the [README](README.md) and [docs](docs/) for usage, options and limits. The plugin is enabled in `.duel.rb` and given a glob of the existing scripts.

```ruby
Duel.configure { |c| c.use :benchmark, scripts: 'bench/**/*.rb' }
```

- The plugin adds the scripts to Duel's benchmark files, which every Duel worker loads.
- It defines `Benchmark.ips` in each worker, and marks `benchmark/ips` as loaded so a script's own `require` does not replace it with the gem.
- Each `x.report(name) { }` becomes `duel(name) { }`. A block that takes `times` becomes Duel's iteration-count form.
- `Benchmark.memory`, of benchmark-memory, runs its block on a job that defines nothing, because a script often runs the same reports through both, and Duel already reports the allocations of every benchmark. Running the gem would repeat its output in every worker, and a second definition of a label would fail as a duplicate.
- `x.config`, `warmup`, `time`, `iterations`, `quiet`, `suite`, `compare!` and similar calls do nothing, as Duel measures and reports by itself.
- Instance variables a script sets above its `Benchmark.ips` call are copied into each benchmark's context, because Duel runs a block on a context object and not on `main`. They are captured once per job, when the block ends, which is when benchmark-ips starts running the reports, and every report shares one hook. Capturing for each report made registration cost grow with the reports times the variables.

## Non-Goals

- Rewriting scripts into `duel/*_duel.rb` files. A converter may follow.
- Turning `compare!` into a ranking of alternatives. Duel's `duel-rank` plugin does that.
- Making non-deterministic scripts deterministic. Duel requires identical iterations.

## Benchmarks

The benchmarks use benchmark-ips, the library whose scripts this plugin runs, and the standard in Ruby. They measure the shim's own phases, registering reports and loading a script, and a real `duel` against native Duel files, to show that the plugin adds little to Duel's own cost. Inputs are generated from a seeded generator, so runs compare.

## Logo

The logo is two crossed swords over an amber pivot, for a duel. It is original artwork, drawn by `assets/generate_logo.rb`, which writes `assets/logo.svg`, so there is no upstream artwork or license to preserve. To change it, edit the script and run `ruby assets/generate_logo.rb` from the project root. The README shows it at 107 pixels wide.
