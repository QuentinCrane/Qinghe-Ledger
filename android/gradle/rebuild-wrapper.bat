@echo off
setlocal enabledelayedexpansion
set ANDROID_ROOT=%~dp0..
set SOURCE_ROOT=%ANDROID_ROOT%\gradle\wrapper-src
set OUTPUT=%ANDROID_ROOT%\gradle\wrapper\gradle-wrapper.jar
set BUILD_DIR=%ANDROID_ROOT%\.wrapper-build
if exist "%BUILD_DIR%" rmdir /s /q "%BUILD_DIR%"
mkdir "%BUILD_DIR%\classes"
dir /s /b "%SOURCE_ROOT%\*.java" > "%BUILD_DIR%\sources.txt"
javac --release 17 -encoding UTF-8 -d "%BUILD_DIR%\classes" @"%BUILD_DIR%\sources.txt"
if errorlevel 1 exit /b 1
jar --create --file "%OUTPUT%" --main-class org.gradle.wrapper.GradleWrapperMain -C "%BUILD_DIR%\classes" .
if errorlevel 1 exit /b 1
rmdir /s /q "%BUILD_DIR%"
echo Rebuilt %OUTPUT%
