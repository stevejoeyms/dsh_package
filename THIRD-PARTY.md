# Third-party notices

This repository and its release asset redistribute the following components.

## DeepSeek Harness Desktop 0.3.0-rc.1

- Upstream: DeepSeek (Hangzhou DeepSeek Artificial Intelligence Co., Ltd.)
- `app.asar/package.json` declares MIT; Electron/Chromium notices ship inside the application directory.
- This build retains the original app.asar and desktop identity. The installer update feed file is omitted.

## Plugins

| Package | Upstream | License / note |
| --- | --- | --- |
| `dsh-meeting-workspace` 0.4.0 | https://github.com/stevejoeyms/ds_plugin | Source provided by its author |
| `@local/data-expert` 0.1.11 | https://github.com/stevejoeyms/ds_analysis | Source provided by its author |
| `@local/aimem-memory` 0.1.34 | https://github.com/stevejoeyms/ds_aimem | MIT; bundles a local BGE embedding runtime |
| `@local/playwrightme-connection` 0.1.13 | https://github.com/stevejoeyms/ds_playwright | Upstream declares UNLICENSED |
| `@local/ds-privacy` 0.1.3 | https://github.com/stevejoeyms/ds_privacy | Source provided by its author |
| `dsh-email-copilot` 0.2.5 | https://github.com/stevejoeyms/dsh_email | Source provided by its author; bundles React, Lucide React, and Tailwind CSS notices in `THIRD-PARTY.txt` |
| `dsh-jira-assistant` 0.1.0-preview.21 | https://github.com/stevejoeyms/dsh-jira | No license detected in the source repository |
| `@local/ppt-expert` 0.1.0 | https://github.com/stevejoeyms/dsh-ppt | No license detected in the source repository; vendors ppt-master (below) |

## Vendored in `@local/ppt-expert`

- `third_party/ppt-master`: MIT License, Copyright (c) 2025-2026 Hugo He (`third_party/ppt-master/LICENSE` inside the package). Its template library includes third-party brand presets and logos; the MIT license does not grant trademark rights.

## Vendored runtimes

- Meeting offline assets include [sherpa-onnx v1.12.23](https://github.com/k2-fsa/sherpa-onnx/releases/tag/v1.12.23) and the [SenseVoice int8 model and tokens](https://huggingface.co/csukuangfj/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17/tree/2365baeacb507f821a0c8120fcee3d484dba7a07). See the upstream terms for each component.
- Python 3.12.14 and Node 24.22.3 from the DSH Desktop runtime (upstream licenses in place).
- Playwright Extension 0.5.0 (Chrome export, Apache-2.0, see extensions/playwright/LICENSE).
- Node.js 24.23.0 and Microsoft Playwright MCP 0.0.85 in the Playwright runtime.
- Python packages vendored into the data-expert and aimem plugin packages; each distribution keeps its license metadata in `*.dist-info`.
- AIMEM local BGE: llama.cpp b13099 CPU server (MIT; LLVM OpenMP under Apache-2.0 WITH LLVM-exception), BAAI/bge-small-zh-v1.5 GGUF model (MIT), and Microsoft VC++ 2015-2022 x64 runtime DLLs 14.50.35719.0 (Microsoft redistributable terms). Full provenance and hashes ship in `@local/aimem-memory/licenses/PROVENANCE.md`.

Review all upstream licenses before redistributing outside your organization.
