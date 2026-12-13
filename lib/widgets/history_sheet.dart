import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../logic/calculator_controller.dart';
import '../models/history_entry.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class HistorySheet extends StatefulWidget {
  const HistorySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.sheet,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const HistorySheet(),
    );
  }

  @override
  State<HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<HistorySheet> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy(CalculatorController c, HistoryEntry entry) async {
    final value = c.decimalForEntry(entry);
    if (value == null) return;
    await Clipboard.setData(
        ClipboardData(text: c.formatter.formatForClipboard(value)));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  String _dayLabel(DateTime day, String locale) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    try {
      return DateFormat.yMMMd(locale).format(day);
    } catch (_) {
      return DateFormat.yMMMd().format(day);
    }
  }

  Future<void> _confirmClear(CalculatorController c) async {
    final colors = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.sheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear history?'),
        content: const Text('All saved calculations will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) await c.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CalculatorController>();
    final colors = context.colors;
    final entries = c.history;

    if (entries.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text('No calculations yet',
              style: TextStyle(color: colors.muted, fontSize: 15)),
        ),
      );
    }

    final items = <Object>[];
    DateTime? lastDay;
    for (final e in entries) {
      final day = DateTime(e.timestamp.year, e.timestamp.month, e.timestamp.day);
      if (day != lastDay) {
        items.add(day);
        lastDay = day;
      }
      items.add(e);
    }

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
            child: Row(
              children: [
                Text('History',
                    style: TextStyle(
                        color: colors.resultText,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 12),
                AnimatedOpacity(
                  opacity: _copied ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Text('Copied',
                      style: TextStyle(color: colors.muted, fontSize: 13)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _confirmClear(c),
                  child: const Text('Clear history'),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                if (item is DateTime) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
                    child: Text(
                      _dayLabel(item, c.formatter.locale),
                      style: TextStyle(
                          color: colors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5),
                    ),
                  );
                }
                final entry = item as HistoryEntry;
                final value = c.decimalForEntry(entry);
                return InkWell(
                  onTap: () {
                    c.useHistoryEntry(entry);
                    Navigator.pop(context);
                  },
                  onLongPress: () => _copy(c, entry),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          c.formatter.formatExpression(entry.expression),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: AppFonts.mono,
                              fontSize: 14,
                              color: colors.expressionText),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value == null ? entry.result : c.formatter.formatResult(value),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: AppFonts.mono,
                              fontSize: 24,
                              color: colors.resultText),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
