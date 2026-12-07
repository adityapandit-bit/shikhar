import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/simple_pdf_writer.dart';
import '../../core/widgets/app_widgets.dart';

enum _BoardTool {
  pen,
  highlighter,
  eraser,
  line,
  arrow,
  rect,
  oval,
  axes,
  text,
  laser,
}

enum _BoardSurface {
  white('White', Color(0xFFFFFFFF), Color(0xFFE2E6F0), false),
  paper('Paper', Color(0xFFFDF8EC), Color(0xFFE5D7BC), false),
  ruled('Ruled', Color(0xFFFFFFFF), Color(0xFFD0DCF0), false),
  graph('Graph', Color(0xFFF9FBFF), Color(0xFFCEDAEF), false),
  dotted('Dotted', Color(0xFFFFFFFF), Color(0xFFB9C4DA), false),
  chalk('Chalkboard', Color(0xFF1B3B2E), Color(0xFF2B5644), true);

  final String label;
  final Color bg;
  final Color lineColor;
  final bool isDark;

  const _BoardSurface(this.label, this.bg, this.lineColor, this.isDark);
}

enum _ExportFormat { pdfAllPages, pngCurrentPage }

class _StrokeElement {
  final _BoardTool tool;
  final Color color;
  final double width;
  final List<Offset> points;

  _StrokeElement({
    required this.tool,
    required this.color,
    required this.width,
    required this.points,
  });

  _StrokeElement clone() => _StrokeElement(
        tool: tool,
        color: color,
        width: width,
        points: List<Offset>.from(points),
      );
}

class _TextNoteElement {
  final String id;
  String text;
  Offset position;
  Color color;
  double fontSize;

  _TextNoteElement({
    required this.id,
    required this.text,
    required this.position,
    required this.color,
    required this.fontSize,
  });

  _TextNoteElement clone() => _TextNoteElement(
        id: id,
        text: text,
        position: position,
        color: color,
        fontSize: fontSize,
      );
}

class _BoardAction {
  final _StrokeElement? stroke;
  final _TextNoteElement? addedText;

  const _BoardAction.stroke(this.stroke) : addedText = null;
  const _BoardAction.text(this.addedText) : stroke = null;
}

class _BoardPage {
  _BoardSurface surface;
  final List<_StrokeElement> strokes;
  final List<_TextNoteElement> notes;
  final List<_BoardAction> undoStack;
  final List<_BoardAction> redoStack;

  _BoardPage({
    this.surface = _BoardSurface.white,
    List<_StrokeElement>? strokes,
    List<_TextNoteElement>? notes,
  })  : strokes = strokes ?? [],
        notes = notes ?? [],
        undoStack = [],
        redoStack = [];

  bool get isEmpty => strokes.isEmpty && notes.isEmpty;

  _BoardPage duplicate() => _BoardPage(
        surface: surface,
        strokes: strokes.map((s) => s.clone()).toList(),
        notes: notes.map((n) => n.clone()).toList(),
      );
}

/// Interactive multi-page Teacher Whiteboard (pure Flutter, zero external deps).
/// Supports smooth pen, highlighter, eraser, geometry shapes, X-Y axes, laser
/// pointer, draggable text notes, 6 classroom board surfaces, fullscreen teach
/// mode, and export directly to Supabase chapters as multi-page PDF or PNG.
class TeacherWhiteboardScreen extends StatefulWidget {
  const TeacherWhiteboardScreen({super.key});

  @override
  State<TeacherWhiteboardScreen> createState() =>
      _TeacherWhiteboardScreenState();
}

class _TeacherWhiteboardScreenState extends State<TeacherWhiteboardScreen> {
  static const List<Color> _lightInks = [
    Color(0xFF1A1D2B), // Ink Black
    Color(0xFF4658C7), // Indigo
    Color(0xFF1F8A70), // Emerald
    Color(0xFFD63E4F), // Crimson
    Color(0xFFB86B27), // Amber Brown
    Color(0xFF6D4CC9), // Violet
    Color(0xFF0E7C9E), // Teal
    Color(0xFFFFFFFF), // White (great on chalkboard!)
  ];

  final GlobalKey _canvasKey = GlobalKey();
  final List<_BoardPage> _pages = [_BoardPage()];
  int _pageIndex = 0;

