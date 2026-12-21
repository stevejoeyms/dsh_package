@echo off
setlocal DisableDelayedExpansion
set "ROOT=%~dp0"
if not defined DSH_HOME set "DSH_HOME=%ROOT%web-home"
if not defined DSH_PROFILE set "DSH_PROFILE=web"
if not defined DSH_WEB_PORT set "DSH_WEB_PORT=18801"
if not defined PLAYWRIGHTME_RUNTIME set "PLAYWRIGHTME_RUNTIME=%ROOT%runtime\playwright\playwrightme.json"
set "DS_PRIVACY_PYTHON=%ROOT%app\resources\runtime\primary-runtime\dependencies\python\python.exe"
set "DSH_INSTALL_DIR=%ROOT%app\resources\app-unpacked\dsh"
set "PATH=%ROOT%app\resources\runtime\primary-runtime\dependencies\python;%PATH%"
set "ELECTRON_RUN_AS_NODE="

if not exist "%ROOT%app\resources\app-unpacked\.asar-sha256" goto :need_setup
if not exist "%DSH_HOME%\profiles\%DSH_PROFILE%\package.json" goto :need_setup
goto :launch

:need_setup
echo [dsh-web] Web runtime or profile is not initialized yet. Running setup-web.cmd...
call "%ROOT%setup-web.cmd" -NoPause
if errorlevel 1 (
  echo [dsh-web] setup-web.cmd failed. See setup.log for details.
  pause
  exit /b 1
)

:launch
echo [dsh-web] Starting DeepSeek Harness Web (pure node.exe, profile=%DSH_PROFILE%, port=%DSH_WEB_PORT%)
echo [dsh-web] DSH_HOME=%DSH_HOME%
echo [dsh-web] Keep this window open while using DSH in your browser.
"%ROOT%runtime\playwright\node\node.exe" --expose-internals "%ROOT%scripts\web-cli.mjs" web --port %DSH_WEB_PORT% %*
set "EXIT_CODE=%ERRORLEVEL%"
if not "%EXIT_CODE%"=="0" (
  echo.
  echo [dsh-web] Process exited with code %EXIT_CODE%.
  pause
)
exit /b %EXIT_CODE%
