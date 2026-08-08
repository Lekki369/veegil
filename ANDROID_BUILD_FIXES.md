# Android Build Fixes — AGP 9 / Gradle 9 Compatibility

> **Date:** August 2026  
> **Flutter:** 3.44.8 · **Gradle:** 9.1.0 · **AGP:** 9.0.1  
> **Author:** Build team

---

## Overview

Flutter 3.44.x ships with **Android Gradle Plugin (AGP) 9.0.1** and **Gradle 9.1.0** by default. Several of our third-party plugins were not yet updated for these versions, causing the release build (`flutter build apk --release`) to fail with multiple errors.

This document describes each issue and the fix applied so other developers can reproduce a working build.

---

## 1. Missing Java 17 Toolchain

### Error

```
Cannot find a Java installation on your machine matching:
{languageVersion=17, vendor=any vendor, ...}
Toolchain download repositories have not been configured.
```

### Cause

The `biometric_storage` plugin declares `jvmToolchain(17)` in its `build.gradle`, which tells Gradle to find or download a Java 17 JDK. However, Gradle 9 does not configure a toolchain download repository by default.

### Fix (project-level)

Added the **foojay-resolver-convention** plugin (v1.0.0) to `android/settings.gradle.kts`:

```kotlin
plugins {
    // ... existing plugins ...
    id("org.gradle.toolchains.foojay-resolver-convention") version "1.0.0"
}
```

> **⚠️ Important:** Version **1.0.0** is required. Older versions (e.g. 0.9.0) reference the removed `JvmVendorSpec.IBM_SEMERU` constant and will fail on Gradle 9.

---

## 2. `JvmVendorSpec.IBM_SEMERU` Removed in Gradle 9

### Error

```
Class org.gradle.jvm.toolchain.JvmVendorSpec does not have member field
'org.gradle.jvm.toolchain.JvmVendorSpec IBM_SEMERU'
```

### Cause

`JvmVendorSpec.IBM_SEMERU` was deprecated in Gradle 8.x and fully removed in Gradle 9.0. The `foojay-resolver-convention` plugin v0.9.0 still referenced it internally.

### Fix

Resolved by using `foojay-resolver-convention` **v1.0.0** (see fix #1 above), which uses the renamed `JvmVendorSpec.IBM` constant.

---

## 3. freeRASP ProGuard Rule Rejected by AGP 9

### Error

```
Global keep option -flattenpackagehierarchy was specified as a consumerProguardFile
in .../freerasp-8.1.0/android/consumer-rules.pro.
It should not be used in a consumer configuration file without specifying a package.
```

### Cause

`freerasp` 8.1.0 ships a `consumer-rules.pro` containing just `-flattenpackagehierarchy` (no package name). AGP 9 now enforces that this rule must specify a target package when used in a consumer ProGuard configuration.

### Fix (pub cache patch)

Edit the file at:  
`~/.pub-cache/hosted/pub.dev/freerasp-8.1.0/android/consumer-rules.pro`

**Before:**
```
-flattenpackagehierarchy
```

**After:**
```
-flattenpackagehierarchy 'com.aheaditec.talsec_security'
```

---

## 4. `compileSdk 31` Too Low for AndroidX Dependencies

### Error

```
Dependency 'androidx.core:core-ktx:1.13.1' requires libraries and applications that
depend on it to compile against version 34 or later of the Android APIs.

:biometric_storage is currently compiled against android-31.
```

(Same error repeated for `secure_application` and ~26 AndroidX transitive dependencies.)

### Cause

Both `biometric_storage` (5.0.1) and `secure_application` (4.1.0) declare `compileSdk 31` / `compileSdkVersion 31` in their `android/build.gradle`. Their transitive AndroidX dependencies (core-ktx, lifecycle, savedstate, etc.) now require `compileSdk 34` or higher.

### Fix (pub cache patch)

**biometric_storage** — Edit `~/.pub-cache/hosted/pub.dev/biometric_storage-5.0.1/android/build.gradle`:

```diff
 android {
     namespace "design.codeux.biometric_storage"
-    compileSdk 31
+    compileSdk 36
 }
```

**secure_application** — Edit `~/.pub-cache/hosted/pub.dev/secure_application-4.1.0/android/build.gradle`:

```diff
 android {
     namespace "org.jezequel.secure_application"
-    compileSdkVersion 31
+    compileSdkVersion 36
 }
```

---

## Quick Setup Script

Run this after `flutter pub get` to apply all pub cache patches automatically:

```bash
#!/bin/bash
# apply_build_patches.sh — Run after flutter pub get

set -e
PUB_CACHE="${HOME}/.pub-cache/hosted/pub.dev"

echo "Patching freerasp consumer-rules.pro..."
echo "-flattenpackagehierarchy 'com.aheaditec.talsec_security'" \
  > "${PUB_CACHE}/freerasp-8.1.0/android/consumer-rules.pro"

echo "Patching biometric_storage compileSdk..."
sed -i '' "s/compileSdk 31/compileSdk 36/" \
  "${PUB_CACHE}/biometric_storage-5.0.1/android/build.gradle"

echo "Patching secure_application compileSdkVersion..."
sed -i '' "s/compileSdkVersion 31/compileSdkVersion 36/" \
  "${PUB_CACHE}/secure_application-4.1.0/android/build.gradle"

echo "✅ All patches applied."
```

Save as `scripts/apply_build_patches.sh` and run with `bash scripts/apply_build_patches.sh`.

---

## Remaining Warnings (Non-Blocking)

The build produces the following warning:

```
WARNING: Your app uses the following plugins that apply Kotlin Gradle Plugin (KGP):
biometric_storage, freerasp, secure_application
Future versions of Flutter will fail to build if your app uses plugins that apply KGP.
```

These plugins apply their own bundled KGP instead of using Flutter's Built-in Kotlin. This is currently allowed because `android.builtInKotlin=false` is set in `android/gradle.properties`, but **will become an error in a future Flutter release**.

**Action required:** Monitor these plugins for new releases that support Built-in Kotlin:
- [`biometric_storage`](https://github.com/authpass/biometric_storage) — currently 5.0.1
- [`freerasp`](https://github.com/AheadIT-GmbH/freeRASP-Flutter) — currently 8.1.0
- [`secure_application`](https://pub.dev/packages/secure_application) — currently 4.1.0

---

## Summary of Changes

| Scope | File | Change |
|-------|------|--------|
| ✅ Project | `android/settings.gradle.kts` | Added `foojay-resolver-convention` v1.0.0 |
| ⚠️ Pub cache | `freerasp-8.1.0/android/consumer-rules.pro` | Added package to `-flattenpackagehierarchy` |
| ⚠️ Pub cache | `biometric_storage-5.0.1/android/build.gradle` | `compileSdk 31` → `36` |
| ⚠️ Pub cache | `secure_application-4.1.0/android/build.gradle` | `compileSdkVersion 31` → `36` |

> **⚠️ Pub cache patches are lost** when running `flutter pub cache clean`, `flutter pub get` after clearing cache, or when upgrading these packages. Use the setup script above after a fresh `flutter pub get`.
