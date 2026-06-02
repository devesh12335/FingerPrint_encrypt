import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:biometric_signature/biometric_signature.dart';
import 'package:fingerprint/biometric_service.dart'; 

class MockBiometricSignature extends Mock implements BiometricSignature {}

class FakeCreateKeysConfig extends Fake implements CreateKeysConfig {}
class FakeCreateSignatureConfig extends Fake implements CreateSignatureConfig {}
class FakeDecryptConfig extends Fake implements DecryptConfig {}

void main() {
  late BiometricSignatureService service;
  late MockBiometricSignature mockPlugin;

  setUpAll(() {
    registerFallbackValue(FakeCreateKeysConfig());
    registerFallbackValue(FakeCreateSignatureConfig());
    registerFallbackValue(FakeDecryptConfig());
    registerFallbackValue(SignatureType.rsa);
    registerFallbackValue(KeyFormat.base64);
    registerFallbackValue(SignatureFormat.base64);
    registerFallbackValue(PayloadFormat.base64);
  });

  setUp(() {
    mockPlugin = MockBiometricSignature();
    service = BiometricSignatureService.instance;

    // Default stub for key verification checks
    when(() => mockPlugin.biometricKeyExists(
          checkValidity: any(named: 'checkValidity'),
        )).thenAnswer((_) async => true);

    service.biometricPlugin = mockPlugin;
  });

  group('BiometricSignatureService Unit Tests', () {
    const String testKeyAlias = 'test_secure_key';
    const String testPayload = 'sample_payload_data';

    // --- 1. checkBiometricStatus ---
    group('checkBiometricStatus', () {
      test('should return true when hardware says we can authenticate', () async {
        // Updated to use the correct BiometricAvailability properties
        final expectedAvailability = BiometricAvailability(
          canAuthenticate: true,
          hasEnrolledBiometrics: true,
          availableBiometrics: [BiometricType.fingerprint],
          reason: null,
        );
        
        when(() => mockPlugin.biometricAuthAvailable())
            .thenAnswer((_) async => expectedAvailability);

        final result = await service.checkBiometricStatus();

        expect(result, isTrue);
        verify(() => mockPlugin.biometricAuthAvailable()).called(1);
      });

      test('should return false when canAuthenticate parameter maps as null', () async {
        final expectedAvailability = BiometricAvailability(
          canAuthenticate: null,
          hasEnrolledBiometrics: false,
          availableBiometrics: [],
          reason: 'Hardware isolated',
        );
        
        when(() => mockPlugin.biometricAuthAvailable())
            .thenAnswer((_) async => expectedAvailability);

        final result = await service.checkBiometricStatus();

        expect(result, isFalse);
      });

      test('should catch internal platform errors and rethrow clean exception', () async {
        when(() => mockPlugin.biometricAuthAvailable()).thenThrow(Exception('Driver crash'));

        expect(
          () async => await service.checkBiometricStatus(),
          throwsA(isA<Exception>().having((e) => e.toString(), 'message', contains('Failed to get biometric status'))),
        );
      });
    });

    // --- 2. createBiometricKeys ---
    group('createBiometricKeys', () {
      test('should successfully invoke underlying engine and yield public key payload structures', () async {
        final expectedResult = KeyCreationResult(
          publicKey: 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A...',
        );
        
        when(() => mockPlugin.createKeys(
              keyAlias: any(named: 'keyAlias'),
              config: any(named: 'config'),
              keyFormat: any(named: 'keyFormat'),
              promptMessage: any(named: 'promptMessage'),
            )).thenAnswer((_) async => expectedResult);

        final result = await service.createBiometricKeys(
          keyAlias: testKeyAlias,
          signatureType: SignatureType.rsa,
        );

        expect(result.publicKey, 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A...');
      });
    });

    // --- 3. signPayload ---
    group('signPayload', () {
      test('should securely calculate and map cryptographic signature output bytes', () async {
        final expectedSignature = SignatureResult(
          signature: 'BASE64_SIGNATURE_STRING',
        );

        when(() => mockPlugin.createSignature(
              payload: any(named: 'payload'),
              keyAlias: any(named: 'keyAlias'),
              config: any(named: 'config'),
              signatureFormat: any(named: 'signatureFormat'),
              keyFormat: any(named: 'keyFormat'),
              promptMessage: any(named: 'promptMessage'),
            )).thenAnswer((_) async => expectedSignature);

        final result = await service.signPayload(
          payload: testPayload,
          keyAlias: testKeyAlias,
        );

        expect(result.signature, 'BASE64_SIGNATURE_STRING');
      });
    });

    // --- 4. decryptPayload ---
    group('decryptPayload', () {
      test('should parse DecryptResult to unpack unencrypted plain text credentials strings', () async {
        final expectedDecryptResult = DecryptResult(decryptedData: 'plain_text_credentials');
        
        when(() => mockPlugin.decrypt(
              payload: any(named: 'payload'),
              payloadFormat: any(named: 'payloadFormat'),
              keyAlias: any(named: 'keyAlias'),
              config: any(named: 'config'),
              promptMessage: any(named: 'promptMessage'),
            )).thenAnswer((_) async => expectedDecryptResult);

        final result = await service.decryptPayload(
          encryptedPayload: 'BASE64_ENCRYPTED_BLOB',
          keyAlias: testKeyAlias,
        );

        expect(result, 'plain_text_credentials');
      });
    });

    // --- 5. doesKeyExist ---
    group('doesKeyExist', () {
      test('should return true if target security key structure resides in hardware storage', () async {
        when(() => mockPlugin.biometricKeyExists(
              checkValidity: any(named: 'checkValidity'),
            )).thenAnswer((_) async => true);

        final result = await service.doesKeyExist(checkValidity: true);

        expect(result, isTrue);
      });

      test('should return false and swallow error gracefully if key validation checks crash', () async {
        when(() => mockPlugin.biometricKeyExists(
              checkValidity: any(named: 'checkValidity'),
            )).thenThrow(Exception('Keystore isolated'));

        final result = await service.doesKeyExist();

        expect(result, isFalse);
      });
    });

    // --- 6. getKeyMetadata ---
    group('getKeyMetadata', () {
      test('should extract key properties via KeyInfo metadata map structure without prompting user UI', () async {
        final expectedKeyInfo = KeyInfo(
          exists: true,
          isValid: true,
          algorithm: 'RSA',
          keySize: 2048,
          isHybridMode: false,
          publicKey: 'PUBLIC_KEY_STRING',
        );

        when(() => mockPlugin.getKeyInfo(
              keyAlias: any(named: 'keyAlias'),
              checkValidity: any(named: 'checkValidity'),
              keyFormat: any(named: 'keyFormat'),
            )).thenAnswer((_) async => expectedKeyInfo);

        final result = await service.getKeyMetadata(keyAlias: testKeyAlias);

        expect(result.exists, isTrue);
        expect(result.algorithm, 'RSA');
        expect(result.publicKey, 'PUBLIC_KEY_STRING');
      });
    });

    // --- 7. deleteBiometricKeys ---
    group('deleteBiometricKeys', () {
      test('should return true when engine finishes revoking secure key material targets', () async {
        when(() => mockPlugin.deleteKeys(keyAlias: any(named: 'keyAlias')))
            .thenAnswer((_) async => true);

        final result = await service.deleteBiometricKeys(keyAlias: testKeyAlias);

        expect(result, isTrue);
        verify(() => mockPlugin.deleteKeys(keyAlias: testKeyAlias)).called(1);
      });
    });
  });
}