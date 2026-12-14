# Configuration

The plugin has one option, `scripts`, which is required.

```ruby
# .duel.rb
Duel.configure do |c|
  c.use :benchmark, scripts: 'bench/**/*.rb'
end
```

## Choose Your Scripts

`scripts` takes a glob, or a list of globs, from the project's root. Every file they match is added to Duel's benchmarks, next to the files of `duel/**/*_duel.rb`, so native Duel benchmarks and benchmark-ips scripts run in the same `duel`.

```ruby
c.use :benchmark, scripts: %w[bench/**/*.rb perf/*_ips.rb]
```

A file that two globs match loads once. Leaving out `scripts` fails with `missing keyword: :scripts`.

## Name Your Reports

Each `x.report` becomes a Duel benchmark named by its label, and Duel's report, filters and failures use that name. A label is unique across every script, as Duel refuses a name that is defined twice with `duplicate benchmark`. Name a report like `area: what it does`, so that `duel --filter '^parse:'` selects an area.

## Other Duel Options

Everything else is Duel's own configuration, such as the limit, the baseline and the CI workflow. See [Duel's documentation](https://github.com/sferik/duel-ruby/blob/main/docs/configuration.md).
