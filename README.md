# 📝 Note-Taking App — Modul 4

> Aplikasi pencatatan berbasis Flutter dengan penyimpanan berkas lokal menggunakan `dart:io` dan `path_provider`.

---

## 🎯 Deskripsi Proyek

**Note-Taking App** adalah aplikasi mobile multiplatform yang dibangun menggunakan Flutter. Aplikasi ini memungkinkan pengguna untuk membuat, mengedit, menghapus, dan mengekspor catatan secara lokal di perangkat — tanpa memerlukan koneksi internet atau server eksternal.

Proyek ini merupakan implementasi praktis dari konsep **penyimpanan berkas lokal** pada Flutter, mencakup penggunaan `getApplicationDocumentsDirectory()` untuk data permanen dan `getTemporaryDirectory()` untuk data sementara.

---

## ✨ Fitur Utama

| Fitur | Deskripsi |
|---|---|
| 📋 **Buat Catatan** | Tambah catatan baru dengan judul dan isi |
| ✏️ **Edit Catatan** | Ubah judul, isi, maupun lampiran foto |
| 🗑️ **Hapus Catatan** | Hapus catatan beserta seluruh lampirannya |
| 🖼️ **Lampiran 3 Foto** | Lampirkan hingga 3 foto per catatan dalam tampilan horizontal |
| 📤 **Ekspor Catatan** | Ekspor isi catatan ke file `.txt` di direktori sementara |
| 💾 **Penyimpanan Permanen** | Data catatan tersimpan permanen meski app dimatikan |

---

## 🗂️ Struktur Direktori

```
modul4/
├── lib/
│   ├── helpers/
│   │   └── file_helper.dart        # Logika baca/tulis/hapus file
│   ├── models/
│   │   └── note.dart               # Model data catatan
│   ├── screens/
│   │   ├── note_list_screen.dart   # Halaman daftar catatan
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
│   │   ├── 📄 content.txt                   ← judul & isi catatan
│   │   ├── 🖼️ image_1.jpg                   ← foto lampiran 1
│   │   ├── 🖼️ image_2.jpg                   ← foto lampiran 2
│   │   └── 🖼️ image_3.jpg                   ← foto lampiran 3
│   └── 📁 note_1714000000999/
│       └── 📄 content.txt
│
└── 📁 cache/                                ← getTemporaryDirectory()
    └── 📄 export_note_1714000000000.txt     ← hasil ekspor (sementara)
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

Digunakan untuk menyimpan file ekspor yang hanya dibutuhkan sesaat. Sistem operasi **boleh menghapusnya kapan saja** saat storage menipis tanpa konfirmasi pengguna.

```dart
Future<String> exportNote(String noteId) async {
  final tempDir = await getTemporaryDirectory();
  final exportFile = File(join(tempDir.path, 'export_$noteId.txt'));
  await exportFile.writeAsString(await sourceFile.readAsString());
  return exportFile.path;
}
```

✅ **Digunakan untuk:** `exportNote()` — menghasilkan file `.txt` sementara untuk dibagikan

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
  final int imageCount; // jumlah foto yang terlampir (0–3)
}
```

---

## 🔄 Alur Kerja Aplikasi

```
App Launch
    │
    ▼
NoteListScreen
    │
    ├── [Tap +] ──────────────► NoteEditorScreen (mode: baru)
    │                                │
    │                                ├── Isi judul & konten
    │                                ├── Lampirkan foto (maks 3)
    │                                └── [Simpan] ──► saveNote() + saveNoteImage()
    │
    ├── [Tap item] ───────────► NoteEditorScreen (mode: edit)
    │                                │
    │                                └── Edit & simpan ulang
    │
    ├── [Tap 📤] ─────────────► exportNote() → file di /cache/
    │                                └── SnackBar tampilkan path
    │
    └── [Tap 🗑️] ─────────────► Konfirmasi → deleteNote()
```

---

## 🧪 Cara Demo Penyimpanan

### Demo `getApplicationDocumentsDirectory()` ✅
1. Buat catatan baru → simpan
2. Matikan emulator / tutup app
3. Jalankan ulang app
4. **Catatan tetap ada** — data tersimpan permanen

### Demo `getTemporaryDirectory()` ✅
1. Tekan tombol **📤 ekspor** pada catatan
2. Catat path `/cache/export_note_xxx.txt` di SnackBar
3. Buka **Settings → Apps → modul4 → Clear Cache**
4. **File ekspor hilang** — tapi catatan asli tetap ada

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
