/// One completed calculation.
class HistoryEntry {
  const HistoryEntry({
    required this.expression,
    required this.result,
    required this.timestamp,
  });

  /// Canonical expression that was evaluated.
  final String expression;

  /// Canonical literal of the full-precision result.
  final String result;

  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'e': expression,
        'r': result,
        't': timestamp.millisecondsSinceEpoch,
      };

  static HistoryEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final e = json['e'];
    final r = json['r'];
    final t = json['t'];
    if (e is! String || r is! String || t is! int) return null;
    return HistoryEntry(
      expression: e,
      result: r,
      timestamp: DateTime.fromMillisecondsSinceEpoch(t),
    );
  }
}
