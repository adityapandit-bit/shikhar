import 'dart:io' show zlib;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/utils/zlib_stored.dart';

void main() {
  group('ZlibStored.encode', () {
    test('emits the zlib header', () {
      final encoded = ZlibStored.encode(const [1, 2, 3]);
      expect(encoded[0], 0x78);
      expect(encoded[1], 0x01);
    });

    test('roundtrips through dart:io zlib for varied lengths', () {
      for (final length in [0, 1, 100, 65535, 65536, 200000]) {
        final data = Uint8List(length);
        for (var i = 0; i < length; i++) {
          data[i] = (i * 2654435761 + 97) & 0xFF;
        }
        final decoded = zlib.decode(ZlibStored.encode(data));
        expect(decoded.length, data.length, reason: 'length @ $length');
        expect(decoded, data, reason: 'content @ $length');
      }
    });

    test('compresses deterministically', () {
      final data = List<int>.generate(1000, (i) => i % 251);
      expect(ZlibStored.encode(data), ZlibStored.encode(data));
    });
  });
}
