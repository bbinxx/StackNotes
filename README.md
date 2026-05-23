# StackNotes — Group Manager

StackNotes is a high-performance, beautiful, and feature-complete PDF management and revision tool designed for serious students and professionals. Built on a state-of-the-art **Model-View-Provider** (MVP) architecture powered by **Flutter**, **Riverpod**, and **Hive**, the app delivers exceptional visual excellence and responsiveness across Desktop (Linux/macOS/Windows) and Mobile (Android/iOS) platforms.

---

## 🌟 Key Features

### 📁 Advanced Nested Groups Tree System
- **Infinite Hierarchy**: Organize your study PDFs in highly structured nested folders (Groups & Subgroups).
- **Cascade Operations**: Deleting a group recursively cleans up descendant groups, safety-migrating all orphan PDFs directly to the **Inbox** to prevent data loss.
- **Breadcrumbs**: Intuitive, clickable visual breadcrumb trails (e.g., `Home > Medical Science > Anatomy > Brain`) for seamless folder navigation.

### 📚 Page-Level Meta Engine
- **Page Tagging**: Apply contextual tags (e.g., `Important`, `Difficult`, `Done`, `Revision`) to specific pages within a PDF.
- **Bookmarks Manager**: Highlight critical pages and view them in a consolidated scrollable side sheet.
- **Progress Session Restore**: Instantly remembers and restores your last-viewed page and horizontal/vertical scroll position when returning to a document.

### 🔄 Immersive Revision Mode
- **Filtered Reading**: Focus exclusively on your bookmarks or page-level tagged pages.
- **Revision Navigation Bar**: Navigate quickly between bookmarked sections using premium floating next/prev buttons and slide transitions.

### ⚡ Batch PDF Import Engine
- **Multi-File Selection**: Import dozens of study materials simultaneously.
- **Inline Editing Sheet**: Custom modal listing all selected items, displaying file sizes, editable title inputs, toggles, and individual file discard buttons.
- **Pre-Save Preview**: View the PDF cover or contents via the integrated viewer directly inside the import sheet.
- **Native Sharing Integration**: Receives and processes PDFs directly from system share sheets (via platform-guarded listeners on Android and iOS).
- **MD5 Duplicate Detection**: Computes cryptographic file hashes on the background thread before copying, preventing duplicate storage wastes.

### ⚙️ Customizable Storage & State Backup
- **Custom Library Folder**: Set a dedicated directory outside the app's standard path (e.g., on an external SD card or specific Desktop storage) to house your library files.
- **Automatic Migration**: Instantly migrates existing PDFs to the new library folder when directory paths are changed.
- **Full Database Export/Import**: Back up all your folders, page tags, history, and bookmarks directly into the library folder. Point a fresh install to that directory, run "Import", and fully recover your library state!

---

## 🛠️ Architecture & Technology Stack

```
   ┌────────────────────────────────────────────────────────┐
   │                       Flutter UI                       │
   │   (HomeScreen, GroupsScreen, Viewer, Settings, etc.)    │
   └───────────────────────────┬────────────────────────────┘
                               │ watches/reads
   ┌───────────────────────────▼────────────────────────────┐
   │                   Riverpod Providers                   │
   │   (pdfProvider, groupProvider, libraryDirProvider)    │
   └───────────────────────────┬────────────────────────────┘
                               │ CRUD / Disk Write
   ┌───────────────────────────▼────────────────────────────┐
   │                 Storage & Database Services            │
   │  (HiveService [Hive DB], StorageService [Background])  │
   └────────────────────────────────────────────────────────┘
```

- **Core Framework**: Flutter (configured for multi-platform desktop/mobile builds).
- **State Management**: **Riverpod** 2.x for clean reactive states, derived providers (Recent, Inbox, filter chips), and decoupling logic.
- **Database Engine**: **Hive** — NoSQL ultra-fast key-value database storing typed adapters (`GroupAdapter`, `PdfItemAdapter`) for instant local reads/writes.
- **Background Isolates**: Heavy IO operations (such as computing MD5 hashes and large file copy streams) are run inside secondary **Dart Isolates** (`Isolate.run`), keeping the UI thread running at a smooth, constant 60/120 FPS.
- **Typography & Style**: Custom Theme system utilizing **Inter** typeface (Regular, Medium, SemiBold, Bold weights) and sleek dark-mode glassmorphism.

---

## 🚀 Running the Project

Both Linux/Desktop and Android platforms are fully configured:

### Option A: Interactive Script Runner (Recommended)
We provide automated runner scripts. Launch the tool and choose your operation:
- **On Linux/macOS**:
  ```bash
  chmod +x run.sh
  ./run.sh
  ```
- **On Windows**:
  ```cmd
  run.bat
  ```

### Option B: Direct Commands
- Run Linux/Desktop:
  ```bash
  flutter run -d linux
  ```
- Run Android:
  ```bash
  flutter run -d <android-device-id>
  ```
- Generate Build Executables:
  ```bash
  flutter build linux --release
  flutter build apk --release
  ```

---

## 📁 Project Directory Structure
```
lib/
├── features/
│   ├── groups/       # Groups explorer screen & subfolder navigation
│   ├── home/         # Primary navigation shell (Bottom Navigation Bar)
│   ├── import/       # Single & batch PDF import sheets & stubs
│   ├── inbox/        # Unsorted PDF workspace
│   ├── pdf/          # SfPdfViewer layout, page tags, & Revision Mode
│   ├── recent/       # Historial "Continue Reading" landing page
│   ├── settings/     # Storage location manager & backup controls
│   └── tags/         # PDF global tag browsers & filter badges
├── models/
│   ├── group.dart    # Nested folder models
│   └── pdf_item.dart # PDF metadata, page-level tags, & bookmarks
├── providers/
│   ├── group_provider.dart  # Cascading directory states
│   └── pdf_provider.dart    # Live PDF indices, tags, & active queries
├── services/
│   ├── hive_service.dart     # NoSQL database adapters & cascade hooks
│   └── storage_service.dart  # Multi-threaded file hashing & copying
├── theme/
│   └── app_theme.dart        # Unified brand theme (Inter, Dark/Light tokens)
└── widgets/
    ├── breadcrumb_bar.dart  # Interactive path navigators
    ├── group_tile.dart      # Directory cards
    └── pdf_card.dart        # PDF item listing widgets
```

---

## 🛡️ License
Distributed under the MIT License. Developed for premium study workflows on mobile and desktop.
