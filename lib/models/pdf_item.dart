import 'package:hive/hive.dart';

class PdfItem {
  final String id;
  final String title;
  final String localPath;
  final String? groupId;
  final int lastPage;
  final List<String> tags;
  final List<int> bookmarks;
  final DateTime importedAt;
  final String fileHash;

  PdfItem({
    required this.id,
    required this.title,
    required this.localPath,
    this.groupId,
    this.lastPage = 0,
    this.tags = const [],
    this.bookmarks = const [],
    required this.importedAt,
    required this.fileHash,
  });

  PdfItem copyWith({
    String? id,
    String? title,
    String? localPath,
    String? groupId,
    int? lastPage,
    List<String>? tags,
    List<int>? bookmarks,
    DateTime? importedAt,
    String? fileHash,
  }) {
    return PdfItem(
      id: id ?? this.id,
      title: title ?? this.title,
      localPath: localPath ?? this.localPath,
      groupId: groupId ?? this.groupId,
      lastPage: lastPage ?? this.lastPage,
      tags: tags ?? this.tags,
      bookmarks: bookmarks ?? this.bookmarks,
      importedAt: importedAt ?? this.importedAt,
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
      tags: (fields[5] as List?)?.cast<String>() ?? [],
      bookmarks: (fields[6] as List?)?.cast<int>() ?? [],
      importedAt: fields[7] as DateTime,
      fileHash: fields[8] as String,
    );
  }

  @override
  void write(BinaryWriter writer, PdfItem obj) {
    writer
      ..writeByte(9)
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
      ..write(obj.tags)
      ..writeByte(6)
      ..write(obj.bookmarks)
      ..writeByte(7)
      ..write(obj.importedAt)
      ..writeByte(8)
      ..write(obj.fileHash);
  }
}
