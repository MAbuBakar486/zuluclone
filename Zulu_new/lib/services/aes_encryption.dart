import 'package:encrypt/encrypt.dart';

class AESEncryptData {
  static Encrypted? encrypted;
  static var decrypted;

  static String? encryptAES(plainText, privatekey) {
    final key = Key.fromUtf8(privatekey.toString().substring(0, 32));
    final iv = IV.fromLength(16);
    final encrypter = Encrypter(AES(key));
    encrypted = encrypter.encrypt(plainText, iv: iv);
    return encrypted!.base64;
  }

  static String? decryptAES(plainText, privatekey) {
    if (plainText == null || plainText.toString().trim().isEmpty) {
      return null;
    }
    if (privatekey == null || privatekey.toString().length < 32) {
      return null;
    }
    try {
      final key = Key.fromUtf8(privatekey.toString().substring(0, 32));
      final iv = IV.fromLength(16);
      final encrypter = Encrypter(AES(key));
      decrypted = encrypter.decrypt(Encrypted.from64(plainText), iv: iv);
      return decrypted.replaceAll(String.fromCharCode(0), "");
    } catch (e) {
      return null;
    }
  }
}
