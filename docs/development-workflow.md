# DanJay's Blackjack development workflow

- `main` is the stable branch for tested changes.
- `develop` is the integration branch for ongoing work.
- Make gameplay changes on feature branches created from `develop` when practical.
- Run `dart analyze` and `dart test --reporter expanded` before merging.
- Review changes through pull requests; do not merge untested changes into `main`.

This file also verifies that GitHub-connected commits can be made to `develop`.
