# 📝 Note-Taking App — Modul 4

> Aplikasi pencatatan berbasis Flutter dengan penyimpanan berkas lokal menggunakan `dart:io` dan `path_provider`.

---

## 🎯 Deskripsi Proyek

**Note-Taking App** adalah aplikasi mobile multiplatform yang dibangun menggunakan Flutter. Aplikasi ini memungkinkan pengguna untuk membuat, mengedit, menghapus, mencari, mengurutkan, dan membagikan catatan secara lokal di perangkat — tanpa memerlukan koneksi internet atau server eksternal.

Proyek ini merupakan implementasi praktis dari konsep **penyimpanan berkas lokal** pada Flutter, mencakup penggunaan `getApplicationDocumentsDirectory()` untuk data permanen dan `getTemporaryDirectory()` untuk data sementara, serta integrasi package eksternal untuk fitur berbagi (`share_plus`) dan pemformatan tanggal (`intl`).

---

## ✨ Fitur Utama

| Fitur | Deskripsi |
|---|---|
| 📋 **Buat Catatan** | Tambah catatan baru dengan judul dan isi |
| ✏️ **Edit Catatan** | Ubah judul, isi, maupun lampiran foto |
| 🗑️ **Hapus Catatan** | Hapus catatan beserta seluruh lampirannya |
| 🖼️ **Lampiran 3 Foto** | Lampirkan hingga 3 foto per catatan dalam tampilan horizontal |
| 🔍 **Pencarian Catatan** | Cari catatan berdasarkan judul atau isi secara realtime |
| ⏱️ **Timestamp Relatif** | Menampilkan kapan catatan terakhir diubah (mis. "5 menit lalu") |
| ↕️ **Sorting Catatan** | Urutkan berdasarkan terbaru, terlama, atau judul (A-Z / Z-A) |
| 📤 **Ekspor & Bagikan** | Ekspor catatan beserta foto lampiran dan bagikan via aplikasi lain |
| 💾 **Penyimpanan Permanen** | Data catatan tersimpan permanen meski app dimatikan |

---

## 🗂️ Struktur Direktori

```
modul4/
├── lib/
│   ├── helpers/
│   │   └── file_helper.dart        # Logika baca/tulis/hapus/ekspor file
│   ├── models/
│   │   └── note.dart               # Model data catatan (+ timestamp)
│   ├── screens/
│   │   ├── note_list_screen.dart   # Halaman daftar, pencarian & sorting catatan
│   │   └── note_editor_screen.dart # Halaman buat/edit catatan
│   └── main.dart                   # Entry point aplikasi
├── pubspec.yaml
└── README.md
```

---

## 🏗️ Arsitektur Penyimpanan

```
Android Device Storage
│
├── 📁 app_flutter/notes/                    ← getApplicationDocumentsDirectory()
│   ├── 📁 note_1714000000000/               ← folder per catatan
│   │   ├── 📄 content.txt                   ← timestamp, judul & isi catatan
│   │   ├── 🖼️ image_1.jpg                   ← foto lampiran 1
│   │   ├── 🖼️ image_2.jpg                   ← foto lampiran 2
│   │   └── 🖼️ image_3.jpg                   ← foto lampiran 3
│   └── 📁 note_1714000000999/
│       └── 📄 content.txt
│
└── 📁 cache/                                ← getTemporaryDirectory()
    └── 📄 export_note_1714000000000.txt     ← hasil ekspor (dibagikan via share_plus)
```

---

