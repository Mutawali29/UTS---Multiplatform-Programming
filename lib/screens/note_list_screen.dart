// lib/screens/note_list_screen.dart

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/note.dart';
import '../helpers/file_helper.dart';
import 'note_editor_screen.dart';

enum SortOption { newest, oldest, titleAsc, titleDesc }

class NoteListScreen extends StatefulWidget {
  const NoteListScreen({super.key});

  @override
  State<NoteListScreen> createState() => _NoteListScreenState();
}

class _NoteListScreenState extends State<NoteListScreen> {
  final FileHelper _fileHelper = FileHelper();
  final TextEditingController _searchController = TextEditingController();

  List<Note> _allNotes = [];
  List<Note> _filteredNotes = [];
  bool _isLoading = true;
  bool _isSearching = false;
  SortOption _sortOption = SortOption.newest;

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _searchController.addListener(_applyFilterAndSort);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Mengambil data catatan dari sistem berkas
  Future<void> _loadNotes() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final notes = await _fileHelper.getAllNotes();

    if (!mounted) return;
    setState(() {
      _allNotes = notes;
      _isLoading = false;
    });
    _applyFilterAndSort();
  }

  // Menerapkan filter pencarian dan urutan ke daftar catatan
  void _applyFilterAndSort() {
    final query = _searchController.text.trim().toLowerCase();
    List<Note> result = _allNotes.where((note) {
      if (query.isEmpty) return true;
      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query);
    }).toList();

    switch (_sortOption) {
      case SortOption.newest:
        result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case SortOption.oldest:
        result.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
        break;
      case SortOption.titleAsc:
        result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case SortOption.titleDesc:
        result.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
        break;
    }

    setState(() => _filteredNotes = result);
  }

  // Menampilkan teks "x menit lalu", "x jam lalu", dll
  String _formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    } else {
      return DateFormat('dd MMM yyyy').format(dateTime);
    }
  }

  // Menghapus catatan setelah konfirmasi pengguna
  Future<void> _deleteNote(String noteId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Catatan'),
        content: const Text(
          'Catatan beserta gambar pendampingnya akan dihapus secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _fileHelper.deleteNote(noteId);
      _loadNotes();
    }
  }

  // Mengekspor & membagikan catatan menggunakan share_plus
  Future<void> _exportNote(String noteId) async {
    try {
      final files = await _fileHelper.exportNote(noteId);
      if (!mounted) return;

      final xFiles = files.map((f) => XFile(f.path)).toList();
      await Share.shareXFiles(
        xFiles,
        text: 'Catatan dari Note-Taking App',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor: $e')),
      );
    }
  }

  // Navigasi ke halaman editor dan memperbarui daftar saat kembali
  Future<void> _navigateToEditor({Note? note}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: note),
      ),
    );
    _loadNotes();
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
      }
    });
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Urutkan berdasarkan',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              _sortTile('Terbaru', SortOption.newest, Icons.arrow_downward),
              _sortTile('Terlama', SortOption.oldest, Icons.arrow_upward),
              _sortTile('Judul (A-Z)', SortOption.titleAsc, Icons.sort_by_alpha),
              _sortTile('Judul (Z-A)', SortOption.titleDesc, Icons.sort_by_alpha),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _sortTile(String label, SortOption option, IconData icon) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: _sortOption == option
          ? const Icon(Icons.check, color: Colors.amber)
          : null,
      onTap: () {
        setState(() => _sortOption = option);
        _applyFilterAndSort();
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Cari catatan...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.white70),
          ),
          style: const TextStyle(color: Colors.white, fontSize: 18),
        )
            : const Text('Catatan'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            tooltip: _isSearching ? 'Tutup pencarian' : 'Cari catatan',
            onPressed: _toggleSearch,
          ),
          IconButton(
            icon: const Icon(Icons.sort),
            tooltip: 'Urutkan',
            onPressed: _showSortOptions,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredNotes.isEmpty
          ? Center(
        child: Text(
          _allNotes.isEmpty
              ? 'Belum ada catatan.\nTekan + untuk membuat catatan baru.'
              : 'Catatan tidak ditemukan.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey),
        ),
      )
          : ListView.builder(
        itemCount: _filteredNotes.length,
        itemBuilder: (context, index) {
          final note = _filteredNotes[index];
          return Card(
            margin: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 4),
            child: ListTile(
              leading: note.hasImage
                  ? const Icon(Icons.image, color: Colors.blue)
                  : const Icon(Icons.article_outlined,
                  color: Colors.grey),
              title: Text(
                note.title.isEmpty ? '(Tanpa judul)' : note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.content.isEmpty
                        ? '(Tidak ada isi)'
                        : note.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatRelativeTime(note.updatedAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
              isThreeLine: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.share,
                        color: Colors.blue),
                    tooltip: 'Bagikan catatan',
                    onPressed: () => _exportNote(note.id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete,
                        color: Colors.red),
                    tooltip: 'Hapus catatan',
                    onPressed: () => _deleteNote(note.id),
                  ),
                ],
              ),
              onTap: () => _navigateToEditor(note: note),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}