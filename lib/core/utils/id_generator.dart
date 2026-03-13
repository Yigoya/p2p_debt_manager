import 'package:uuid/uuid.dart';

class IdGenerator {
  static const _uuid = Uuid();

  IdGenerator._();

  static String generate() {
    return _uuid.v7();
  }
}
