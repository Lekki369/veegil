#!/bin/bash
# apply_build_patches.sh
# Applies necessary patches to pub cache plugins for AGP 9 / Gradle 9 compatibility.
# Run this after: flutter pub get
#
# See ANDROID_BUILD_FIXES.md for full details on each fix.

set -e
PUB_CACHE="${PUB_CACHE:-${HOME}/.pub-cache}/hosted/pub.dev"

echo "🔧 Applying Android build patches for AGP 9 compatibility..."
echo ""

# 1. freerasp: fix -flattenpackagehierarchy without package name
FREERASP_RULES="${PUB_CACHE}/freerasp-8.1.0/android/consumer-rules.pro"
if [ -f "$FREERASP_RULES" ]; then
    echo "-flattenpackagehierarchy 'com.aheaditec.talsec_security'" > "$FREERASP_RULES"
    echo "  ✅ Patched freerasp consumer-rules.pro"
else
    echo "  ⏭️  freerasp-8.1.0 not found (skipping — may have been upgraded)"
fi

# 2. biometric_storage: bump compileSdk 31 → 36
BIOMETRIC_BUILD="${PUB_CACHE}/biometric_storage-5.0.1/android/build.gradle"
if [ -f "$BIOMETRIC_BUILD" ]; then
    sed -i '' 's/compileSdk 31/compileSdk 36/' "$BIOMETRIC_BUILD"
    echo "  ✅ Patched biometric_storage compileSdk → 36"
else
    echo "  ⏭️  biometric_storage-5.0.1 not found (skipping — may have been upgraded)"
fi

# 3. secure_application: bump compileSdkVersion 31 → 36
SECURE_APP_BUILD="${PUB_CACHE}/secure_application-4.1.0/android/build.gradle"
if [ -f "$SECURE_APP_BUILD" ]; then
    sed -i '' 's/compileSdkVersion 31/compileSdkVersion 36/' "$SECURE_APP_BUILD"
    echo "  ✅ Patched secure_application compileSdkVersion → 36"
else
    echo "  ⏭️  secure_application-4.1.0 not found (skipping — may have been upgraded)"
fi

echo ""
echo "✅ All patches applied. You can now run: flutter build apk --release"
