# Third-party notices

This repository and its release asset redistribute the following components.

## DeepSeek Harness Desktop 0.2.2-rc.5

- Upstream: DeepSeek (Hangzhou DeepSeek Artificial Intelligence Co., Ltd.)
- `app.asar/package.json` declares MIT; Electron/Chromium notices ship inside the application directory.
- The portable build changes only `resources/app.asar`: a distinct application identity and a `DSH_DESKTOP_USER_DATA` hook. Model, telemetry, permission, and network behavior are unchanged.

## Plugins

| Package | Upstream | License / note |
| --- | --- | --- |
| `dsh-meeting-workspace` 0.2.8 | https://github.com/stevejoeyms/ds_plugin | Source provided by its author |
| `@local/data-expert` 0.1.1 | https://github.com/stevejoeyms/ds_analysis | Source provided by its author |
| `@local/aimem-memory` 0.1.20 | https://github.com/stevejoeyms/ds_aimem | MIT |
| `@local/playwrightme-connection` 0.1.6 | https://github.com/stevejoeyms/ds_playwright | Upstream declares UNLICENSED |

## Vendored runtimes

- Python 3.12.14 and Node 24.21.0 from the DSH Desktop runtime (upstream licenses in place).
- Node.js 24.23.0 and Microsoft Playwright MCP 0.0.85 in the Playwright runtime.
- Python packages vendored into the data-expert and aimem plugin packages; each distribution keeps its license metadata in `*.dist-info`.

Review all upstream licenses before redistributing outside your organization.
