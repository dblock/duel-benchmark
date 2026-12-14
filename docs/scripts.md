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

A script's `require 'benchmark/ips'` or `require 'benchmark/memory'` does nothing under Duel, whether the gems are installed or not, so the memory report of a script that has one does not run, and prints nothing, in each worker.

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