  _BoardTool _tool = _BoardTool.pen;
  Color _color = const Color(0xFF1A1D2B);
  double _strokeWidth = 3.6;
  bool _fullscreen = false;
  bool _exporting = false;
  String? _exportStatus;

  _StrokeElement? _activeStroke;
  final List<Offset> _laserTrail = [];
  Timer? _laserClearTimer;
  int _noteSeq = 1;

  _BoardPage get _page => _pages[_pageIndex];

  bool get _hasAnyContent => _pages.any((p) => !p.isEmpty);

  @override
  void dispose() {
    _laserClearTimer?.cancel();
    super.dispose();
  }

  bool get _isShapeTool =>
      _tool == _BoardTool.line ||
      _tool == _BoardTool.arrow ||
      _tool == _BoardTool.rect ||
      _tool == _BoardTool.oval ||
      _tool == _BoardTool.axes;

  void _switchSurface(_BoardSurface next) {
    final wasDark = _page.surface.isDark;
    setState(() {
      _page.surface = next;
      // Gently flip black <-> white ink so teachers don't draw invisibly.
      if (!wasDark && next.isDark && _color == const Color(0xFF1A1D2B)) {
        _color = const Color(0xFFFFFFFF);
      } else if (wasDark && !next.isDark && _color == const Color(0xFFFFFFFF)) {
        _color = const Color(0xFF1A1D2B);
      }
    });
  }

  void _undo() {
    if (_page.undoStack.isEmpty) return;
    setState(() {
      final action = _page.undoStack.removeLast();
      if (action.stroke != null) {
        _page.strokes.remove(action.stroke);
      } else if (action.addedText != null) {
        _page.notes.removeWhere((n) => n.id == action.addedText!.id);
      }
      _page.redoStack.add(action);
    });
  }

  void _redo() {
    if (_page.redoStack.isEmpty) return;
    setState(() {
      final action = _page.redoStack.removeLast();
      if (action.stroke != null) {
        _page.strokes.add(action.stroke!);
      } else if (action.addedText != null) {
        _page.notes.add(action.addedText!);
      }
      _page.undoStack.add(action);
    });
  }

