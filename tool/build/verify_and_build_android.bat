@echo off
setlocal

for %%I in ("%~dp0\..\..") do set "PROJECT_ROOT=%%~fI"
pushd "%PROJECT_ROOT%" || exit /b 1

where flutter >nul 2>nul
if errorlevel 1 (
  echo ERROR: flutter is not on PATH. Use the same Flutter installation that builds Valora.
  goto :failed
)
where java >nul 2>nul
if errorlevel 1 (
  echo ERROR: Java is not on PATH. Valora's baseline uses JDK 17.
  goto :failed
)

call flutter --version || goto :failed
call java -version || goto :failed
call flutter pub get || goto :failed
call dart format --output=none --set-exit-if-changed . || goto :failed
call flutter analyze || goto :failed
call flutter test || goto :failed
call flutter build apk --debug --no-pub || goto :failed

echo.
echo APK: %CD%\build\app\outputs\flutter-apk\app-debug.apk
popd
exit /b 0

:failed
set "EXIT_CODE=%ERRORLEVEL%"
popd
exit /b %EXIT_CODE%
