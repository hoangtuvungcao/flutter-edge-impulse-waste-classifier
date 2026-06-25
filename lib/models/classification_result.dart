/// Kết quả phân loại từ model AI
class ClassificationResult {
  final String label;
  final String labelVi;
  final double confidence;
  final String emoji;

  ClassificationResult({
    required this.label,
    required this.labelVi,
    required this.confidence,
    required this.emoji,
  });

  /// Map label tiếng Anh sang tiếng Việt + emoji
  static const Map<String, Map<String, String>> labelMap = {
    'cardboard': {'vi': 'Bìa carton', 'emoji': '📦'},
    'glass': {'vi': 'Thủy tinh', 'emoji': '🥛'},
    'metal': {'vi': 'Kim loại', 'emoji': '🥫'},
    'paper': {'vi': 'Giấy', 'emoji': '📄'},
    'plastic': {'vi': 'Nhựa', 'emoji': '🧴'},
    'trash': {'vi': 'Rác thải khác', 'emoji': '🗑️'},
  };

  factory ClassificationResult.fromLabel(String label, double confidence) {
    final info = labelMap[label] ?? {'vi': label, 'emoji': '❓'};
    return ClassificationResult(
      label: label,
      labelVi: info['vi']!,
      confidence: confidence,
      emoji: info['emoji']!,
    );
  }

  @override
  String toString() => '$labelVi: ${(confidence * 100).toStringAsFixed(1)}%';
}
