@echo off
setlocal DisableDelayedExpansion
set "ROOT=%~dp0"
if not defined DSH_HOME set "DSH_HOME=%USERPROFILE%\.dsh"
set "DSH_PROFILE=desktop"
if not defined PLAYWRIGHTME_RUNTIME set "PLAYWRIGHTME_RUNTIME=%ROOT%runtime\playwright\playwrightme.json"
set "DS_PRIVACY_PYTHON=%ROOT%app\resources\runtime\primary-runtime\dependencies\python\python.exe"
set "ELECTRON_RUN_AS_NODE="
cd /d "%ROOT%app"
start "" "%ROOT%app\DeepSeek Harness.exe" %*
