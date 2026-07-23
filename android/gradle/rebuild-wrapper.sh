#!/usr/bin/env sh
set -eu
ANDROID_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SOURCE_ROOT="$ANDROID_ROOT/gradle/wrapper-src"
OUTPUT="$ANDROID_ROOT/gradle/wrapper/gradle-wrapper.jar"
BUILD_DIR="$ANDROID_ROOT/.wrapper-build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/classes"
find "$SOURCE_ROOT" -name '*.java' -print > "$BUILD_DIR/sources.txt"
javac --release 17 -encoding UTF-8 -d "$BUILD_DIR/classes" @"$BUILD_DIR/sources.txt"
jar --create --file "$OUTPUT" --main-class org.gradle.wrapper.GradleWrapperMain -C "$BUILD_DIR/classes" .
rm -rf "$BUILD_DIR"
echo "Rebuilt $OUTPUT"