## 📦 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  path_provider: ^2.1.2    # Akses direktori sistem (Documents & Temp)
  path: ^1.9.0             # Manipulasi path file lintas platform
  image_picker: ^1.0.7     # Pilih foto dari galeri perangkat
  flutter_image_compress: ^2.1.0  # Kompresi gambar sebelum disimpan
  share_plus: ^10.1.4      # Membagikan hasil ekspor catatan & gambar
  intl: ^0.19.0            # Pemformatan tanggal untuk timestamp catatan

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
```

---

## 🔑 Konsep Penyimpanan Utama

### 📁 `getApplicationDocumentsDirectory()` — Data Permanen

Digunakan untuk menyimpan semua data catatan yang harus bertahan lama. Data di direktori ini **tidak akan dihapus** oleh sistem secara otomatis, bahkan pada iOS di-backup ke iCloud.

```dart
Future<Directory> _getNotesDirectory() async {
  final docsDir = await getApplicationDocumentsDirectory();
  final notesDir = Directory(join(docsDir.path, 'notes'));
  if (!await notesDir.exists()) {
    await notesDir.create(recursive: true);
  }
  return notesDir;
}
```

✅ **Digunakan untuk:** `saveNote()`, `readNote()`, `saveNoteImage()`, `deleteNote()`

---

### 🗑️ `getTemporaryDirectory()` — Data Sementara

Digunakan untuk menyimpan file ekspor yang hanya dibutuhkan sesaat sebelum dibagikan. Sistem operasi **boleh menghapusnya kapan saja** saat storage menipis tanpa konfirmasi pengguna.

```dart
Future<List<File>> exportNote(String noteId) async {
  final tempDir = await getTemporaryDirectory();
  final exportFile = File(join(tempDir.path, 'export_$noteId.txt'));
  await exportFile.writeAsString(exportText);

  final files = <File>[exportFile];
  files.addAll(await getAllNoteImages(noteId));
  return files;
}
```

✅ **Digunakan untuk:** `exportNote()` — menghasilkan file `.txt` (+ foto lampiran) sementara untuk dibagikan via `Share.shareXFiles()`

---

## 🖼️ Sistem Multi-Foto (Soal 5)

Aplikasi mendukung hingga **3 foto per catatan** dengan mekanisme slot berbasis indeks.

### Penamaan File
```
image_1.jpg  ← slot pertama
image_2.jpg  ← slot kedua
image_3.jpg  ← slot ketiga
```

### Method Utama di `FileHelper`

```dart
// Simpan gambar berdasarkan indeks (1–3)
Future<void> saveNoteImage(String noteId, int index, String sourcePath)

// Hapus satu gambar tanpa memengaruhi slot lain
Future<void> deleteNoteImage(String noteId, int index)

// Ambil file gambar berdasarkan indeks
Future<File?> getNoteImageFile(String noteId, int index)
```

### Properti `imageCount` di Model `Note`

```dart
class Note {
  final String id;
  final String title;
  final String content;
  final bool hasImage;
  final int imageCount;   // jumlah foto yang terlampir (0–3)
  final DateTime updatedAt; // waktu terakhir catatan diubah
}
```

---

## 🆕 Fitur Tambahan (Peningkatan Modul 4)

### 🔍 Pencarian Catatan

Tombol search di AppBar mengubah tampilan menjadi `TextField` pencarian. Daftar catatan difilter secara realtime berdasarkan kecocokan teks pada judul **dan** isi catatan (case-insensitive).

```dart
List<Note> result = _allNotes.where((note) {
  return note.title.toLowerCase().contains(query) ||
      note.content.toLowerCase().contains(query);
}).toList();
```

### ⏱️ Timestamp & Waktu Relatif

Setiap kali `saveNote()` dipanggil, timestamp (`millisecondsSinceEpoch`) disimpan sebagai baris pertama `content.txt`. Saat dibaca, timestamp dikonversi menjadi teks relatif seperti **"Baru saja"**, **"5 menit lalu"**, **"2 jam lalu"**, atau tanggal lengkap jika lebih dari 7 hari.

```dart
// Format baru: timestamp\ntitle\ncontent
final timestamp = DateTime.now().millisecondsSinceEpoch;
await file.writeAsString('$timestamp\n$title\n$content');
```

> Catatan lama tanpa timestamp tetap kompatibel — sistem otomatis fallback menggunakan `lastModified()` pada file.

### ↕️ Sorting Catatan

Tombol sort menampilkan bottom sheet dengan 4 opsi pengurutan:

| Opsi | Urutan |
|---|---|
| Terbaru | `updatedAt` descending (default) |
| Terlama | `updatedAt` ascending |
| Judul (A-Z) | `title` ascending |
| Judul (Z-A) | `title` descending |

### 📤 Ekspor & Bagikan via `share_plus`

Fitur ekspor sebelumnya hanya menyimpan file ke direktori cache dan menampilkan path di SnackBar (tidak dapat diakses pengguna secara langsung). Sekarang, `exportNote()` mengembalikan file teks **beserta seluruh foto lampiran**, lalu langsung dibuka dialog share bawaan sistem (WhatsApp, Email, Drive, dll) melalui `Share.shareXFiles()`.

```dart
final files = await _fileHelper.exportNote(noteId);
final xFiles = files.map((f) => XFile(f.path)).toList();
await Share.shareXFiles(xFiles, text: 'Catatan dari Note-Taking App');
```

---

## 🔄 Alur Kerja Aplikasi

```
App Launch
    │
    ▼
