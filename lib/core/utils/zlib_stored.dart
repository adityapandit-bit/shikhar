import 'dart:typed_data';

/// Pure-Dart zlib (RFC 1950) encoder using *stored* DEFLATE blocks
/// (RFC 1951 §3.2.4). Works on every platform — including web builds where
/// `dart:io` is unavailable — and every standard zlib decoder can read the
/// output (it is what PDF FlateDecode expects).
///
/// Output is a bit larger than `dart:io` zlib's default compression, but the
/// whiteboard exports already-compressed PNG pixels, so the loss is minimal.
class ZlibStored {
  ZlibStored._();

  static const int _mod = 65521;
  static const int _maxBlock = 65535;

  /// Compresses [data] into a zlib stream (RFC 1950) with stored blocks.
  static Uint8List encode(List<int> data) {
    final output = BytesBuilder(copy: false);

    // zlib header: CMF=0x78 (32 KiB window, deflate), FLG=0x01.
    // (0x78 * 256 + 0x01) % 31 == 0, so the header check passes.
    output.addByte(0x78);
    output.addByte(0x01);

    var offset = 0;
    while (true) {
      final remaining = data.length - offset;
      final blockLen = remaining > _maxBlock ? _maxBlock : remaining;
      final isLast = offset + blockLen >= data.length;

      // Stored block header: BFINAL bit, BTYPE=00, rest padding zeros.
      output.addByte(isLast ? 0x01 : 0x00);
      output.addByte(blockLen & 0xFF);
      output.addByte((blockLen >> 8) & 0xFF);
      final nlen = (~blockLen) & 0xFFFF;
      output.addByte(nlen & 0xFF);
      output.addByte((nlen >> 8) & 0xFF);

      if (blockLen > 0) {
        output.add(data.sublist(offset, offset + blockLen));
      }

      offset += blockLen;
      if (isLast) break;
    }

    final adler = _adler32(data);
    output.addByte((adler >> 24) & 0xFF);
    output.addByte((adler >> 16) & 0xFF);
    output.addByte((adler >> 8) & 0xFF);
    output.addByte(adler & 0xFF);
    return output.toBytes();
  }

  static int _adler32(List<int> data) {
    var a = 1;
    var b = 0;
    const nmax = 5552;
    var index = 0;
    while (index < data.length) {
      final end = index + nmax < data.length ? index + nmax : data.length;
      while (index < end) {
        a += data[index];
        b += a;
        index++;
      }
      a %= _mod;
      b %= _mod;
    }
    return ((b << 16) | a) & 0xFFFFFFFF;
  }
}
