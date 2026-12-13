import 'package:dart_secure/dart_secure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('inAppEncrypt / inAppDecrypt (AES)', () {
    test(
      'uses a fresh random IV, so equal inputs give different ciphertexts',
      () {
        final a = inAppEncrypt(text: 'same input', key: 'k');
        final b = inAppEncrypt(text: 'same input', key: 'k');

        expect(a, isNot(equals(b)));
        expect(inAppDecrypt(cipherText: a, key: 'k'), 'same input');
        expect(inAppDecrypt(cipherText: b, key: 'k'), 'same input');
      },
    );

    test('accepts a key of exactly 32 characters', () {
      final key = 'k' * 32;
      final cipher = inAppEncrypt(text: 'payload', key: key);

      expect(inAppDecrypt(cipherText: cipher, key: key), 'payload');
    });

    test('rejects keys longer than 32 characters', () {
      final key = 'k' * 33;

      expect(
        () => inAppEncrypt(text: 'payload', key: key),
        throwsArgumentError,
      );
      expect(
        () => inAppDecrypt(cipherText: 'a:b', key: key),
        throwsArgumentError,
      );
    });

    test('rejects ciphertext that is not in "data:iv" form', () {
      expect(
        () => inAppDecrypt(cipherText: 'no-separator', key: 'k'),
        throwsArgumentError,
      );
      expect(
        () => inAppDecrypt(cipherText: 'a:b:c', key: 'k'),
        throwsArgumentError,
      );
    });

    test('round-trips non-ASCII text', () {
      const text = 'مرحبا - héllo - 你好';
      final cipher = inAppEncrypt(text: text, key: 'unicodeKey');

      expect(inAppDecrypt(cipherText: cipher, key: 'unicodeKey'), text);
    });
  });

  group('symmetricEncrypt / symmetricDecryption (Salsa20)', () {
    test('is deterministic for the same text and keyIV', () {
      const keyIV = 'abcdefgh12345678';

      expect(
        symmetricEncrypt(text: 'x', keyIV: keyIV),
        symmetricEncrypt(text: 'x', keyIV: keyIV),
      );
    });

    test('requires keyIV to be exactly 16 characters', () {
      expect(
        () => symmetricEncrypt(text: 'x', keyIV: 'short'),
        throwsArgumentError,
      );
      expect(
        () => symmetricEncrypt(text: 'x', keyIV: '12345678901234567'),
        throwsArgumentError,
      );
      expect(
        () => symmetricDecryption(cipherText: 'AA==', key: 'short'),
        throwsArgumentError,
      );
    });

    test('only the first 8 characters of keyIV affect the output', () {
      // Documents current behaviour: Salsa20 uses an 8-byte IV taken from
      // keyIV.substring(0, 8); the remaining 8 characters are ignored.
      final a = symmetricEncrypt(text: 'secret', keyIV: '12345678AAAAAAAA');
      final b = symmetricEncrypt(text: 'secret', keyIV: '12345678BBBBBBBB');

      expect(a, equals(b));
    });
  });

  group('hashEncrypt (salted SHA-256)', () {
    test('matches the known SHA-256 digest of plainText + salt', () {
      // sha256("abc") with an empty salt is a published test vector.
      expect(
        hashEncrypt(plainText: 'abc', keyIV: ''),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('changes when the salt changes', () {
      expect(
        hashEncrypt(plainText: 'pw', keyIV: 'salt-1'),
        isNot(equals(hashEncrypt(plainText: 'pw', keyIV: 'salt-2'))),
      );
    });
  });
}
