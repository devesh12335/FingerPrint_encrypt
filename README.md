# Biometric Cryptography Test Suite

A high-performance, secure Flutter demonstration application designed to interact with hardware-bound cryptographic enclaves (**Android Keystore / StrongBox** and **Apple Secure Enclave**). This application evaluates, benchmarks, and debugs asymmetric key generation, cryptographic payload signing, and asymmetric decryption loops entirely on-device using native biometric gates.

---

## 🛠️ Hardware & Architecture Overview

Unlike standard biometric libraries (e.g., `local_auth`) which simply provide a boolean pass/fail flag from the OS software layer, this application interacts directly with the physical secure hardware elements of the mobile device.

```
+-------------------------------------------------------------+
|                     Flutter Mobile App                      |
+-------------------------------------------------------------+
                              │
               via Pigeon Binary Protocol IPC
                              ▼
+-------------------------------------------------------------+
|             Native Android / iOS Security Layer             |
+-------------------------------------------------------------+
                              │
             Biometric Verification Pass (Gatekeeper)
                              ▼
+-------------------------------------------------------------+
|       Secure Hardware Enclave (StrongBox / Apple T2)        |
|  - Private Key never leaves this chip hardware boundary     |
|  - Signs / Decrypts directly inside the processor silicon   |
+-------------------------------------------------------------+

```

---

## 📋 Features & Capability Dashboard

* **Hardware Diagnostics:** Cold-probe underlying device hardware capabilities to verify biometrics compatibility.
* **Cryptographic Enclave Setup:** Generate isolated `RSA` 2048-bit keypairs directly within hardware silicon mapped to a persistent `Key Alias`.
* **Asymmetric Verification Signatures:** Present the biometric sheet to authorize your private key to sign a raw data payload, outputting a verifiable `Base64` signature block.
* **On-Device Cryptographic Decryption:** Decode encrypted data payloads inside the chip using biometrics to unlock the localized private key state.
* **Enclave Memory Purge:** Fully revoke and shred localized key materials instantly from the device's secure hardware storage.

---

## 🚀 Environment Requirements & Setup

### 1. Prerequisites

Ensure you are using the following environment minimums before building:

* **Flutter SDK:** `>=3.19.0`
* **Dart SDK:** `>=3.3.0`
* **Android API Target:** `Level 23 (Android 6.0)` or higher *(Level 30+ recommended for StrongBox features)*
* **iOS Target:** `iOS 11.0` or higher

### 2. Native System Configuration

To safely initialize hardware-level biometric prompts on physical devices, you must declare usage authorization parameters inside your platform manifests:

#### 🤖 Android Setup (`android/app/src/main/AndroidManifest.xml`)

Ensure these declarations reside directly inside the root `<manifest>` bracket. Additionally, your `MainActivity` **must** inherit from `FlutterFragmentActivity` to allow native biometric dialog injection.

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.USE_BIOMETRIC" />
    <uses-permission android:name="android.permission.USE_FINGERPRINT" />

    <application ...>
        <activity
            android:name=".MainActivity"
            ...>
            </activity>
    </application>
</manifest>

```

#### 🍏 iOS Setup (`ios/Runner/Info.plist`)

Add the following key-value pair inside the root `<dict>` element to prevent immediate runtime execution drops:

```xml
<key>NSFaceIDUsageDescription</key>
<string>This application requires access to security hardware to construct cryptographic signing protocols.</string>

```

---

## 📦 Project Directory Layout

Ensure your project contains the files as structured below:

```text
lib/
├── main.dart               # High-fidelity Material 3 Interaction Dashboard UI
└── biometric_service.dart  # Core BiometricSignature Wrapper Service (Singleton)
test/
└── services/
    └── biometric_signature_service_test.dart  # Mocktail Unit Tests for verification pipelines

```

---

## 🏃 Execution & Testing Pipeline

Run the standard initialization sequence from your terminal shell to spin up the codebase:

```bash
# 1. Clean out build-caches to normalize Manifest compilation settings
flutter clean

# 2. Synchronize dependency structures
flutter pub get

# 3. Spin up execution targeting your connected physical handset 
flutter run

```

---

## 🧪 Deep-Dive Code Explanation

### 1. Hardware Initialization Check

`biometricPlugin.biometricAuthAvailable()` contacts the platform's biometric manager to see if the device hardware supports biometrics and has registered prints/faces enrolled. It returns a specialized `BiometricAvailability` model configuration:

```dart
Future<bool> checkBiometricStatus() async {
  try {
    BiometricAvailability result = await biometricPlugin.biometricAuthAvailable();
    return result.canAuthenticate ?? false;
  } catch (e) {
    throw Exception('Failed to get biometric status: $e');
  }
}

```

### 2. Isolated Key Creation

When you call `createBiometricKeys`, the system creates an asymmetric key pair. The **Private Key** is immediately encrypted and locked inside the hardware chip, completely inaccessible to your application code. The accompanying **Public Key** is returned as a plain string:

```dart
final config = CreateKeysConfig(
  signatureType: SignatureType.rsa,
  enableDecryption: true, // Crucial for letting the chip handle decryption math later
);

return await biometricPlugin.createKeys(
  keyAlias: keyAlias,
  config: config,
  keyFormat: keyFormat,
  promptMessage: promptMessage,
);

```

### 3. Verification Roundtrip Loop

The dashboard provides a safe, on-device simulation loop to test your cryptographic capabilities. When you click **Run End-to-End Test Loop**:

1. The app takes your raw input text and signs it using your device's biometric-protected private key.
2. It outputs this secure cryptographic proof into the **Section 4** text field.
3. It then triggers the enclave's decryption pipeline (`decryptPayload`).
4. The system scans your face or fingerprint, unlocks the hardware key space, processes the proof parameters, and safely outputs your verified plain text back onto the screen.

---

## 🛡️ Operational Troubleshooting

* **Problem: The application immediately flags "Permission Denied by User" without showing a prompt.**
* *Fix:* Remove any leftover references to runtime permission packages (like `permission_handler`) from your dependency tree. Biometric permissions are **passively declared** in the manifest file; they do not use runtime popups.


* **Problem: Signing returns an "Empty Signature received" string.**
* *Fix:* Your hardware key context was likely broken by an application reinstall. Tap the **Trash Icon** in Section 2 to completely wipe the existing alias space, then tap **Generate Keypair** to register a fresh, clean cryptographic state.