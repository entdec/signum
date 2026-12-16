# Changelog

All notable changes to this project are documented in this file, in the format of
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [0.11.0] - Unreleased

### Added
- `Signum.progress`: a progress balloon broadcast without a database record, so it shows while the caller's
  transaction is still open. Supports `after:` and `every:`, `advance`, `finish` and `close`.
- `replaces:` for `Signum.signal` and `Signum.progress`: a balloon takes the place of another balloon.
- `Signal#balloon_id` and the `balloon_id` config option.

### Changed
- Balloons are wrapped in an element with the balloon id.
- The default `notification_body_id` uses `balloon_token` when there is one, so progress balloons get their own body
  ids. Apps overriding `notification_body_id` should do the same.

### Fixed
- The engine vendors and pins `@rails/request.js`, which its controllers import, so host apps no longer pin it
  themselves; `package.json` lists it and `@hotwired/stimulus` as dependencies.
- Tailwind CSS v4: the dividers in a notification (above the progress bar, before the buttons) are gray again rather
  than currentColor, and the kind icons are coloured also when they are Font Awesome `<i>` elements, not only `<svg>`.
- README: what a host app needs, its JavaScript (importmap) and styles (Tailwind CSS v4 or v3, the `primary` colour).