  Future<void> _clearCurrentPage() async {
    if (_page.isEmpty) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Clear Page ${_pageIndex + 1}?',
      message: 'This erases all strokes and text notes on the current page.',
      confirmLabel: 'Clear page',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _page.strokes.clear();
      _page.notes.clear();
      _page.undoStack.clear();
      _page.redoStack.clear();
    });
  }

  void _addPage() {
    if (_pages.length >= 20) {
      showAppSnackBar(context, 'Maximum 20 board pages per session.');
      return;
    }
    setState(() {
      _pages.add(_BoardPage(surface: _page.surface));
      _pageIndex = _pages.length - 1;
    });
  }

  void _duplicatePage() {
    if (_pages.length >= 20) {
      showAppSnackBar(context, 'Maximum 20 board pages per session.');
      return;
    }
    setState(() {
      _pages.insert(_pageIndex + 1, _page.duplicate());
      _pageIndex = _pageIndex + 1;
    });
  }

  Future<void> _deleteCurrentPage() async {
    if (_pages.length <= 1) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Page ${_pageIndex + 1}?',
      message: 'Are you sure you want to remove this board page?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _pages.removeAt(_pageIndex);
      if (_pageIndex >= _pages.length) _pageIndex = _pages.length - 1;
    });
  }

  void _onPanStart(DragStartDetails details) {
    final pos = details.localPosition;
    if (_tool == _BoardTool.text) return;

    if (_tool == _BoardTool.laser) {
      _laserClearTimer?.cancel();
      setState(() {
        _laserTrail
          ..clear()
          ..add(pos);
      });
      return;
    }

    final width = switch (_tool) {
      _BoardTool.highlighter => _strokeWidth * 4.5,
      _BoardTool.eraser => _strokeWidth * 5.2,
      _ => _strokeWidth,
    };

    setState(() {
      _activeStroke = _StrokeElement(
        tool: _tool,
        color: _color,
        width: width,
        points: _isShapeTool ? [pos, pos] : [pos],
      );
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final pos = details.localPosition;
    if (_tool == _BoardTool.laser) {
      setState(() {
        _laserTrail.add(pos);
        if (_laserTrail.length > 26) _laserTrail.removeAt(0);
      });
      return;
    }
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      if (_isShapeTool) {
        active.points[1] = pos;
      } else {
        if ((pos - active.points.last).distance >= 1.5) {
          active.points.add(pos);
        }
      }
    });
  }

  void _onPanEnd(DragEndDetails _) {
    if (_tool == _BoardTool.laser) {
      _laserClearTimer?.cancel();
      _laserClearTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _laserTrail.clear());
      });
      return;
    }
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      _page.strokes.add(active);
      _page.undoStack.add(_BoardAction.stroke(active));
      _page.redoStack.clear();
      _activeStroke = null;
    });
  }

  Future<void> _onCanvasTapUp(TapUpDetails details) async {
    if (_tool != _BoardTool.text) return;
    await _promptAddOrEditNote(position: details.localPosition);
  }

  Future<void> _promptAddOrEditNote({
    Offset? position,
    _TextNoteElement? existing,
  }) async {
    final ctrl = TextEditingController(text: existing?.text ?? '');
    var fontSize = existing?.fontSize ?? 18.0;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Add Board Text' : 'Edit Board Text'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Formula, label, or key note...',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Size',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  Expanded(
                    child: Slider(
                      value: fontSize,
                      min: 13,
                      max: 34,
                      onChanged: (v) => setDlg(() => fontSize = v),
                    ),
                  ),
                  Text(
                    '${fontSize.round()}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, '__DELETE__'),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: const Text('Delete'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(existing == null ? 'Place' : 'Save'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();

    if (result == null || !mounted) return;
    if (result == '__DELETE__' && existing != null) {
      setState(() {
        _page.notes.removeWhere((n) => n.id == existing.id);
      });
      return;
    }
    if (result.isEmpty) return;

    setState(() {
      if (existing != null) {
        existing.text = result;
        existing.fontSize = fontSize;
        existing.color = _color;
      } else {
        final note = _TextNoteElement(
          id: 'note_${_noteSeq++}',
          text: result,
          position: position ?? const Offset(60, 60),
          color: _color,
          fontSize: fontSize,
        );
        _page.notes.add(note);
        _page.undoStack.add(_BoardAction.text(note));
        _page.redoStack.clear();
      }
    });
  }

  Future<ui.Image> _captureCurrentCanvas({double pixelRatio = 1.6}) async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('Whiteboard canvas is not ready for capture.');
    }
    return boundary.toImage(pixelRatio: pixelRatio);
  }

  Future<void> _openSaveToChapterSheet() async {
    if (!_hasAnyContent) {
      showAppSnackBar(
        context,
        'Draw or write something on the board before saving.',
      );
      return;
    }

    final db = Supabase.instance.client;
    List<Map<String, dynamic>> classes = [];
    List<Map<String, dynamic>> subjects = [];
    List<Map<String, dynamic>> chapters = [];

    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        db.from('learning_classes').select('id, name').order('name'),
        db.from('learning_subjects').select('id, name, class_id').order('name'),
        db
            .from('learning_chapters')
            .select('id, title, subject_id, chapter_number')
            .order('chapter_number'),
      ]);
      classes = results[0];
      subjects = results[1];
      chapters = results[2];
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not load chapters: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
      return;
    }

    if (!mounted) return;
    if (chapters.isEmpty) {
      showAppSnackBar(
        context,
        'Create a Programme, Subject & Chapter first (or import a SHIKHAR Curriculum Pack) to save board notes.',
        isError: true,
      );
      return;
    }

    String? classId = classes.isNotEmpty ? classes.first['id'].toString() : null;
    List<Map<String, dynamic>> classSubjects(String? cid) => cid == null
        ? []
        : subjects.where((s) => s['class_id'].toString() == cid).toList();
    List<Map<String, dynamic>> subjectChapters(String? sid) => sid == null
        ? []
        : chapters.where((c) => c['subject_id'].toString() == sid).toList();

    final initSubs = classSubjects(classId);
    String? subjectId =
        initSubs.isNotEmpty ? initSubs.first['id'].toString() : null;
    final initChs = subjectChapters(subjectId);
    String? chapterId =
        initChs.isNotEmpty ? initChs.first['id'].toString() : null;

    final now = DateTime.now();
    final titleCtrl = TextEditingController(
      text: 'Board Notes (${now.day}/${now.month}/${now.year})',
    );
    final descCtrl = TextEditingController(
      text:
          '${_pages.length} whiteboard page${_pages.length == 1 ? '' : 's'} created during class.',
    );
    var format = _ExportFormat.pdfAllPages;
    var publish = true;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final subs = classSubjects(classId);
          final chs = subjectChapters(subjectId);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Save Whiteboard to Chapter',
                    style: AppFonts.heading(size: 18),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Students will see this directly inside the chapter\'s Resources tab.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: AppFormatters.safeDropdownValue(
                      classId,
                      classes.map((c) => c['id'].toString()),
                    ),
                    decoration: const InputDecoration(labelText: 'Programme'),
                    items: classes
                        .map(
                          (c) => DropdownMenuItem(
                            value: c['id'].toString(),
                            child: Text(c['name'].toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setSheet(() {
                        classId = v;
                        final ns = classSubjects(v);
                        subjectId =
                            ns.isNotEmpty ? ns.first['id'].toString() : null;
                        final nc = subjectChapters(subjectId);
                        chapterId =
                            nc.isNotEmpty ? nc.first['id'].toString() : null;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: AppFormatters.safeDropdownValue(
                      subjectId,
                      subs.map((s) => s['id'].toString()),
                    ),
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: subs
                        .map(
                          (s) => DropdownMenuItem(
                            value: s['id'].toString(),
                            child: Text(s['name'].toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      setSheet(() {
                        subjectId = v;
                        final nc = subjectChapters(v);
                        chapterId =
                            nc.isNotEmpty ? nc.first['id'].toString() : null;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: AppFormatters.safeDropdownValue(
                      chapterId,
                      chs.map((c) => c['id'].toString()),
                    ),
                    decoration: const InputDecoration(labelText: 'Chapter'),
                    items: chs
                        .map(
                          (c) => DropdownMenuItem(
                            value: c['id'].toString(),
                            child: Text(
                              'Ch ${c['chapter_number'] ?? ''}: ${c['title']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setSheet(() => chapterId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    onChanged: (_) => setSheet(() {}),
                    decoration: const InputDecoration(labelText: 'Resource Title'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    minLines: 1,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Short Note (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'EXPORT FORMAT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Text(
                            'PDF (${_pages.length} pg${_pages.length == 1 ? '' : 's'})',
                          ),
                          selected: format == _ExportFormat.pdfAllPages,
                          onSelected: (_) => setSheet(
                            () => format = _ExportFormat.pdfAllPages,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Text('PNG (Page ${_pageIndex + 1})'),
                          selected: format == _ExportFormat.pngCurrentPage,
                          onSelected: (_) => setSheet(
                            () => format = _ExportFormat.pngCurrentPage,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Publish immediately to students',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    value: publish,
                    onChanged: (v) => setSheet(() => publish = v),
                  ),
                  const SizedBox(height: 8),
                  GradientButton(
                    label: format == _ExportFormat.pdfAllPages
                        ? 'Upload Multi-Page PDF'
                        : 'Upload Page PNG',
                    icon: Icons.cloud_upload_outlined,
                    onPressed: chapterId == null || titleCtrl.text.trim().isEmpty
                        ? null
                        : () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final finalTitle = titleCtrl.text.trim();
    final finalDesc = descCtrl.text.trim();
    titleCtrl.dispose();
    descCtrl.dispose();

    if (confirmed != true || chapterId == null || finalTitle.isEmpty || !mounted) {
      return;
    }

    await _performExportAndUpload(
      chapterId: chapterId!,
      title: finalTitle,
      description: finalDesc,
      format: format,
      publish: publish,
    );
  }

  Future<void> _performExportAndUpload({
    required String chapterId,
    required String title,
    required String description,
    required _ExportFormat format,
    required bool publish,
  }) async {
    final originalPage = _pageIndex;
    setState(() {
      _laserTrail.clear();
      _exporting = true;
      _exportStatus = 'Capturing board...';
    });

    String? uploadedPath;
    final db = Supabase.instance.client;

    try {
      final ext = format == _ExportFormat.pngCurrentPage ? 'png' : 'pdf';
      final contentType = format == _ExportFormat.pngCurrentPage
          ? 'image/png'
          : 'application/pdf';

      final bytes = await () async {
        if (format == _ExportFormat.pngCurrentPage) {
          final img = await _captureCurrentCanvas(pixelRatio: 2.0);
          final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          if (byteData == null) throw Exception('PNG encoding failed.');
          return byteData.buffer.asUint8List();
        }
        final rasterPages = <PdfRasterPage>[];
        for (var i = 0; i < _pages.length; i++) {
          if (mounted) {
            setState(() {
              _pageIndex = i;
              _exportStatus = 'Capturing page ${i + 1} of ${_pages.length}...';
            });
          }
          await Future<void>.delayed(const Duration(milliseconds: 60));
          final img = await _captureCurrentCanvas(pixelRatio: 1.4);
          final rawData = await img.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final w = img.width;
          final h = img.height;
          img.dispose();
          if (rawData == null) {
            throw Exception('Could not encode page ${i + 1}.');
          }
          rasterPages.add(
            PdfRasterPage(
              width: w,
              height: h,
              rgbaBytes: rawData.buffer.asUint8List(),
            ),
          );
        }
        if (mounted) {
          setState(() {
            _pageIndex = originalPage;
            _exportStatus = 'Building compressed PDF...';
          });
        }
        return SimplePdfWriter.buildFromRgbaPages(rasterPages, title: title);
      }();

      if (mounted) {
        setState(() {
          _exportStatus =
              'Uploading ${AppFormatters.formatFileSize(bytes.length)}...';
        });
      }

      final slug = title
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final safeSlug = slug.isEmpty ? 'whiteboard' : slug;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storagePath = 'whiteboard/$chapterId/${ts}_$safeSlug.$ext';

      await db.storage.from('learning-resources').uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );
      uploadedPath = storagePath;

      await db.from('learning_resources').insert({
        'chapter_id': chapterId,
        'title': title,
        'description': description.isEmpty ? null : description,
        'resource_type': 'notes',
        'file_path': storagePath,
        'is_published': publish,
      });

      if (!mounted) return;
      showAppSnackBar(
        context,
        'Saved "$title" (${AppFormatters.formatFileSize(bytes.length)}) to chapter!',
      );
    } catch (e) {
      // Clean up orphaned file if DB insert failed after upload.
      if (uploadedPath != null) {
        try {
          await db.storage.from('learning-resources').remove([uploadedPath]);
        } catch (_) {}
      }
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Export failed: ${AppFormatters.friendlyError(e)}',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _pageIndex = originalPage.clamp(0, _pages.length - 1);
          _exporting = false;
          _exportStatus = null;
        });
      }
    }
  }

  void _showSurfaceAndStyleSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Ink, Width & Board Surface', style: AppFonts.heading(size: 17)),
                const SizedBox(height: 12),
                const Text(
                  'INK COLOUR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in _lightInks)
                      GestureDetector(
                        onTap: () {
                          setState(() => _color = c);
                          setSheet(() {});
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == c
                                  ? AppColors.violet
                                  : AppColors.border,
                              width: _color == c ? 3 : 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: _color == c
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 17,
                                  color: c == const Color(0xFFFFFFFF)
                                      ? Colors.black87
                                      : Colors.white,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      'STROKE WIDTH',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_strokeWidth.toStringAsFixed(1)} px',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.violet,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _strokeWidth,
                  min: 1.6,
                  max: 10.0,
                  activeColor: AppColors.violet,
                  onChanged: (v) {
                    setState(() => _strokeWidth = v);
                    setSheet(() {});
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'BOARD SURFACE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _BoardSurface.values)
                      ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: s.bg,
                          radius: 8,
                        ),
                        label: Text(s.label),
                        selected: _page.surface == s,
                        onSelected: (_) {
                          _switchSurface(s);
                          setSheet(() {});
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmLeave() async {
    if (!_hasAnyContent) return true;
    return showConfirmDialog(
      context,
      title: 'Exit Whiteboard?',
      message:
          'Unsaved drawings on your ${_pages.length} board page${_pages.length == 1 ? '' : 's'} will be cleared.',
      confirmLabel: 'Exit',
      destructive: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasAnyContent,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirmLeave();
        if (ok && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFECEFF6),
        appBar: _fullscreen
            ? null
            : AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () async {
                    final ok = await _confirmLeave();
                    if (ok && context.mounted) Navigator.pop(context);
                  },
                ),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Whiteboard', style: AppFonts.heading(size: 16)),
                    Text(
                      'Page ${_pageIndex + 1} of ${_pages.length} · ${_page.surface.label}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: _page.undoStack.isEmpty ? null : _undo,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    tooltip: 'Redo',
                    onPressed: _page.redoStack.isEmpty ? null : _redo,
                    icon: const Icon(Icons.redo_rounded),
                  ),
                  IconButton(
                    tooltip: 'Fullscreen teaching mode',
                    onPressed: () => setState(() => _fullscreen = true),
                    icon: const Icon(Icons.fullscreen_rounded),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 10, left: 2),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.violet,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      onPressed: _exporting ? null : _openSaveToChapterSheet,
                      icon: const Icon(Icons.cloud_upload_outlined, size: 17),
                      label: const Text('Save', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
        body: Stack(
          children: [
            Column(
              children: [
                if (!_fullscreen) _buildPageStrip(),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(_fullscreen ? 0 : 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(_fullscreen ? 0 : 16),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: _fullscreen
                              ? null
                              : Border.all(color: AppColors.border),
                          boxShadow: _fullscreen
                              ? const []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                        ),
                        child: _buildCanvas(),
                      ),
                    ),
                  ),
                ),
                if (!_fullscreen) _buildBottomToolbar(),
              ],
            ),
            if (_fullscreen)
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                right: 12,
                child: Material(
                  elevation: 4,
                  color: AppColors.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Undo',
                        onPressed: _page.undoStack.isEmpty ? null : _undo,
                        icon: const Icon(Icons.undo_rounded, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Redo',
                        onPressed: _page.redoStack.isEmpty ? null : _redo,
                        icon: const Icon(Icons.redo_rounded, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Exit fullscreen',
                        onPressed: () => setState(() => _fullscreen = false),
                        icon: const Icon(Icons.fullscreen_exit_rounded, size: 21),
                      ),
                    ],
                  ),
                ),
              ),
            if (_fullscreen)
              Positioned(
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).padding.bottom + 10,
                child: Center(
                  child: Material(
                    elevation: 6,
                    color: AppColors.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(18),
                    child: _buildCompactToolsRow(),
                  ),
                ),
              ),
            if (_exporting)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.42),
                  child: Center(
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 22,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 14),
                          Text(
                            _exportStatus ?? 'Saving whiteboard...',
                            style: AppFonts.heading(size: 14.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCanvas() {
    return RepaintBoundary(
      key: _canvasKey,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        onTapUp: _onCanvasTapUp,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _WhiteboardPainter(
                surface: _page.surface,
                strokes: _page.strokes,
                activeStroke: _activeStroke,
                laserTrail: _laserTrail,
              ),
            ),
            for (final note in _page.notes)
              Positioned(
                left: note.position.dx,
                top: note.position.dy,
                child: GestureDetector(
                  onPanUpdate: (d) {
                    setState(() => note.position += d.delta);
                  },
                  onDoubleTap: () => _promptAddOrEditNote(existing: note),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _tool == _BoardTool.text
                          ? AppColors.violet.withValues(alpha: 0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: _tool == _BoardTool.text
                          ? Border.all(
                              color: AppColors.violet.withValues(alpha: 0.4),
                            )
                          : null,
                    ),
                    child: Text(
                      note.text,
                      style: TextStyle(
                        color: note.color,
                        fontSize: note.fontSize,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageStrip() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: AppColors.surface,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: _pages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final active = i == _pageIndex;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _pageIndex = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.violet.withValues(alpha: 0.14)
                          : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: active ? AppColors.violet : AppColors.border,
                      ),
                    ),
                    child: Text(
                      'P${i + 1}',
                      style: TextStyle(
                        color: active
                            ? AppColors.violet
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.2,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          IconButton(
            tooltip: 'Add blank page',
            icon: const Icon(Icons.add_box_outlined, size: 20),
            onPressed: _addPage,
          ),
          IconButton(
            tooltip: 'Duplicate page',
            icon: const Icon(Icons.content_copy_rounded, size: 18),
            onPressed: _duplicatePage,
          ),
          if (_pages.length > 1)
            IconButton(
              tooltip: 'Delete page',
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.danger,
              ),
              onPressed: _deleteCurrentPage,
            ),
        ],
      ),
    );
  }

  Widget _buildBottomToolbar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCompactToolsRow(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                children: [
                  for (final c in _lightInks.take(6))
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _color = c),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == c
                                  ? AppColors.violet
                                  : AppColors.border,
                              width: _color == c ? 2.6 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _showSurfaceAndStyleSheet,
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: Text(
                      '${_strokeWidth.toStringAsFixed(0)}px · ${_page.surface.label}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Clear current page',
                    onPressed: _page.isEmpty ? null : _clearCurrentPage,
                    icon: const Icon(
                      Icons.cleaning_services_outlined,
                      size: 19,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactToolsRow() {
    const tools = <(_BoardTool tool, IconData icon, String tip)>[
      (_BoardTool.pen, Icons.edit_rounded, 'Pen'),
      (_BoardTool.highlighter, Icons.brush_rounded, 'Highlighter'),
      (_BoardTool.eraser, Icons.auto_fix_normal_rounded, 'Eraser'),
      (_BoardTool.line, Icons.horizontal_rule_rounded, 'Line'),
      (_BoardTool.arrow, Icons.north_east_rounded, 'Arrow'),
      (_BoardTool.rect, Icons.crop_square_rounded, 'Rectangle'),
      (_BoardTool.oval, Icons.circle_outlined, 'Circle / Oval'),
      (_BoardTool.axes, Icons.add_chart_rounded, 'X-Y Graph Axes'),
      (_BoardTool.text, Icons.title_rounded, 'Text (tap board)'),
      (_BoardTool.laser, Icons.flare_rounded, 'Laser pointer'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in tools)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Tooltip(
                message: item.$3,
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => setState(() => _tool = item.$1),
                  child: Container(
                    width: 40,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _tool == item.$1
                          ? AppColors.violet.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      border: _tool == item.$1
                          ? Border.all(color: AppColors.violet)
                          : null,
                    ),
                    child: Icon(
                      item.$2,
                      size: 20,
                      color: _tool == item.$1
                          ? AppColors.violet
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WhiteboardPainter extends CustomPainter {
  final _BoardSurface surface;
  final List<_StrokeElement> strokes;
  final _StrokeElement? activeStroke;
  final List<Offset> laserTrail;

  _WhiteboardPainter({
    required this.surface,
    required this.strokes,
    required this.activeStroke,
    required this.laserTrail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;

    // 1. Board background surface
    canvas.drawRect(fullRect, Paint()..color = surface.bg);
    _paintSurfacePattern(canvas, size);

    // 2. Isolated layer so BlendMode.clear eraser cleanly removes ONLY ink,
    // leaving notebook lines / graph grids / chalkboard intact!
    canvas.saveLayer(fullRect, Paint());
    for (final s in strokes) {
      _paintStroke(canvas, s);
    }
    if (activeStroke != null) {
      _paintStroke(canvas, activeStroke!);
    }
    canvas.restore();

    // 3. Fading live laser pointer (never saved into PDF/PNG when cleared)
    if (laserTrail.length >= 2) {
      for (var i = 1; i < laserTrail.length; i++) {
        final t = i / laserTrail.length;
        final paint = Paint()
          ..color = const Color(0xFFFF2E55).withValues(alpha: t * 0.85)
          ..strokeWidth = 2.0 + t * 5.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(laserTrail[i - 1], laserTrail[i], paint);
      }
      canvas.drawCircle(
        laserTrail.last,
        6,
        Paint()..color = const Color(0xFFFF2E55),
      );
      canvas.drawCircle(
        laserTrail.last,
        12,
        Paint()..color = const Color(0xFFFF2E55).withValues(alpha: 0.25),
      );
    }
  }

  void _paintSurfacePattern(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = surface.lineColor
      ..strokeWidth = 0.9;

    switch (surface) {
      case _BoardSurface.white:
      case _BoardSurface.paper:
      case _BoardSurface.chalk:
        return;
      case _BoardSurface.ruled:
        const step = 30.0;
        for (double y = step * 1.5; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
        }
        canvas.drawLine(
          const Offset(52, 0),
          Offset(52, size.height),
          Paint()
            ..color = const Color(0xFFE7A4AE)
            ..strokeWidth = 1.2,
        );
        return;
      case _BoardSurface.graph:
        const step = 24.0;
        var col = 0;
        for (double x = 0; x <= size.width; x += step) {
          linePaint.strokeWidth = col % 5 == 0 ? 1.15 : 0.55;
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
          col++;
        }
        var row = 0;
        for (double y = 0; y <= size.height; y += step) {
          linePaint.strokeWidth = row % 5 == 0 ? 1.15 : 0.55;
          canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
          row++;
        }
        return;
      case _BoardSurface.dotted:
        const step = 26.0;
        final dotPaint = Paint()..color = surface.lineColor;
        for (double y = step; y < size.height; y += step) {
          for (double x = step; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), 1.3, dotPaint);
          }
        }
        return;
    }
  }

  void _paintStroke(Canvas canvas, _StrokeElement s) {
    if (s.points.isEmpty) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s.width
      ..isAntiAlias = true;

    if (s.tool == _BoardTool.eraser) {
      paint
        ..blendMode = BlendMode.clear
        ..color = Colors.transparent;
    } else if (s.tool == _BoardTool.highlighter) {
      paint.color = s.color.withValues(alpha: 0.28);
    } else {
      paint.color = s.color;
    }

    switch (s.tool) {
      case _BoardTool.pen:
      case _BoardTool.highlighter:
      case _BoardTool.eraser:
        if (s.points.length == 1) {
          canvas.drawCircle(
            s.points.first,
            s.width / 2,
            paint..style = PaintingStyle.fill,
          );
          return;
        }
        final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
        for (var i = 1; i < s.points.length - 1; i++) {
          final p0 = s.points[i];
          final p1 = s.points[i + 1];
          final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
          path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
        }
        path.lineTo(s.points.last.dx, s.points.last.dy);
        canvas.drawPath(path, paint);
        return;
      case _BoardTool.line:
        canvas.drawLine(s.points.first, s.points.last, paint);
        return;
      case _BoardTool.arrow:
        _drawArrow(canvas, s.points.first, s.points.last, paint);
        return;
      case _BoardTool.rect:
        canvas.drawRect(Rect.fromPoints(s.points.first, s.points.last), paint);
        return;
      case _BoardTool.oval:
        canvas.drawOval(Rect.fromPoints(s.points.first, s.points.last), paint);
        return;
      case _BoardTool.axes:
        _drawAxes(canvas, Rect.fromPoints(s.points.first, s.points.last), paint);
        return;
      case _BoardTool.text:
      case _BoardTool.laser:
        return;
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    canvas.drawLine(start, end, paint);
    final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
    final headLen = (12.0 + paint.strokeWidth * 1.4).clamp(12.0, 26.0);
    const spread = 0.48;
    final p1 = Offset(
      end.dx - headLen * math.cos(angle - spread),
      end.dy - headLen * math.sin(angle - spread),
    );
    final p2 = Offset(
      end.dx - headLen * math.cos(angle + spread),
      end.dy - headLen * math.sin(angle + spread),
    );
    canvas.drawLine(end, p1, paint);
    canvas.drawLine(end, p2, paint);
  }

  void _drawAxes(Canvas canvas, Rect rect, Paint paint) {
    if (rect.width < 20 || rect.height < 20) return;
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    // Horizontal X-axis (double arrows)
    _drawArrow(canvas, Offset(rect.left, cy), Offset(rect.right, cy), paint);
    _drawArrow(canvas, Offset(rect.right, cy), Offset(rect.left, cy), paint);
    // Vertical Y-axis (double arrows)
    _drawArrow(canvas, Offset(cx, rect.bottom), Offset(cx, rect.top), paint);
    _drawArrow(canvas, Offset(cx, rect.top), Offset(cx, rect.bottom), paint);

    // Subtle unit ticks
    final tickPaint = Paint()
      ..color = paint.color.withValues(alpha: 0.75)
      ..strokeWidth = (paint.strokeWidth * 0.65).clamp(1.0, 2.5);
    const tickStep = 24.0;
    const tickHalf = 4.5;
    for (double x = cx + tickStep; x < rect.right - 12; x += tickStep) {
      canvas.drawLine(Offset(x, cy - tickHalf), Offset(x, cy + tickHalf), tickPaint);
    }
    for (double x = cx - tickStep; x > rect.left + 12; x -= tickStep) {
      canvas.drawLine(Offset(x, cy - tickHalf), Offset(x, cy + tickHalf), tickPaint);
    }
    for (double y = cy + tickStep; y < rect.bottom - 12; y += tickStep) {
      canvas.drawLine(Offset(cx - tickHalf, y), Offset(cx + tickHalf, y), tickPaint);
    }
    for (double y = cy - tickStep; y > rect.top + 12; y -= tickStep) {
      canvas.drawLine(Offset(cx - tickHalf, y), Offset(cx + tickHalf, y), tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) => true;
}
