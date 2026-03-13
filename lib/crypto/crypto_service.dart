import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:p2p_debt_manager/core/errors/exceptions.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';

class KeyPairData {
  final String publicKey;
  final String privateKey;

  const KeyPairData({required this.publicKey, required this.privateKey});
}

class CryptoService {
  final Ed25519 _algorithm = Ed25519();

  Future<KeyPairData> generateKeyPair() async {
    try {
      final keyPair = await _algorithm.newKeyPair();
      final publicKey = await keyPair.extractPublicKey();
      final privateKeyBytes = await keyPair.extractPrivateKeyBytes();

      return KeyPairData(
        publicKey: base64Encode(publicKey.bytes),
        privateKey: base64Encode(Uint8List.fromList(privateKeyBytes)),
      );
    } catch (e) {
      appLogger.e('Failed to generate key pair', error: e);
      throw const CryptoException(message: 'Failed to generate key pair');
    }
  }

  Future<String> sign(String payload, String privateKeyBase64) async {
    try {
      final privateKeyBytes = base64Decode(privateKeyBase64);
      final keyPair = await _algorithm.newKeyPairFromSeed(privateKeyBytes);
      final message = utf8.encode(payload);

      final signature = await _algorithm.sign(message, keyPair: keyPair);
      return base64Encode(signature.bytes);
    } catch (e) {
      appLogger.e('Failed to sign payload', error: e);
      throw const CryptoException(message: 'Failed to sign payload');
    }
  }

  Future<bool> verify(
    String payload,
    String signatureBase64,
    String publicKeyBase64,
  ) async {
    try {
      final publicKeyBytes = base64Decode(publicKeyBase64);
      final signatureBytes = base64Decode(signatureBase64);
      final message = utf8.encode(payload);

      final publicKey = SimplePublicKey(
        publicKeyBytes,
        type: KeyPairType.ed25519,
      );

      final signature = Signature(signatureBytes, publicKey: publicKey);
      final isValid = await _algorithm.verify(message, signature: signature);
      return isValid;
    } catch (e) {
      appLogger.e('Failed to verify signature', error: e);
      return false;
    }
  }
}
