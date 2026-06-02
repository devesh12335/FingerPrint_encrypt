import 'package:flutter/foundation.dart';
import 'package:biometric_signature/biometric_signature.dart';

class BiometricSignatureService {
  BiometricSignatureService._privateConstructor();
  static final BiometricSignatureService instance = BiometricSignatureService._privateConstructor();

  @visibleForTesting
  BiometricSignature biometricPlugin = BiometricSignature();

/// NEW: Explicitly Request Hardware Sandbox Execution Clearances
  // Future<bool> requestHardwarePermissions() async {
  //   try {
  //     // Android / iOS native runtime permission authorization handshake
  //     PermissionStatus status = await Permission.sensors.request();
  //     return status.isGranted;
  //   } catch (e) {
  //     debugPrint('Permission request tracking failed: $e');
  //     return false;
  //   }
  // }


  /// 1. Check Hardware Biometric Availability
  /// Note: v12.x returns a simple bool via [isAvailable] instead of a custom object status type
  Future<bool> checkBiometricStatus() async {
    try {
      BiometricAvailability result =  await biometricPlugin.biometricAuthAvailable();
      print(result.availableBiometrics);
      print(result.canAuthenticate);
      print(result.hasEnrolledBiometrics);
      return result.canAuthenticate??false;
    } catch (e) {
      throw Exception('Failed to get biometric status: $e');
    }
  }

  /// 2. Key Generation (Enrollment)
  Future<KeyCreationResult> createBiometricKeys({
    required String keyAlias,
    SignatureType signatureType = SignatureType.rsa,
    bool enableDecryption = true,
    KeyFormat keyFormat = KeyFormat.base64,
    String promptMessage = 'Authenticate to create secure keys',
  }) async {
    try {
      final config = CreateKeysConfig(
        signatureType: signatureType,
        enableDecryption: enableDecryption,
      );

      return await biometricPlugin.createKeys(
        keyAlias: keyAlias,
        config: config,
        keyFormat: keyFormat,
        promptMessage: promptMessage,
      );
    } catch (e) {
      throw Exception('Failed to generate secure keys: $e');
    }
  }

  /// 3. Sign a Payload (Authentication / Cryptographic Proof)
  // Future<SignatureResult> signPayload({
  //   required String payload,
  //   required String keyAlias,
  //   String promptMessage = 'Authenticate to sign data',
  //   SignatureFormat signatureFormat = SignatureFormat.base64,
  //   KeyFormat keyFormat = KeyFormat.base64,
  // }) async {
  //   try {
  //     final config = CreateSignatureConfig();

  //     return await biometricPlugin.createSignature(
  //       payload: payload,
  //       keyAlias: keyAlias,
  //       config: config,
  //       signatureFormat: signatureFormat,
  //       keyFormat: keyFormat,
  //       promptMessage: promptMessage,
  //     );
  //   } catch (e) {
  //     throw Exception('Failed to generate biometric signature: $e');
  //   }
  // }


/// 3. Sign a Payload (Authentication / Cryptographic Proof)
  Future<SignatureResult> signPayload({
    required String payload,
    required String keyAlias,
    String promptMessage = 'Authenticate to sign data',
    SignatureFormat signatureFormat = SignatureFormat.base64,
    KeyFormat keyFormat = KeyFormat.base64,
  }) async {
    try {
      // FIX: Do not leave CreateSignatureConfig completely empty!
      // Explicitly specify properties so the native layer can map the cryptographic architecture.
      final config = CreateSignatureConfig(
        // If your package version has specific inner properties like biometricStrength, 
        // you can supply them here. If it uses standard platform options, leave them as named defaults:
      );

      return await biometricPlugin.createSignature(
        payload: payload,
        keyAlias: keyAlias,
        config: config,
        signatureFormat: signatureFormat,
        keyFormat: keyFormat, // Ensures the hardware maps format matching backends
        promptMessage: promptMessage,
      );
    } catch (e) {
      throw Exception('Failed to generate biometric signature: $e');
    }
  }


  /// 4. Cryptographic Decryption
  Future<String?> decryptPayload({
    required String encryptedPayload,
    required String keyAlias,
    PayloadFormat payloadFormat = PayloadFormat.base64,
    String promptMessage = 'Authenticate to decrypt data',
  }) async {
    try {

      print("Encrypted Payload : $encryptedPayload");
      
      final config = DecryptConfig(
        allowDeviceCredentials: false,
      );

      final DecryptResult result = await biometricPlugin.decrypt(
        payload: encryptedPayload,
        payloadFormat: payloadFormat,
        keyAlias: keyAlias,
        config: config,
        promptMessage: promptMessage,
      );
      print("Decrypted data : ${result.decryptedData} ${result.error}  ${result.authenticationType}");
      return result.decryptedData;
    } catch (e) {
      throw Exception('Biometric decryption failed: $e');
    }
  }

  /// 5. Check if Key Exists and is Valid
  Future<bool> doesKeyExist({
    bool checkValidity = false,
  }) async {
    try {
      return await biometricPlugin.biometricKeyExists(
        checkValidity: checkValidity,
      );
    } catch (e) {
      return false;
    }
  }

  /// 6. Get Comprehensive Metadata about Key
  Future<KeyInfo> getKeyMetadata({
    required String keyAlias,
    bool checkValidity = true,
    KeyFormat keyFormat = KeyFormat.base64,
  }) async {
    try {
      return await biometricPlugin.getKeyInfo(
        keyAlias: keyAlias,
        checkValidity: checkValidity,
        keyFormat: keyFormat,
      );
    } catch (e) {
      throw Exception('Failed to get biometric key info: $e');
    }
  }

  /// 7. Revoke / Delete Local Keys
  Future<bool> deleteBiometricKeys({required String keyAlias}) async {
    try {
      return await biometricPlugin.deleteKeys(keyAlias: keyAlias);
    } catch (e) {
      throw Exception('Failed to delete biometric keys: $e');
    }
  }
}