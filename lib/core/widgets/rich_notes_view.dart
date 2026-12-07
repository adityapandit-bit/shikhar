import 'package:flutter/material.dart';

import '../curriculum/curriculum_repository.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

/// Calm paper-inspired colour palettes for comfortable long-form study.
enum NotesReaderTheme {
  light(
    label: 'Light',
    pageBg: Color(0xFFFFFFFF),
    surfaceBg: Color(0xFFF6F7FB),
    textPrimary: Color(0xFF1A1D2B),
    textSecondary: Color(0xFF4F566B),
    border: Color(0xFFE6E8F2),
  ),
  paper(
    label: 'Paper',
    pageBg: Color(0xFFFDF8EE),
    surfaceBg: Color(0xFFF5ECDA),
    textPrimary: Color(0xFF2B2318),
    textSecondary: Color(0xFF5D5040),
    border: Color(0xFFE7DAC2),
  ),
  sage(
    label: 'Sage',
    pageBg: Color(0xFFF2F8F4),
    surfaceBg: Color(0xFFE4F0E8),
    textPrimary: Color(0xFF1A2921),
    textSecondary: Color(0xFF455D50),
    border: Color(0xFFD0E3D7),
  );

  final String label;
  final Color pageBg;
  final Color surfaceBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;

  const NotesReaderTheme({
    required this.label,
    required this.pageBg,
    required this.surfaceBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
  });
}

/// Renders structured study notes (headings, callouts, bullets, numbered steps,
/// markdown tables, **bold**, *italic*, and `code` spans) with zero external packages.
class RichNotesContent extends StatelessWidget {
  final String content;
  final Color accent;
  final double fontSize;
  final NotesReaderTheme readerTheme;

  const RichNotesContent({
    super.key,
    required this.content,
    required this.accent,
    this.fontSize = 15.2,
    this.readerTheme = NotesReaderTheme.light,
  });

