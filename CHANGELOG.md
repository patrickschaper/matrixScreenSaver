# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).






## [0.8.0] - 2026-12-16

### Features

- Apply settings live in the screen saver and wallpaper, with an adjustable rain fall speed (#162).
- Refresh the default settings and trace animation while preserving saved preferences (#162).

### Performance

- Use Metal for dense Matrix rain and skip hidden background drawing in both the screen saver and wallpaper (#160).

## [0.7.0] - 2026-11-17

### Features

- promote Matrix desktop and lock-screen images (#157)

## [0.6.3] - 2026-11-13

### Bug Fixes

- ship Homebrew reinstall and uninstall fixes (#153)

## [0.6.2] - 2026-11-13

### Bug Fixes

- select Matrix after fresh Homebrew installs (#148)
- allow local installations to migrate to Homebrew (#145)

## [0.6.1] - 2026-11-13

### Bug Fixes

- allow local installations to migrate to Homebrew (#145)

## [0.6.0] - 2026-11-12

### Features

- Select Matrix Screen Saver directly from the wallpaper menu or Options. (#141)

### Bug Fixes

- Preserve existing desktop wallpaper choices while Matrix Wallpaper runs. (#141)
- Keep playback menu icons visible on macOS 27, including local installations. (#141)
- Improve Homebrew installation compatibility and messages. (#139, #138)

## [0.5.2] - 2026-11-12

## [0.5.1] - 2026-11-11

### Bug Fixes

- allow Homebrew upgrades in the cask sandbox (#132)
- prevent release back-merge failures (#131)

## [0.5.0] - 2026-11-11

### Features

- improve installation and wallpaper controls (#127)

## [0.4.3] - 2026-10-30

### Features

- add Fonts option to pick installed fonts for the rain glyphs (#117)
- add command capture scene and customizable Neo intro name (#106)
- sign and notarize GitHub releases (#111)

### Bug Fixes

- select the highest release version tag (#113)

## [0.4.2] - 2026-10-30

### Features

- add command capture scene and customizable Neo intro name (#106)
- sign and notarize GitHub releases (#111)

### Bug Fixes

- select the highest release version tag (#113)

## [0.4.1] - 2026-10-27

### Features

- sign and notarize GitHub releases (#111)

### Bug Fixes

- select the highest release version tag (#113)

## [0.4.0] - 2026-10-27

### Bug Fixes

- speed up wallpaper startup and restore desktop images (#108)
- compact options and add coffee links (#107)

## [0.3.0] - 2026-10-23

### Features

- add Matrix desktop wallpaper with Homebrew installation (#102)
- publish Homebrew tap updates automatically (#100)
- distribute MatrixScreenSaver through Homebrew (#99)

### Bug Fixes

- avoid pure white rain highlights (#98)
- publish release PR required checks (#95)
- dispatch release checks on release branch (#93)

## [0.2.0] - 2026-06-10

### Features

- multi-screen sync coordinator (#85)
- add two darker brightness steps to rain palette (#71)
- group options sheet into sections (#69)

### Bug Fixes

- publish release PR required checks (#95)
- dispatch release checks on release branch (#93)
- exit number rain loop when scene completes (#89)
- recreate release PR instead of reusing (#88)
- run required checks inline in release workflow (#87)
- trigger checks on release branch push (#86)
- restrict release workflow dispatch to development branch (#83)
- always regenerate changelog on release reruns (#82)
- allow release workflow dispatch from development branch (#81)
- source release changelog from development branch (#80)
- derive current version from latest git tag in release workflow (#74)
- auto-merge back-merge PR and sync VERSION after release (#73)
- apply typing speed to all intro scenes (#70)

## [0.1.1] - 2026-05-20

### Features

- Add per-display seed offset for independent multi-monitor animations
- update character size range and default

## [0.1.0] - 2026-05-20

### Features

- CRT scanlines, Neo message lines, custom characters, and options UI polish (#44)
- Vertical scanlines with direction option (#38)
- Replace character size fields with slider (#39)
- Custom character set option

### Bug Fixes

- Skip multi-screen sync delay in preview mode (#40)

## [0.0.10] - 2026-05-15

### Features

- CRT scanlines + editable Neo message lines + multi-screen sync fixes (#30)

## [0.0.9] - 2026-05-13

### Features

- Number scene redesign with Neo message, sync, and cursor polish (#23)
- Replace number scene fade-in with random character fill (#21)
- Add Neo message intro scene (#20)
- Add screen saver thumbnail images (#19)

## [0.0.8] - 2026-04-29

### Features

- Fade in number scene on start (#18)

### Bug Fixes

- Resolve animation freeze on external monitors

## [0.0.7] - 2026-04-25

### Bug Fixes

- Increase diffusion glow prominence slightly (#14)

## [0.0.6] - 2026-04-22

### Features

- Update character size defaults

## [0.0.5] - 2026-04-14

### Bug Fixes

- Minor fix

## [0.0.4] - 2026-04-10

### Features

- Bundle release installer

## [0.0.3] - 2026-04-07

### Bug Fixes

- Hide chrome in fullscreen saver (#5)

## [0.0.2] - 2026-04-04

### Features

- Add release workflow
- Improve saver options and renderer

### Bug Fixes

- Reuse release PR on reruns
