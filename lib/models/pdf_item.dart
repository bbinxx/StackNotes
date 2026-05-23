import 'package:hive/hive.dart';

/// Page-level tag entry (page number + label string like "Important", "Last Day")
class PageTag {
  final int page;
  final String label;

  PageTag({required this.page, required this.label});
}

class PdfItem {
  final String id;
  final String title;
  final String localPath;
  final String? groupId; // null = Inbox
  final int lastPage;
  final double? lastScrollOffset;
  final List<String> tags; // PDF-level tags for filtering
  final List<int> bookmarks; // Bookmarked page numbers
  final Map<int, String> pageTags; // page -> label e.g. {5: "Important", 12: "Last Day"}
  final DateTime importedAt;
  final DateTime? lastOpenedAt;
  final String fileHash;

  PdfItem({
    required this.id,
    required this.title,
    required this.localPath,
    this.groupId,
    this.lastPage = 0,
    this.lastScrollOffset,
    this.tags = const [],
    this.bookmarks = const [],
    this.pageTags = const {},
    required this.importedAt,
    this.lastOpenedAt,
    required this.fileHash,
  });

  PdfItem copyWith({
    String? id,
    String? title,
    String? localPath,
    String? groupId,
    bool clearGroupId = false,
    int? lastPage,
    double? lastScrollOffset,
    List<String>? tags,
    List<int>? bookmarks,
    Map<int, String>? pageTags,
    DateTime? importedAt,
    DateTime? lastOpenedAt,
    String? fileHash,
  }) {
    return PdfItem(
      id: id ?? this.id,
      title: title ?? this.title,
      localPath: localPath ?? this.localPath,
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
      lastPage: lastPage ?? this.lastPage,
      lastScrollOffset: lastScrollOffset ?? this.lastScrollOffset,
      tags: tags ?? this.tags,
      bookmarks: bookmarks ?? this.bookmarks,
      pageTags: pageTags ?? this.pageTags,
      importedAt: importedAt ?? this.importedAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      fileHash: fileHash ?? this.fileHash,
    );
  }
}

class PdfItemAdapter extends TypeAdapter<PdfItem> {
  @override
  final int typeId = 1;

  @override
  PdfItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PdfItem(
      id: fields[0] as String,
      title: fields[1] as String,
      localPath: fields[2] as String,
      groupId: fields[3] as String?,
      lastPage: fields[4] as int? ?? 0,
      lastScrollOffset: fields[5] as double?,
      tags: (fields[6] as List?)?.cast<String>() ?? [],
      bookmarks: (fields[7] as List?)?.cast<int>() ?? [],
      importedAt: fields[8] as DateTime,
      lastOpenedAt: fields[9] as DateTime?,
      fileHash: fields[10] as String,
      pageTags: (fields[11] as Map?)?.cast<int, String>() ?? {},
    );
  }

  @override
  void write(BinaryWriter writer, PdfItem obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.localPath)
      ..writeByte(3)
      ..write(obj.groupId)
      ..writeByte(4)
      ..write(obj.lastPage)
      ..writeByte(5)
      ..write(obj.lastScrollOffset)
      ..writeByte(6)
      ..write(obj.tags)
      ..writeByte(7)
      ..write(obj.bookmarks)
      ..writeByte(8)
      ..write(obj.importedAt)
      ..writeByte(9)
      ..write(obj.lastOpenedAt)
      ..writeByte(10)
      ..write(obj.fileHash)
      ..writeByte(11)
      ..write(obj.pageTags);
  }
}
