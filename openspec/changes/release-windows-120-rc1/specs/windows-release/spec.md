## ADDED Requirements

### Requirement: Windows 1.2.0-rc.1 six-plugin package assembly
The Windows portable candidate package MUST bundle the six locked plugins (including `dsh-meeting-workspace` 0.4.0 and `dsh-email-copilot` 0.2.4), official DSH 0.3.0-rc.1 desktop runtime, Playwright Extension 0.5.0, offline skills/models, and Web fallback scripts, without bundling pre-unpacked ASAR files or local user state.

#### Scenario: AC-01 Clean six-plugin assembly and strict verification
- **WHEN** `scripts/assemble.py` and `scripts/build-package.ps1` build `DSH-Portable-1.2.0-rc.1-win-x64.zip` from locked `sources.json`
- **THEN** the ZIP has a single `DSH-Portable/` root containing exactly 6 plugin `.tgz` archives with matching SHA-256 and `zh`/`en` locale metadata, unmodified `app/resources/app.asar` matching `asarSha256`, `scripts/unpack-asar.py`, `scripts/web-cli.mjs`, `setup-web.cmd`, `start-dsh-web.cmd`, and zero `home/`, `web-home/`, `app-unpacked/`, `userdata/`, or `setup.log` entries
- **AND** `verify-package.ps1` and `run-gates.ps1 -Only L4 -Strict` return `RESULT PASS`, while tampered ZIPs, missing plugins, or mismatched versions fail with non-zero exit code and zero false passes

### Requirement: Desktop upgrade compatibility and EDR silent-exit Web fallback
`setup.ps1` SHALL preserve existing desktop profiles when the desktop CLI probe succeeds, and SHALL support pure-`node.exe` Web mode both explicitly (`-Web` / `setup-web.cmd`) and automatically when `dsh.cmd` fails or silently exits with empty version output.

#### Scenario: AC-02 Desktop upgrade preserves user sessions and repairs stale links
- **WHEN** `setup.ps1` runs against an existing 1.1.0 desktop profile where `dsh.cmd --version` returns a valid semver string
- **THEN** all 6 plugins are installed offline into `profiles/desktop` with versions matching `VERSION.json`, existing sessions/patches/browser config are preserved, and developer symlinks are cleaned without deleting external source directories

#### Scenario: AC-03 Automatic and explicit pure-node Web fallback
- **WHEN** `setup.ps1` runs with `-Web`, OR runs without `-Web` on a host where `dsh.cmd --version` exits `0` with empty stdout (EDR silent exit) or exits non-zero
- **THEN** `setup.ps1` prints a clear fallback diagnostic, unpacks `app/resources/app.asar` (merging `app.asar.unpacked`) via `scripts/unpack-asar.py` with a `.asar-sha256` stamp, configures `web-home/dsh-runtimes/dsh-primary-runtime` (junction with copy fallback), installs all 6 plugins into `web-home/profiles/web` via `runtime/playwright/node/node.exe --expose-internals scripts/web-cli.mjs`, copies `local-asr`, `skills`, and `playwrightme.json`, and does not modify `%USERPROFILE%\.dsh` or `app/resources/app.asar`
- **AND** if ASAR extraction or plugin checksum/version verification fails, `setup.ps1` exits non-zero without marking `.asar-sha256` ready

### Requirement: Pre-release publication without disturbing Latest
Publishing `v1.2.0-rc.1` MUST keep `v1.1.0` as GitHub `releases/latest` while exposing verified ZIP and checksum assets for candidate testing.

#### Scenario: AC-04 Pre-release asset integrity and Latest preservation
- **WHEN** `v1.2.0-rc.1` is published to `stevejoeyms/dsh_package`
- **THEN** the release has `draft=false`, `prerelease=true`, uploaded `DSH-Portable-1.2.0-rc.1-win-x64.zip` and `SHA256SUMS.txt` whose byte sizes and SHA-256 digests match local verified artifacts, and `releases/latest` still resolves to `v1.1.0`
