# Releasing

Releases run from the Release workflow, which uses [ruby-gem-release](https://github.com/dblock/ruby-gem-release) and RubyGems trusted publishing, so no API key is stored. The `ruby-gem-release` gem in the [Gemfile](Gemfile) and the reusable workflow in `release.yml` must be on the same version, so the gem is pinned exactly, and Dependabot updates them together in one pull request. Nothing in this document, in the workflow or in a passing CI run authorizes a release. Dispatching the workflow, publishing, tagging and changing the trusted publisher each need explicit authorization from the maintainer.

## What a Release Does

The Release workflow, run by hand from `master`, does the following in order.

- Checks the prerequisites: the trusted publisher, push access and the repository rules.
- Moves the pending notes under `## <version> (Next)` to a dated release heading, and stops if there are none.
- Runs the specs and RuboCop with `bundle exec rake`.
- Builds the gem, tags `v<version>`, publishes to RubyGems, pushes the release commit and tag, and creates a GitHub Release from the changelog section.
- Bumps the patch version to the next development version and pushes that commit.

The version lives in `lib/duel/benchmark/version.rb` and the changelog in `CHANGELOG.md`. Keep the `- Your contribution here.` placeholder in the `Next` section. A feature changes the minor version, resetting the patch, before the release, and the `Next` heading changes with it.

## One-Time Setup

1. The `release` environment exists, limited to the `master` branch, with no required reviewers.
2. Configure a RubyGems trusted publisher for the gem with the repository `dblock/duel-benchmark`, the workflow `release.yml` and the environment `release`. Set the separate workflow repository fields to `dblock` and `ruby-gem-release`, so RubyGems trusts the reusable workflow. For the first release, the gem does not exist yet, so use the pending trusted publishers page of your RubyGems profile.
3. The `master` ruleset blocks force pushes and deletion, with no bypass actors and no pull request requirement, so the workflow can push release commits and tags. Ordinary development still goes through pull requests.

## Before a Release

- Merge the pull requests to release, bottom up, with rebase merges.
- Check that the specs, RuboCop and `bundle exec rake build` pass on `master`.
- Check that the changelog has the notes you want, and that the version is the one to publish. Before bumping a version, check on RubyGems that it is not published.
- Do not merge into `master` while a release runs.

## Make a Release

Check the release with a dry run. It checks the prerequisites, then prepares, tests and builds the release, without pushing or publishing anything. A dry run fails if the changelog has no notes to release.

```sh
gh workflow run release.yml -f dry-run=true
```

Dispatching starts a real release. For the first release, pass the numeric RubyGems account ID, shown on the pending trusted publishers page, which becomes the gem's owner.

```sh
gh workflow run release.yml -f rubygems-owner=YOUR_ACCOUNT_ID
```

Later releases leave out `rubygems-owner`.

```sh
gh workflow run release.yml
```

## After a Release

Check that RubyGems lists the version, that the `v<version>` tag and the GitHub Release exist and match the published gem, and that `master` has the bump commit. A delayed RubyGems listing is not a failed release, so check again before you rerun anything. If a release stops partway, look at what exists first and finish only the missing steps, without republishing or moving a tag. See [recovery](https://github.com/dblock/ruby-gem-release/blob/master/docs/actions/release.md#default-branch-advanced-during-publication) for a `master` that advanced during publication.