  @override
  Widget build(BuildContext context) {
    final blocks = _parseBlocks(content);
    if (blocks.isEmpty) {
      return Text(
        'No notes available for this topic yet.',
        style: TextStyle(
          color: readerTheme.textSecondary,
          fontSize: fontSize,
          height: 1.65,
        ),
      );
    }

    final children = <Widget>[];
    for (var i = 0; i < blocks.length; i++) {
      children.add(_buildBlock(blocks[i]));
      if (i != blocks.length - 1) {
        children.add(const SizedBox(height: 10));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildBlock(_NoteBlock block) {
    switch (block.kind) {
      case _BlockKind.h2:
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                block.text,
                style: AppFonts.heading(
                  size: fontSize + 4.2,
                  color: readerTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 42,
                height: 3,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        );
      case _BlockKind.h3:
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 4,
                height: fontSize + 2,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  block.text,
                  style: AppFonts.heading(
                    size: fontSize + 1.4,
                    weight: FontWeight.w600,
                    color: readerTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      case _BlockKind.callout:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border(
              left: BorderSide(color: accent, width: 3.5),
            ),
          ),
          child: _inlineText(
            block.text,
            baseStyle: TextStyle(
              color: readerTheme.textPrimary,
              fontSize: fontSize - 0.3,
              height: 1.62,
            ),
          ),
        );
      case _BlockKind.bullet:
        return Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: fontSize * 0.56, right: 10),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: _inlineText(
                  block.text,
                  baseStyle: TextStyle(
                    color: readerTheme.textPrimary,
                    fontSize: fontSize,
                    height: 1.68,
                  ),
                ),
              ),
            ],
          ),
        );
      case _BlockKind.numbered:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: EdgeInsets.only(top: fontSize * 0.16, right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              constraints: const BoxConstraints(minWidth: 24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                block.numberLabel ?? '1',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: (fontSize - 3).clamp(11, 14),
                ),
              ),
            ),
            Expanded(
              child: _inlineText(
                block.text,
                baseStyle: TextStyle(
                  color: readerTheme.textPrimary,
                  fontSize: fontSize,
                  height: 1.68,
                ),
              ),
            ),
          ],
        );
      case _BlockKind.table:
        return _buildTable(block.rows);
      case _BlockKind.paragraph:
        return _inlineText(
          block.text,
          baseStyle: TextStyle(
            color: readerTheme.textPrimary,
            fontSize: fontSize,
            height: 1.72,
          ),
        );
    }
  }

  Widget _buildTable(List<List<String>> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final colCount = rows.fold<int>(
      0,
      (maxC, r) => r.length > maxC ? r.length : maxC,
    );
    if (colCount == 0) return const SizedBox.shrink();

    final normalized = rows
        .map(
          (r) => List<String>.generate(
            colCount,
            (i) => i < r.length ? r[i] : '',
          ),
        )
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: readerTheme.pageBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: readerTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 320),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.symmetric(
              inside: BorderSide(color: readerTheme.border, width: 0.8),
            ),
            children: [
              for (var r = 0; r < normalized.length; r++)
                TableRow(
                  decoration: BoxDecoration(
                    color: r == 0
                        ? accent.withValues(alpha: 0.11)
                        : (r.isOdd ? readerTheme.pageBg : readerTheme.surfaceBg),
                  ),
                  children: [
                    for (final cell in normalized[r])
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: _inlineText(
                            cell,
                            baseStyle: TextStyle(
                              color: r == 0
                                  ? accent
                                  : readerTheme.textPrimary,
                              fontWeight:
                                  r == 0 ? FontWeight.w700 : FontWeight.w400,
                              fontSize: (fontSize - 1.2).clamp(12, 18),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inlineText(String raw, {required TextStyle baseStyle}) {
    final spans = _parseInlineSpans(raw, baseStyle);
    return SelectableText.rich(TextSpan(children: spans));
  }

  List<InlineSpan> _parseInlineSpans(String input, TextStyle base) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|\*[^*]+\*)');
    var cursor = 0;

    for (final match in pattern.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(TextSpan(
          text: input.substring(cursor, match.start),
          style: base,
        ));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**') && token.length > 4) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: base.copyWith(fontWeight: FontWeight.w700),
        ));
      } else if (token.startsWith('`') &&
          token.endsWith('`') &&
          token.length > 2) {
        spans.add(TextSpan(
          text: ' ${token.substring(1, token.length - 1)} ',
          style: base.copyWith(
            fontFamily: 'monospace',
            fontSize: (base.fontSize ?? 14) * 0.9,
            backgroundColor: accent.withValues(alpha: 0.11),
            color: accent,
            fontWeight: FontWeight.w600,
          ),
        ));
      } else if (token.startsWith('*') &&
          token.endsWith('*') &&
          token.length > 2) {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: base.copyWith(
            fontStyle: FontStyle.italic,
            color: readerTheme.textSecondary,
          ),
        ));
      } else {
        spans.add(TextSpan(text: token, style: base));
      }
      cursor = match.end;
    }

    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor), style: base));
    }
    return spans;
  }

  static List<_NoteBlock> _parseBlocks(String raw) {
    final lines = raw.replaceAll('\r\n', '\n').split('\n');
    final blocks = <_NoteBlock>[];
    final numberedRe = RegExp(r'^(\d+)[\.)]\s+(.*)$');
    final dividerRowRe = RegExp(r'^\|?[\s:\-\|]+\|?$');

    var i = 0;
    while (i < lines.length) {
      final line = lines[i].trim();
      if (line.isEmpty) {
        i++;
        continue;
      }

      // Markdown table block
      if (line.startsWith('|') && line.contains('|')) {
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          final rLine = lines[i].trim();
          i++;
          if (dividerRowRe.hasMatch(rLine) && rLine.contains('-')) {
            continue;
          }
          var inner = rLine;
          if (inner.startsWith('|')) inner = inner.substring(1);
          if (inner.endsWith('|')) {
            inner = inner.substring(0, inner.length - 1);
          }
          rows.add(inner.split('|').map((c) => c.trim()).toList());
        }
        if (rows.isNotEmpty) {
          blocks.add(_NoteBlock.table(rows));
        }
        continue;
      }

      if (line.startsWith('### ')) {
        blocks.add(_NoteBlock(_BlockKind.h3, line.substring(4).trim()));
        i++;
        continue;
      }
      if (line.startsWith('## ')) {
        blocks.add(_NoteBlock(_BlockKind.h2, line.substring(3).trim()));
        i++;
        continue;
      }
      if (line.startsWith('# ')) {
        blocks.add(_NoteBlock(_BlockKind.h2, line.substring(2).trim()));
        i++;
        continue;
      }
      if (line.startsWith('> ')) {
        final calloutLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('> ')) {
          calloutLines.add(lines[i].trim().substring(2).trim());
          i++;
        }
        blocks.add(_NoteBlock(_BlockKind.callout, calloutLines.join('\n')));
        continue;
      }
      if (line.startsWith('- ') || line.startsWith('* ') || line.startsWith('• ')) {
        blocks.add(_NoteBlock(_BlockKind.bullet, line.substring(2).trim()));
        i++;
        continue;
      }
      final numMatch = numberedRe.firstMatch(line);
      if (numMatch != null) {
        blocks.add(_NoteBlock(
          _BlockKind.numbered,
          numMatch.group(2)!.trim(),
          numberLabel: numMatch.group(1),
        ));
        i++;
        continue;
      }

      // Accumulate adjacent plain paragraph lines
      final para = <String>[line];
      i++;
      while (i < lines.length) {
        final next = lines[i].trim();
        if (next.isEmpty ||
            next.startsWith('#') ||
            next.startsWith('> ') ||
            next.startsWith('- ') ||
            next.startsWith('* ') ||
            next.startsWith('• ') ||
            next.startsWith('|') ||
            numberedRe.hasMatch(next)) {
          break;
        }
        para.add(next);
        i++;
      }
      blocks.add(_NoteBlock(_BlockKind.paragraph, para.join(' ')));
    }

    return blocks;
  }
}