NoteListScreen
    │
    ├── [Tap 🔍] ─────────────► Mode pencarian → filter realtime
    │
    ├── [Tap ↕️] ─────────────► Bottom sheet pilihan sorting
    │
    ├── [Tap +] ──────────────► NoteEditorScreen (mode: baru)
    │                                │
    │                                ├── Isi judul & konten
    │                                ├── Lampirkan foto (maks 3)
    │                                └── [Simpan] ──► saveNote() (+ timestamp) + saveNoteImage()
    │
    ├── [Tap item] ───────────► NoteEditorScreen (mode: edit)
    │                                │
    │                                └── Edit & simpan ulang (timestamp ter-update)
    │
    ├── [Tap 📤] ─────────────► exportNote() → file + foto di /cache/
    │                                └── Share.shareXFiles() → dialog bagikan sistem
    │
    └── [Tap 🗑️] ─────────────► Konfirmasi → deleteNote()
```

---

## 🧪 Cara Demo Penyimpanan

### Demo `getApplicationDocumentsDirectory()` ✅
1. Buat catatan baru → simpan
2. Matikan emulator / tutup app
3. Jalankan ulang app
4. **Catatan tetap ada** — data tersimpan permanen, lengkap dengan timestamp

### Demo `getTemporaryDirectory()` ✅
1. Tekan tombol **📤 bagikan** pada catatan
2. Dialog share sistem akan terbuka, berisi file teks dan foto lampiran dari `/cache/`
3. Buka **Settings → Apps → modul4 → Clear Cache**
4. **File ekspor hilang** — tapi catatan asli tetap ada

### Demo Pencarian & Sorting ✅
1. Buat beberapa catatan dengan judul/isi berbeda
2. Tekan ikon 🔍 dan ketik kata kunci → daftar terfilter realtime
3. Tekan ikon ↕️ dan pilih salah satu opsi urutan → daftar berubah sesuai pilihan

---

## ▶️ Cara Menjalankan

```bash
# Clone repository
git clone https://github.com/Mutawali29/UTS----Multiplatform-Programming.git
cd UTS----Multiplatform-Programming

# Install dependencies
flutter pub get

# Jalankan di emulator/device
flutter run
```

> **Catatan:** Pastikan emulator sudah berjalan atau device terhubung via USB sebelum menjalankan `flutter run`.

---

## 👨‍💻 Informasi Pengembang

| | |
|---|---|
| **Nama** | Mutawali |
| **NIM** | 230605110049 |
| **Mata Kuliah** | Multiplatform Programming |
| **Semester** | 6 |
| **Framework** | Flutter (Dart) |
| **Platform Target** | Android |

---

<p align="center">
  <i>Dibuat sebagai bagian dari tugas praktikum Modul 4 — Penyimpanan Berkas Lokal</i>
</p>
