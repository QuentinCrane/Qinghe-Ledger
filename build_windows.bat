@echo off
setlocal

where flutter >nul 2>nul
if errorlevel 1 (
  echo ERROR: flutter is not on PATH. Use the same Flutter installation that builds Valora.
  exit /b 1
)
where java >nul 2>nul
if errorlevel 1 (
  echo ERROR: Java is not on PATH. Valora's baseline uses JDK 17.
  exit /b 1
)

call flutter --version || exit /b 1
call java -version || exit /b 1
call flutter pub get || exit /b 1
call dart format . || exit /b 1
call flutter analyze || exit /b 1
call flutter test || exit /b 1
call flutter build apk --debug --no-pub || exit /b 1

echo.
echo APK: %CD%\build\app\outputs\flutter-apk\app-debug.apk
