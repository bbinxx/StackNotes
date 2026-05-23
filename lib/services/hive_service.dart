import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/group.dart';
import '../models/pdf_item.dart';

final hiveServiceProvider = Provider<HiveService>((ref) {
  return HiveService();
});

class HiveService {
  static const String groupsBoxName = 'groups_v2';
  static const String pdfsBoxName = 'pdfs_v2';
  static const String settingsBoxName = 'settings_v1';

  late Box<Group> _groupsBox;
  late Box<PdfItem> _pdfsBox;
  late Box<dynamic> _settingsBox;

  Future<void> init() async {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(GroupAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(PdfItemAdapter());

    _groupsBox = await Hive.openBox<Group>(groupsBoxName);
    _pdfsBox = await Hive.openBox<PdfItem>(pdfsBoxName);
    _settingsBox = await Hive.openBox<dynamic>(settingsBoxName);
  }

  // --- Settings ---

  dynamic getSetting(String key, {dynamic defaultValue}) {
    return _settingsBox.get(key, defaultValue: defaultValue);
  }

  Future<void> setSetting(String key, dynamic value) async {
    await _settingsBox.put(key, value);
  }

  Box<dynamic> get settingsBox => _settingsBox;

  // --- Groups ---

  List<Group> getGroups() {
    return _groupsBox.values.toList();
  }

  Future<void> saveGroup(Group group) async {
    await _groupsBox.put(group.id, group);
  }

  /// Cascade delete: removes all child groups recursively and moves their PDFs to inbox.
  Future<void> deleteGroupCascade(String id) async {
    // Find all descendant group IDs
    final allGroups = _groupsBox.values.toList();
    final toDelete = _collectDescendants(id, allGroups);
    toDelete.add(id);

    // Move any PDFs in those groups to inbox (null groupId)
    final affectedPdfs = _pdfsBox.values
        .where((p) => p.groupId != null && toDelete.contains(p.groupId))
        .toList();
    for (final pdf in affectedPdfs) {
      await _pdfsBox.put(pdf.id, pdf.copyWith(clearGroupId: true));
    }

    // Delete all descendant groups
    for (final gid in toDelete) {
      await _groupsBox.delete(gid);
    }
  }

  List<String> _collectDescendants(String parentId, List<Group> allGroups) {
    final children = allGroups.where((g) => g.parentId == parentId).toList();
    final result = <String>[];
    for (final child in children) {
      result.add(child.id);
      result.addAll(_collectDescendants(child.id, allGroups));
    }
    return result;
  }

  // --- PDFs ---

  List<PdfItem> getPdfs() {
    return _pdfsBox.values.toList();
  }

  List<PdfItem> getInboxPdfs() {
    return _pdfsBox.values.where((p) => p.groupId == null).toList();
  }

  Future<void> savePdf(PdfItem pdf) async {
    await _pdfsBox.put(pdf.id, pdf);
  }

  Future<void> deletePdf(String id) async {
    await _pdfsBox.delete(id);
  }

  PdfItem? getPdfByHash(String hash) {
    try {
      return _pdfsBox.values.firstWhere((pdf) => pdf.fileHash == hash);
    } catch (e) {
      return null;
    }
  }

  /// Returns PDFs sorted by lastOpenedAt desc (for Recent screen)
  List<PdfItem> getRecentPdfs({int limit = 20}) {
    final opened = _pdfsBox.values
        .where((p) => p.lastOpenedAt != null)
        .toList()
      ..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));
    return opened.take(limit).toList();
  }

  /// Returns all unique tags across all PDFs
  Set<String> getAllTags() {
    final tags = <String>{};
    for (final pdf in _pdfsBox.values) {
      tags.addAll(pdf.tags);
    }
    return tags;
  }

  /// Filter PDFs by a tag
  List<PdfItem> getPdfsByTag(String tag) {
    return _pdfsBox.values.where((p) => p.tags.contains(tag)).toList();
  }
}
