import 'package:flutter_test/flutter_test.dart';
import 'package:p2p_debt_manager/crypto/crypto_service.dart';

void main() {
  late CryptoService cryptoService;

  setUp(() {
    cryptoService = CryptoService();
  });

  group('CryptoService', () {
    test('generates key pair with non-empty keys', () async {
      final keyPair = await cryptoService.generateKeyPair();

      expect(keyPair.publicKey, isNotEmpty);
      expect(keyPair.privateKey, isNotEmpty);
      expect(keyPair.publicKey, isNot(equals(keyPair.privateKey)));
    });

    test('generates different key pairs each time', () async {
      final keyPair1 = await cryptoService.generateKeyPair();
      final keyPair2 = await cryptoService.generateKeyPair();

      expect(keyPair1.publicKey, isNot(equals(keyPair2.publicKey)));
      expect(keyPair1.privateKey, isNot(equals(keyPair2.privateKey)));
    });

    test('signs a payload and produces non-empty signature', () async {
      final keyPair = await cryptoService.generateKeyPair();
      const payload = 'test-payload-data';

      final signature = await cryptoService.sign(payload, keyPair.privateKey);

      expect(signature, isNotEmpty);
    });

    test('verifies a valid signature', () async {
      final keyPair = await cryptoService.generateKeyPair();
      const payload = 'transaction|data|to|sign';

      final signature = await cryptoService.sign(payload, keyPair.privateKey);
      final isValid = await cryptoService.verify(
        payload,
        signature,
        keyPair.publicKey,
      );

      expect(isValid, isTrue);
    });

    test('rejects tampered payload', () async {
      final keyPair = await cryptoService.generateKeyPair();
      const payload = 'original-data';

      final signature = await cryptoService.sign(payload, keyPair.privateKey);
      final isValid = await cryptoService.verify(
        'tampered-data',
        signature,
        keyPair.publicKey,
      );

      expect(isValid, isFalse);
    });

    test('rejects wrong public key', () async {
      final keyPair1 = await cryptoService.generateKeyPair();
      final keyPair2 = await cryptoService.generateKeyPair();
      const payload = 'test-data';

      final signature = await cryptoService.sign(payload, keyPair1.privateKey);
      final isValid = await cryptoService.verify(
        payload,
        signature,
        keyPair2.publicKey,
      );

      expect(isValid, isFalse);
    });

    test('different payloads produce different signatures', () async {
      final keyPair = await cryptoService.generateKeyPair();

      final sig1 = await cryptoService.sign('payload1', keyPair.privateKey);
      final sig2 = await cryptoService.sign('payload2', keyPair.privateKey);

      expect(sig1, isNot(equals(sig2)));
    });

    test('signing payload for transaction entity is deterministic', () async {
      final keyPair = await cryptoService.generateKeyPair();
      const payload = 'txn1|Lunch|300|ETB|user1|user1,user2|equal|user1:150,user2:150|2024-01-01T00:00:00.000|1';

      final sig1 = await cryptoService.sign(payload, keyPair.privateKey);
      final sig2 = await cryptoService.sign(payload, keyPair.privateKey);

      expect(sig1, equals(sig2));
    });
  });
}
