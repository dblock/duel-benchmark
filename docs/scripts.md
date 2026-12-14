# How Scripts Run

Under `duel`, each worker process loads your scripts, with a `Benchmark.ips` that defines Duel benchmarks instead of measuring. Duel measures them, many times, in worker processes of its own.

## What Each Call Does

| Call                                                                                    | Under Duel                                                                                               |
| ---                                                                                     | ---                                                                                                      |
| `x.report(label) { }` and `x.item(label) { }`                                           | Defines a benchmark named `label`.                                                                       |
| `x.report(label) { \|times\| }`                                                         | Defines a benchmark whose block is given the number of iterations, once per sample, as in benchmark-ips. |
| `x.config`, `warmup`, `time`, `iterations`, `quiet`, `suite`, `stats` and their setters | Does nothing. Duel chooses how long to warm up and measure.                                              |
| `x.compare!`, `hold!`, `json!`, `save!`                                                 | Does nothing. Duel reports, and compares versions of your code, not reports of one script.               |
| `Benchmark.ips` itself                                                                  | Returns the job it yields.                                                                               |

A script's `require 'benchmark/ips'` or `require 'benchmark/memory'` does nothing under Duel, whether the gems are installed or not, so neither gem runs, or needs to be in your bundle. duel-benchmark depends on Duel alone.

## Which Gems Run

Duel runs a report as a benchmark, and measures its CPU time, instructions and allocations. So a gem or a library runs where it has labeled reports, and not where it times or asserts on a block of its own.

| Gem or library                                                                            | Under Duel                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| ---                                                                                       | ---                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| benchmark-ips, `Benchmark.ips`                                                            | Each report is a benchmark.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| benchmark-memory, `Benchmark.memory`                                                      | Each report is a benchmark too, and Duel's allocations are the memory report. A label that `Benchmark.ips` defines too is the same benchmark, so a script that runs both, as in `%i[ips memory].each`, defines it once. The calls of the job that Duel does by itself, such as `compare!` and `hold!`, do nothing.                                                                                                                                                                                                                                                                                                                         |
| The standard library, the benchmark gem on Ruby 4: `Benchmark.bm`, `bmbm` and `benchmark` | Each `x.report(label)` and `x.item(label)` is a benchmark too, and the arguments of the call, such as the label width, the caption and the format, do nothing. Duel measures CPU time, instructions and allocations, not the wall-clock table that the script printed, which does not print. A label that another call defines too is the same benchmark. `Benchmark.realtime` and `Benchmark.measure` have no label, so they run as written, once in each worker, and so does `include Benchmark` with a bare `bm`. A script needs `require 'benchmark'` as it does without Duel, which on Ruby 4 means the benchmark gem in its Gemfile. |
| benchmark-perf, benchmark-malloc, benchmark-trend, rspec-benchmark, benchmark_driver      | Not supported. They have no labeled reports to define, return a number or assert on one, or take their code as a string, which Duel can't run. Their scripts run as written, where the gems are installed, and define no benchmark.                                                                                                                                                                                                                                                                                                                                                                                                        |

## Setup Above the Report

Code above `Benchmark.ips`, such as constants, helper methods and `require` calls, runs in every worker. So do instance variables, which are copied into each benchmark as they are when the `Benchmark.ips` block ends, as benchmark-ips runs the reports then.

```ruby
@input = File.read('test/fixtures/large.json')

Benchmark.ips do |x|
  x.report('parse: large') { MyParser.parse(@input) }
end
```

Work above the report runs once per worker, not once per benchmark, and is not timed.

## What Needs a Change

- **A report given a string of code**, such as `x.report('parse', 'MyParser.parse(1)')`, raises `give a block`. Duel can't run a string. Pass a block.
- **A report without a label** raises `give a label`.
- **Output of your own**, such as `puts` around the reports, prints in every worker.
- **Randomness and state that grows.** Duel needs identical iterations, so seed randomness, warm caches above the report, and undo writes. See Duel's guide to [writing benchmarks](https://github.com/sferik/duel-ruby/blob/main/docs/benchmarks.md).
- **Comparing alternatives**, such as `x.compare!` between a report using `map` and one using `each`, no longer ranks them. Duel compares the code of two versions. To check an order of alternatives, use Duel's `duel-rank` plugin.
