class EditorMessage {
  final bool isUser;
  final String text;
  final String? resultImagePath;
  final String? engine;
  final DateTime timestamp;

  const EditorMessage({
    required this.isUser,
    required this.text,
    this.resultImagePath,
    this.engine,
    required this.timestamp,
  });
}
