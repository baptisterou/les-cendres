#!/bin/bash
# Construit l'APK localement, sans GitHub Actions.
# Prérequis : Godot 4.8 + modèles d'export, un JDK, apksig.jar (Maven Central, com.android.tools.build:apksig:2.3.0).
# Godot exige un SDK Android pour exporter ; un SDK « factice » suffit car l'APK est signé ensuite par tools/SignApk.java.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
VERSION_CODE=${1:?code de version}
VERSION_NAME=${2:?nom de version}
sed -i "s/^version\/code=.*/version\/code=$VERSION_CODE/; s/^version\/name=.*/version\/name=\"$VERSION_NAME\"/" export_presets.cfg
mkdir -p build
"$GODOT" --headless --export-release "Android" build/unsigned.apk
java --add-exports java.base/sun.security.x509=ALL-UNNAMED --add-exports java.base/sun.security.pkcs=ALL-UNNAMED \
  --add-exports java.base/sun.security.util=ALL-UNNAMED -cp "${APKSIG_JAR:-/opt/signer/apksig.jar}:${SIGNER_DIR:-/opt/signer}" \
  SignApk build/unsigned.apk build/minuit-palace.apk ../android/release.keystore lescendres cendres-feu
echo "APK : build/minuit-palace.apk"
