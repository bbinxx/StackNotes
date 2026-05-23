import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/group.dart';
import '../models/pdf_item.dart';

final hiveServiceProvider = Provider<HiveService>((ref) {
  return HiveService();
});

class HiveService {
  static const String groupsBoxName = 'groups';
  static const String pdfsBoxName = 'pdfs';

  late Box<Group> _groupsBox;
  late Box<PdfItem> _pdfsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(GroupAdapter());
    Hive.registerAdapter(PdfItemAdapter());

    _groupsBox = await Hive.openBox<Group>(groupsBoxName);
    _pdfsBox = await Hive.openBox<PdfItem>(pdfsBoxName);
  }

  // --- Groups ---

  List<Group> getGroups() {
    return _groupsBox.values.toList();
  }

  Future<void> saveGroup(Group group) async {
    await _groupsBox.put(group.id, group);
  }

  Future<void> deleteGroup(String id) async {
    await _groupsBox.delete(id);
    // Optional: cascade delete or move pdfs to inbox
  }

  // --- PDFs ---

  List<PdfItem> getPdfs() {
    return _pdfsBox.values.toList();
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
}
