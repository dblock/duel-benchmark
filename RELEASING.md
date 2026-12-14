# Releasing

This process is provisional. Release automation does not exist yet, and nothing here authorizes publishing.

## Planned Process

- Check that the version in `lib/duel/ips/version.rb` and the `Next` heading in the changelog agree.
- Run the specs and RuboCop, and build the gem with `bundle exec rake build`.
- Publish the exact gem that was validated, using RubyGems trusted publishing from a manually dispatched workflow.
- Check that RubyGems lists the new version and that the tag and GitHub release match.

Publishing, tags and trusted publisher setup each need explicit authorization.
