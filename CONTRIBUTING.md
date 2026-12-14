# Contributing

## Setup and Validation

This gem needs Ruby 3.3 or later. Install, test, lint and build it with the following commands.

```sh
bundle install
bundle exec rake spec
bundle exec rubocop
bundle exec rake build
```

`bundle exec rake` runs the specs and RuboCop. RuboCop also checks Markdown, prose, spelling and code in Markdown. Add reviewed words to `.spellcheck.txt` instead of disabling the check. RuboCop also checks the YAML workflows for syntax and duplicate keys. `spec/documentation_spec.rb` checks that every relative Markdown link points to a file and heading that exist, that README links every page in `docs/`, and that `docs/scripts.md` names every call that the shim ignores. Specs write line and branch coverage to `coverage/`, and CI sends it to Coveralls. Aim for coverage close to 100% of the code under `lib/`, and report remaining gaps with reasons.

## Tests

Specs live in `spec/`, mirroring `lib/`. Integration specs run a real `duel` process against a small fixture project, so they exercise the plugin as a user does. Fixtures use `example.com` addresses, never real people's.

Duel judges CPU time, so a fixture that should regress does real CPU work, as `sleep` adds none. Duel re-measures a slowdown from scratch several times before it fails, which takes minutes, so the spec that expects a regression gives `duel` a short `--time-limit`.

## Continuous Integration

Test, Lint, Package and Danger are separate workflows, each with a `concurrency` group that cancels superseded pull request runs and never cancels `master`. Test runs on the oldest and newest supported Rubies, and sends coverage to Coveralls from the newest. Benchmarks run on demand only. Setup, with the Bundler cache, is most of a job's time, and a stacked pull request cannot read its base branch's cache, so judge a change by a second run.

## Benchmarks

Benchmarks live in `benchmarks/` and use [benchmark-ips](https://github.com/evanphx/benchmark-ips).

```sh
bundle exec rake bench
bundle exec rake bench:quick
```

- `benchmarks/shim.rb` times registering 100, 1,000 and 5,000 reports, with and without instance variables, and loading a whole script. Its inputs are generated from a seeded generator, and it checks the registered benchmarks before timing.
- `benchmarks/end_to_end.rb` times a real `duel` over the same benchmarks as ips scripts and as native Duel files.
- `rake bench:quick` uses fewer sizes and less time. The Benchmarks workflow runs it on demand only, with `workflow_dispatch`, and posts the table to the job summary. It asserts nothing, as runners vary.
- `bench/` has the scripts that Duel runs on the plugin itself, written for benchmark-ips and benchmark-memory like any project's: `bundle exec duel --force` runs them against the code itself, and `bundle exec duel` against the branch it came from. The Perf workflow runs Duel on every pull request, with the report in the job summary. The Perf Comment workflow comments on the pull request with the report when a benchmark fails, once it is on `master`. A new script needs a label that no other script has.
- Report measured before and after numbers, with the Ruby version and CPU, in a pull request that changes performance.

## Pull Requests

- Start work on a topic branch named `<username>/<topic>`, such as `dblock/implementation`.
- Split larger work into small, focused pull requests and stack them, each branching from and targeting the one below it. Register them as a GitHub stack with `gh stack link`.
- Keep each pull request to one coherent commit of its own. Amend on your own branch, and push with `--force-with-lease`, never plain `--force`.
- Merge with debase merges only. Squash and merge commits are turned off in the repository settings.
- Update the documentation that your change affects, and add a changelog entry in the format of the existing entries, with a link to the pull request and your GitHub login.
- Run the specs and RuboCop before every push. The Danger check runs only in pull request CI.
- Do not publish, tag or release without authorization. Releases run through a workflow, as [RELEASING](RELEASING.md) describes, and contributors do not run them.
- Add AI assistance as a `Co-Authored-By` trailer in commits, and say in a pull request description when an AI wrote it.

The repository's `master` ruleset blocks force pushes and deletion. It has no pull request requirement, so any writer can push to `master` directly, which release automation will need. Ordinary development still goes through pull requests.
