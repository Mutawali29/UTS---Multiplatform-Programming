// lib/helpers/file_helper.dart

import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../models/note.dart';

class FileHelper {
  static final FileHelper _instance = FileHelper._internal();
  FileHelper._internal();
  factory FileHelper() => _instance;

  static const int maxImages = 3;

  Future<Directory> _getNotesDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final notesDir = Directory(join(docsDir.path, 'notes'));
    if (!await notesDir.exists()) {
      await notesDir.create(recursive: true);
    }
    return notesDir;
  }

  String generateNoteId() {
    return 'note_${DateTime.now().millisecondsSinceEpoch}';
  }

  // Format: baris 1 = timestamp (epoch ms), baris 2 = title, sisanya = content
  Future<void> saveNote(String noteId, String title, String content) async {
    final notesDir = await _getNotesDirectory();
    final noteDir = Directory(join(notesDir.path, noteId));
    if (!await noteDir.exists()) {
      await noteDir.create(recursive: true);
    }
    final file = File(join(noteDir.path, 'content.txt'));
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    await file.writeAsString('$timestamp\n$title\n$content');
  }

  Future<Note?> readNote(String noteId) async {
    final notesDir = await _getNotesDirectory();
    final file = File(join(notesDir.path, noteId, 'content.txt'));
    if (!await file.exists()) return null;
    final rawContent = await file.readAsString();
    final lines = rawContent.split('\n');

    DateTime updatedAt;
    String title;
    String content;

    // Cek apakah baris pertama adalah timestamp (format baru) atau title (format lama)
    final firstLineAsInt = int.tryParse(lines.first);
    if (firstLineAsInt != null && lines.length > 1) {
      updatedAt = DateTime.fromMillisecondsSinceEpoch(firstLineAsInt);
      title = lines[1];
      content = lines.length > 2 ? lines.sublist(2).join('\n') : '';
    } else {
      // Fallback untuk catatan lama tanpa timestamp
      updatedAt = await file.lastModified();
      title = lines.first;
      content = lines.length > 1 ? lines.sublist(1).join('\n') : '';
    }

    int count = 0;
    for (int i = 1; i <= maxImages; i++) {
      final imgFile = File(join(notesDir.path, noteId, 'image_$i.jpg'));
      if (await imgFile.exists()) count++;
    }
    return Note(
      id: noteId,
      title: title,
      content: content,
      hasImage: count > 0,
      imageCount: count,
      updatedAt: updatedAt,
    );
  }

  Future<List<Note>> getAllNotes() async {
    final notesDir = await _getNotesDirectory();
    final List<String> noteIds = [];
    await for (final entity in notesDir.list()) {
      if (entity is Directory) {
        noteIds.add(entity.path.split(Platform.pathSeparator).last);
      }
    }
    final List<Note> notes = [];
    for (final id in noteIds) {
      final note = await readNote(id);
      if (note != null) notes.add(note);
    }
    // Default: terbaru dulu
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return notes;
  }

  Future<void> saveNoteImage(String noteId, int index, String sourcePath) async {
    assert(index >= 1 && index <= maxImages, 'index harus antara 1 dan $maxImages');
    final notesDir = await _getNotesDirectory();
    final noteDir = Directory(join(notesDir.path, noteId));
    if (!await noteDir.exists()) {
      await noteDir.create(recursive: true);
    }
    final originalBytes = await File(sourcePath).readAsBytes();
    final compressedBytes = await FlutterImageCompress.compressWithList(
      originalBytes,
      quality: 70,
      minWidth: 1080,
      minHeight: 1080,
      format: CompressFormat.jpeg,
    );
    final imageFile = File(join(noteDir.path, 'image_$index.jpg'));
    await imageFile.writeAsBytes(compressedBytes);
  }

  Future<File?> getNoteImageFile(String noteId, int index) async {
    final notesDir = await _getNotesDirectory();
    final imageFile = File(join(notesDir.path, noteId, 'image_$index.jpg'));
    if (!await imageFile.exists()) return null;
    return imageFile;
  }

  Future<List<File>> getAllNoteImages(String noteId) async {
    final List<File> images = [];
    for (int i = 1; i <= maxImages; i++) {
      final f = await getNoteImageFile(noteId, i);
      if (f != null) images.add(f);
    }
    return images;
  }

  Future<void> deleteNoteImage(String noteId, int index) async {
    final notesDir = await _getNotesDirectory();
    final imageFile = File(join(notesDir.path, noteId, 'image_$index.jpg'));
    if (await imageFile.exists()) {
      await imageFile.delete();
    }
  }

  // Mengekspor catatan (+ gambar jika ada) ke direktori sementara untuk dibagikan
  Future<List<File>> exportNote(String noteId) async {
    final notesDir = await _getNotesDirectory();
    final sourceFile = File(join(notesDir.path, noteId, 'content.txt'));
    if (!await sourceFile.exists()) {
      throw Exception('Catatan tidak ditemukan.');
    }
    final note = await readNote(noteId);
    final tempDir = await getTemporaryDirectory();

    final exportFile = File(join(tempDir.path, 'export_$noteId.txt'));
    final exportText =
        '${note?.title ?? ''}\n\n${note?.content ?? ''}';
    await exportFile.writeAsString(exportText);

    final files = <File>[exportFile];
    files.addAll(await getAllNoteImages(noteId));
    return files;
  }

  Future<void> deleteNote(String noteId) async {
    final notesDir = await _getNotesDirectory();
    final noteDir = Directory(join(notesDir.path, noteId));
    if (await noteDir.exists()) {
      await noteDir.delete(recursive: true);
    }
  }
}