enum _BlockKind { h2, h3, callout, bullet, numbered, table, paragraph }

class _NoteBlock {
  final _BlockKind kind;
  final String text;
  final String? numberLabel;
  final List<List<String>> rows;

  const _NoteBlock(this.kind, this.text, {this.numberLabel}) : rows = const [];

  const _NoteBlock.table(this.rows)
      : kind = _BlockKind.table,
        text = '',
        numberLabel = null;
}

/// Simple topic descriptor for the calm full-screen notes reader.
class ReadableTopic {
  final String title;
  final String content;
  final bool isFromSchool;

  const ReadableTopic({
    required this.title,
    required this.content,
    this.isFromSchool = false,
  });
}

/// Calm, distraction-free notes reader with Light / Paper / Sage themes,
/// A- / A+ font sizing, read-time estimate, TOC topic sheet, and prev/next navigation.
class RichNotesReaderScreen extends StatefulWidget {
  final String chapterTitle;
  final String subjectName;
  final Color accent;
  final List<ReadableTopic> topics;
  final int initialIndex;

  const RichNotesReaderScreen({
    super.key,
    required this.chapterTitle,
    required this.subjectName,
    required this.accent,
    required this.topics,
    this.initialIndex = 0,
  });

  @override
  State<RichNotesReaderScreen> createState() => _RichNotesReaderScreenState();
}

