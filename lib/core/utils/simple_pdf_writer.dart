import 'dart:convert';
import 'dart:typed_data';

import 'zlib_stored.dart';

/// Single raster page to embed inside a pure-Dart PDF document.
class PdfRasterPage {
  final int width;
  final int height;

  /// Pixel data in RGBA order (`width * height * 4` bytes).
  final Uint8List rgbaBytes;

  const PdfRasterPage({
    required this.width,
    required this.height,
    required this.rgbaBytes,
  });
}

/// Zero-dependency ISO 32000-1 (PDF 1.4) multi-page writer with FlateDecode
/// RGB image compression (pure-Dart stored-block zlib — web-safe).
///
/// Designed for exporting Teacher Whiteboard pages directly as standard
/// `application/pdf` files without pulling external PDF packages.
class SimplePdfWriter {
  SimplePdfWriter._();

  static Uint8List buildFromRgbaPages(
    List<PdfRasterPage> pages, {
    String title = 'SHIKHAR Whiteboard Notes',
  }) {
    if (pages.isEmpty) {
      throw ArgumentError('At least one page is required to build a PDF.');
    }

    final buffer = BytesBuilder(copy: false);
    void writeAscii(String text) => buffer.add(ascii.encode(text));

    // PDF header + binary marker comment per PDF 1.4 spec.
    writeAscii('%PDF-1.4\n');
    buffer.add(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);

    // Object numbering:
    // 1: Catalog
    // 2: Pages
    // 3: Info
    // For each page i (0-based):
    //   imgObj     = 4 + i * 3
    //   contentObj = 5 + i * 3
    //   pageObj    = 6 + i * 3
    final totalObjects = 3 + pages.length * 3;
    final offsets = List<int>.filled(totalObjects + 1, 0);

    void startObj(int id) {
      offsets[id] = buffer.length;
      writeAscii('$id 0 obj\n');
    }

    void endObj() {
      writeAscii('\nendobj\n');
    }

    // 1: Catalog
    startObj(1);
    writeAscii('<< /Type /Catalog /Pages 2 0 R >>');
    endObj();

    // 2: Pages
    final kids = <String>[];
    for (var i = 0; i < pages.length; i++) {
      kids.add('${6 + i * 3} 0 R');
    }
    startObj(2);
    writeAscii('<< /Type /Pages /Count ${pages.length} /Kids [${kids.join(' ')}] >>');
    endObj();

    // 3: Info
    final safeTitle = _escapePdfString(title);
    startObj(3);
    writeAscii(
      '<< /Title ($safeTitle) /Creator (SHIKHAR Teacher Whiteboard) '
      '/Producer (SHIKHAR SimplePdfWriter) >>',
    );
    endObj();

    // Embed each page scaled to fit comfortably on standard A4 (842 pt wide edge).
    const double longEdgePt = 842.0;

    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      if (page.width <= 0 || page.height <= 0) {
        throw ArgumentError('Page $i has invalid dimensions.');
      }
      final expectedLen = page.width * page.height * 4;
      if (page.rgbaBytes.length != expectedLen) {
        throw ArgumentError(
          'Page $i RGBA length ${page.rgbaBytes.length} != $expectedLen.',
        );
      }

      final rgb = _rgbaToRgbOnWhite(page.rgbaBytes, page.width * page.height);
      final compressed = ZlibStored.encode(rgb);

      final double ptWidth;
      final double ptHeight;
      if (page.width >= page.height) {
        ptWidth = longEdgePt;
        ptHeight = longEdgePt * (page.height / page.width);
      } else {
        ptHeight = longEdgePt;
        ptWidth = longEdgePt * (page.width / page.height);
      }

      final imgObjId = 4 + i * 3;
      final contentObjId = 5 + i * 3;
      final pageObjId = 6 + i * 3;

      // Image XObject
      startObj(imgObjId);
      writeAscii(
        '<< /Type /XObject /Subtype /Image '
        '/Width ${page.width} /Height ${page.height} '
        '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
        '/Filter /FlateDecode /Length ${compressed.length} >>\nstream\n',
      );
      buffer.add(compressed);
      writeAscii('\nendstream');
      endObj();

      // Page content stream drawing full-bleed image
      final wStr = ptWidth.toStringAsFixed(2);
      final hStr = ptHeight.toStringAsFixed(2);
      final contentBytes = ascii.encode('q\n$wStr 0 0 $hStr 0 0 cm\n/Im0 Do\nQ\n');
      startObj(contentObjId);
      writeAscii('<< /Length ${contentBytes.length} >>\nstream\n');
      buffer.add(contentBytes);
      writeAscii('endstream');
      endObj();

      // Page object
      startObj(pageObjId);
      writeAscii(
        '<< /Type /Page /Parent 2 0 R '
        '/MediaBox [0 0 $wStr $hStr] '
        '/Resources << /XObject << /Im0 $imgObjId 0 R >> >> '
        '/Contents $contentObjId 0 R >>',
      );
      endObj();
    }

    // Cross-reference table
    final xrefOffset = buffer.length;
    writeAscii('xref\n0 ${totalObjects + 1}\n');
    writeAscii('0000000000 65535 f \n');
    for (var id = 1; id <= totalObjects; id++) {
      final padded = offsets[id].toString().padLeft(10, '0');
      writeAscii('$padded 00000 n \n');
    }

    writeAscii(
      'trailer\n<< /Size ${totalObjects + 1} /Root 1 0 R /Info 3 0 R >>\n'
      'startxref\n$xrefOffset\n%%EOF\n',
    );

    return buffer.toBytes();
  }

  static Uint8List _rgbaToRgbOnWhite(Uint8List rgba, int pixelCount) {
    final rgb = Uint8List(pixelCount * 3);
    var src = 0;
    var dst = 0;
    for (var p = 0; p < pixelCount; p++) {
      final r = rgba[src++];
      final g = rgba[src++];
      final b = rgba[src++];
      final a = rgba[src++];
      if (a == 255) {
        rgb[dst++] = r;
        rgb[dst++] = g;
        rgb[dst++] = b;
      } else if (a == 0) {
        rgb[dst++] = 255;
        rgb[dst++] = 255;
        rgb[dst++] = 255;
      } else {
        final inv = 255 - a;
        rgb[dst++] = ((r * a + 255 * inv) ~/ 255);
        rgb[dst++] = ((g * a + 255 * inv) ~/ 255);
        rgb[dst++] = ((b * a + 255 * inv) ~/ 255);
      }
    }
    return rgb;
  }

  static String _escapePdfString(String input) {
    final sb = StringBuffer();
    for (final code in input.codeUnits) {
      if (code < 32 || code > 126) {
        sb.write(' ');
      } else if (code == 40 || code == 41 || code == 92) {
        // (, ), \
        sb.write('\\');
        sb.writeCharCode(code);
      } else {
        sb.writeCharCode(code);
      }
    }
    return sb.toString().trim().isEmpty ? 'SHIKHAR Whiteboard' : sb.toString();
  }
}
