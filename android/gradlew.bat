@echo off
setlocal
set APP_HOME=%~dp0
set WRAPPER_JAR=%APP_HOME%gradle\wrapper\gradle-wrapper.jar
if exist "%WRAPPER_JAR%" goto run_wrapper

set CACHE=%USERPROFILE%\.gradle\qinghe-bootstrap
set GRADLE_HOME=%CACHE%\gradle-8.14
if not exist "%GRADLE_HOME%\bin\gradle.bat" (
  if not exist "%CACHE%" mkdir "%CACHE%"
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='%CACHE%\gradle-8.14-all.zip'; Invoke-WebRequest -Uri 'https://services.gradle.org/distributions/gradle-8.14-all.zip' -OutFile $p; Expand-Archive -Path $p -DestinationPath '%CACHE%' -Force"
  if errorlevel 1 exit /b 1
)
call "%GRADLE_HOME%\bin\gradle.bat" %*
exit /b %ERRORLEVEL%

:run_wrapper
java -classpath "%WRAPPER_JAR%" org.gradle.wrapper.GradleWrapperMain %*
exit /b %ERRORLEVEL%
