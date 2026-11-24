#!/usr/bin/env bash
# Builds the Editora fork of Flowless without Gradle: javac against JavaFX + ReactFX from ~/.m2.
# Usage: scripts/build-jar.sh <version> [out-dir]   (JDK 21+ on PATH or JAVA_HOME; emits Java 21 bytecode)
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=${1:?version, e.g. 0.7.4-editora.1}
OUT=${2:-build/editora}
M2=${M2_REPO:-$HOME/.m2/repository}
# Compile against JavaFX 13: from 19 on, ObservableValue.flatMap clashes with ReactFX Val.flatMap in javac
# (the same bytecode runs on any newer JavaFX; upstream 0.7.4 was built against JDK 9's).
FX=${FX_VERSION:-13}
JAVAC=${JAVA_HOME:+$JAVA_HOME/bin/}javac
JAR=${JAVA_HOME:+$JAVA_HOME/bin/}jar
CP="$M2/org/reactfx/reactfx/2.0-M5/reactfx-2.0-M5.jar"
for m in base graphics controls; do
  j=$(ls "$M2/org/openjfx/javafx-$m/$FX/javafx-$m-$FX"-*.jar | grep -v sources | head -1)
  CP="$CP:$j"
done
rm -rf "$OUT/classes" && mkdir -p "$OUT/classes"
"$JAVAC" --release 21 -nowarn -encoding UTF-8 -cp "$CP" -d "$OUT/classes" $(find src/main/java -name '*.java')
cat > "$OUT/MANIFEST.MF" <<MF
Automatic-Module-Name: org.fxmisc.flowless
Implementation-Title: flowless (Editora fork)
Implementation-Version: $VERSION
MF
cp LICENSE "$OUT/classes/LICENSE"
"$JAR" --create --file "$OUT/flowless-$VERSION.jar" --manifest "$OUT/MANIFEST.MF" --date=2026-01-01T00:00:00Z -C "$OUT/classes" .
(cd src/main/java && "$JAR" --create --file "../../../$OUT/flowless-$VERSION-sources.jar" --date=2026-01-01T00:00:00Z .)
sed "s/@VERSION@/$VERSION/" scripts/flowless.pom.template > "$OUT/flowless-$VERSION.pom"
echo "$OUT/flowless-$VERSION.jar"
