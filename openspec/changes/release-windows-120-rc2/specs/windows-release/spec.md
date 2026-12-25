## ADDED Requirements

### Requirement: Windows 1.2.0-rc.2 eight-plugin package assembly
The Windows portable candidate package MUST bundle the eight locked plugins, including `dsh-jira-assistant` 0.1.0-preview.21 and `@local/ppt-expert` 0.1.0, and MUST NOT contain the PPT offline package or its launcher.

#### Scenario: AC-01 Clean eight-plugin assembly
- **WHEN** `scripts/assemble.py` and `scripts/build-package.ps1` build `DSH-Portable-1.2.0-rc.2-win-x64.zip` from locked `sources.json`
- **THEN** the ZIP contains exactly 8 plugin `.tgz` archives with matching SHA-256 and `zh`/`en` locale metadata
- **AND** `verify-package.ps1` returns `RESULT PASS`

#### Scenario: AC-02 Install and load
- **WHEN** `setup.ps1 -Web` installs the package into an isolated `DSH_HOME` and the web host starts
- **THEN** all 8 plugins are installed at the versions in `VERSION.json` and load without errors

#### Scenario: AC-03 PPT without the offline package
- **WHEN** a PPT engine command runs without the offline package
- **THEN** it returns `HOST_EXEC_FAILED` with the missing dependencies and does not crash the host
