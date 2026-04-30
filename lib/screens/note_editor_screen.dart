// lib/screens/note_editor_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/note.dart';
import '../helpers/file_helper.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? note;
  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final FileHelper _fileHelper = FileHelper();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  bool _isSaving = false;

  final List<File?> _imageSlots = [null, null, null];
  final List<bool> _isExistingImage = [false, false, false];

  bool get _isEditMode => widget.note != null;
  late final String _resolvedNoteId;

  int get _filledSlots => _imageSlots.where((f) => f != null).length;
  bool get _canAddMore => _filledSlots < FileHelper.maxImages;

  @override
  void initState() {
    super.initState();
    _resolvedNoteId = widget.note?.id ?? _fileHelper.generateNoteId();
    if (_isEditMode) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _loadExistingImages();
    }
  }

  Future<void> _loadExistingImages() async {
    for (int i = 0; i < FileHelper.maxImages; i++) {
      final f = await _fileHelper.getNoteImageFile(_resolvedNoteId, i + 1);
      if (f != null && mounted) {
        setState(() {
          _imageSlots[i] = f;
          _isExistingImage[i] = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (!_canAddMore) return;
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (xFile == null || !mounted) return;
    final emptyIndex = _imageSlots.indexWhere((f) => f == null);
    if (emptyIndex == -1) return;
    setState(() {
      _imageSlots[emptyIndex] = File(xFile.path);
      _isExistingImage[emptyIndex] = false;
    });
  }

  Future<void> _removeImage(int slotIndex) async {
    if (_isExistingImage[slotIndex]) {
      await _fileHelper.deleteNoteImage(_resolvedNoteId, slotIndex + 1);
    }
    setState(() {
      _imageSlots[slotIndex] = null;
      _isExistingImage[slotIndex] = false;
    });
  }

  Future<void> _saveNote() async {
    if (_titleController.text.trim().isEmpty &&
        _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Judul atau isi catatan tidak boleh kosong.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _fileHelper.saveNote(
        _resolvedNoteId,
        _titleController.text.trim(),
        _contentController.text.trim(),
      );
      for (int i = 0; i < FileHelper.maxImages; i++) {
        final file = _imageSlots[i];
        final isNew = !_isExistingImage[i];
        if (file != null && isNew) {
          await _fileHelper.saveNoteImage(_resolvedNoteId, i + 1, file.path);
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan catatan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Catatan' : 'Catatan Baru'),
        actions: [
          _isSaving
              ? const Padding(
            padding: EdgeInsets.all(16),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
              : IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Simpan',
            onPressed: _saveNote,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Judul catatan',
                border: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            TextField(
              controller: _contentController,
              decoration: const InputDecoration(
                hintText: 'Tulis catatanmu di sini...',
                border: InputBorder.none,
              ),
              maxLines: null,
              minLines: 8,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.photo_library_outlined, size: 18, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  'Lampiran Foto ($_filledSlots/${FileHelper.maxImages})',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 140,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (int i = 0; i < FileHelper.maxImages; i++)
                    if (_imageSlots[i] != null) _buildImageTile(i),
                  if (_canAddMore) _buildAddButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageTile(int slotIndex) {
    final file = _imageSlots[slotIndex]!;
    return Container(
      width: 130,
      height: 130,
      margin: const EdgeInsets.only(right: 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(file, width: 130, height: 130, fit: BoxFit.cover),
          ),
          Positioned(
            top: -6,
            right: -6,
            child: GestureDetector(
              onTap: () => _removeImage(slotIndex),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(3),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            bottom: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Foto ${slotIndex + 1}',
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: 130,
        height: 130,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400, width: 1.5),
          borderRadius: BorderRadius.circular(10),
          color: Colors.grey.shade100,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                size: 32, color: Colors.grey.shade500),
            const SizedBox(height: 6),
            Text(
              'Tambah Foto',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}