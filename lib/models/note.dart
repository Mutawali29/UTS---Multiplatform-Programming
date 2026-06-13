// models/note.dart
class Note {
  final String id;
  final String title;
  final String content;
  final bool hasImage;
  final int imageCount;
  final DateTime updatedAt;

  const Note({
    required this.id,
    required this.title,
    required this.content,
    this.hasImage = false,
    this.imageCount = 0,
    required this.updatedAt,
  });
}