class _RichNotesReaderScreenState extends State<RichNotesReaderScreen> {
  final ScrollController _scroll = ScrollController();
  late int _index;
  double _fontSize = 15.4;
  NotesReaderTheme _theme = NotesReaderTheme.paper;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.topics.length - 1);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _goTo(int next) {
    if (next < 0 || next >= widget.topics.length) return;
    setState(() => _index = next);
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _showTopicJumpSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                  'Jump to Topic',
                  style: AppFonts.heading(size: 17),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.chapterTitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.topics.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final t = widget.topics[i];
                      final active = i == _index;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                          side: BorderSide(
                            color: active
                                ? widget.accent.withValues(alpha: 0.5)
                                : AppColors.border,
                          ),
                        ),
                        tileColor: active
                            ? widget.accent.withValues(alpha: 0.08)
                            : Colors.transparent,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: active
                              ? widget.accent
                              : AppColors.surfaceMuted,
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        title: Text(
                          t.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        trailing: t.isFromSchool
                            ? StatusBadge(label: 'School', color: widget.accent)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          _goTo(i);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReadingSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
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
                    const SizedBox(height: 16),
                    Text(
                      'Reading Comfort',
                      style: AppFonts.heading(size: 17),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'PAPER TONE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final tone in NotesReaderTheme.values)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: tone == NotesReaderTheme.sage ? 0 : 8,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  setState(() => _theme = tone);
                                  setSheetState(() {});
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tone.pageBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _theme == tone
                                          ? widget.accent
                                          : tone.border,
                                      width: _theme == tone ? 2 : 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    tone.label,
                                    style: TextStyle(
                                      color: tone.textPrimary,
                                      fontWeight: _theme == tone
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'TEXT SIZE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: _fontSize <= 13
                              ? null
                              : () {
                                  setState(
                                    () => _fontSize =
                                        (_fontSize - 1.2).clamp(13, 21),
                                  );
                                  setSheetState(() {});
                                },
                          child: const Text('A−'),
                        ),
                        Expanded(
                          child: Slider(
                            value: _fontSize,
                            min: 13,
                            max: 21,
                            activeColor: widget.accent,
                            onChanged: (v) {
                              setState(() => _fontSize = v);
                              setSheetState(() {});
                            },
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _fontSize >= 21
                              ? null
                              : () {
                                  setState(
                                    () => _fontSize =
                                        (_fontSize + 1.2).clamp(13, 21),
                                  );
                                  setSheetState(() {});
                                },
                          child: const Text('A+'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topics[_index];
    final readMins = CurriculumRepository.estimateReadMinutes(topic.content);
    final hasPrev = _index > 0;
    final hasNext = _index < widget.topics.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subjectName,
              style: TextStyle(
                color: widget.accent,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.chapterTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.heading(size: 15.5),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Topics list',
            icon: const Icon(Icons.format_list_bulleted_rounded),
            onPressed: _showTopicJumpSheet,
          ),
          IconButton(
            tooltip: 'Reading comfort (theme & font)',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: _showReadingSettings,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AppBackground(
        tintColor: widget.accent,
        quiet: true,
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / widget.topics.length,
              minHeight: 3,
              backgroundColor: widget.accent.withValues(alpha: 0.12),
              color: widget.accent,
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
                      decoration: BoxDecoration(
                        color: _theme.pageBg,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _theme.border),
                        boxShadow: [
                          BoxShadow(
                            color: widget.accent.withValues(alpha: 0.06),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusBadge(
                                label:
                                    'Topic ${_index + 1} of ${widget.topics.length}',
                                color: widget.accent,
                              ),
                              StatusBadge(
                                label: '~$readMins min read',
                                color: AppColors.textSecondary,
                              ),
                              if (topic.isFromSchool)
                                const StatusBadge(
                                  label: 'School Note',
                                  color: AppColors.success,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            topic.title,
                            style: AppFonts.heading(
                              size: 21,
                              color: _theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Divider(color: _theme.border, height: 1),
                          const SizedBox(height: 18),
                          RichNotesContent(
                            content: topic.content,
                            accent: widget.accent,
                            fontSize: _fontSize,
                            readerTheme: _theme,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.96),
                border: const Border(
                  top: BorderSide(color: AppColors.border),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: hasPrev ? () => _goTo(_index - 1) : null,
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                          ),
                          label: const Text('Previous'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      InkWell(
                        onTap: _showTopicJumpSheet,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: widget.accent.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_index + 1}/${widget.topics.length}',
                            style: TextStyle(
                              color: widget.accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: hasNext
                                ? widget.accent
                                : AppColors.success,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: hasNext
                              ? () => _goTo(_index + 1)
                              : () => Navigator.pop(context),
                          icon: Icon(
                            hasNext
                                ? Icons.arrow_forward_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(hasNext ? 'Next Topic' : 'Done Reading'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
