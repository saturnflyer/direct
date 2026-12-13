# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/)
and this project adheres to [Semantic Versioning](http://semver.org/).

## [2.2.0] - 2026-12-13

### Added

- Multiple keys for the direct and when methods (29ad449)
- The direction keyword for blocks to receive the key they were run for (29ad449)
- Ruby 4.0 to the tested versions (93b66f4)

### Changed

- Updated dependobot config to include github actions. (fdc6d35)
- Release with the shared Reissue workflow and trusted publishing (0579654)
- Raise an ArgumentError when direct is given no callable and no block (29ad449)

### Removed

- Ruby 3.2 from the tested versions (3114318)

### Fixed

- Exception blocks run when additional arguments are given to defer (5f01549)

## [2.1.1] - 2025-10-17

### Added

- Reissue for version and release management. (2c90cd0)
