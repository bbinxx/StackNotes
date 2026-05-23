import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/group.dart';
import '../services/hive_service.dart';
import 'pdf_provider.dart';
import 'package:uuid/uuid.dart';

final groupProvider = StateNotifierProvider<GroupNotifier, List<Group>>((ref) {
  final hiveService = ref.watch(hiveServiceProvider);
  return GroupNotifier(hiveService, ref);
});

class GroupNotifier extends StateNotifier<List<Group>> {
  final HiveService _hiveService;
  final Ref _ref;
  final Uuid _uuid = const Uuid();

  GroupNotifier(this._hiveService, this._ref) : super([]) {
    _loadGroups();
  }

  void _loadGroups() {
    state = _hiveService.getGroups()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<Group> addGroup(String name, {String? parentId}) async {
    final newGroup = Group(
      id: _uuid.v4(),
      name: name,
      parentId: parentId,
      createdAt: DateTime.now(),
    );
    await _hiveService.saveGroup(newGroup);
    state = [...state, newGroup]..sort((a, b) => a.name.compareTo(b.name));
    return newGroup;
  }

  Future<void> renameGroup(String id, String newName) async {
    final group = state.firstWhere((g) => g.id == id);
    final updated = group.copyWith(name: newName);
    await _hiveService.saveGroup(updated);
    state = state.map((g) => g.id == id ? updated : g).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Cascade delete: removes group, all descendant groups, and moves their PDFs to inbox.
  Future<void> deleteGroupCascade(String id) async {
    await _hiveService.deleteGroupCascade(id);
    // Reload PDF provider state after cascade (PDFs moved to inbox)
    final pdfNotifier = _ref.read(pdfProvider.notifier);
    await pdfNotifier.reloadFromStorage();
    // Remove all descendants from state
    final toRemove = _collectDescendants(id, state);
    toRemove.add(id);
    state = state.where((g) => !toRemove.contains(g.id)).toList();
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

  /// Move a group to a new parent (or to root if newParentId is null).
  Future<void> moveGroup(String groupId, String? newParentId) async {
    // Guard: prevent moving a group into its own descendant
    if (newParentId != null) {
      final descendants = _collectDescendants(groupId, state);
      if (descendants.contains(newParentId) || newParentId == groupId) {
        return; // invalid move
      }
    }
    final group = state.firstWhere((g) => g.id == groupId);
    final updated = group.copyWith(parentId: newParentId);
    await _hiveService.saveGroup(updated);
    state = state.map((g) => g.id == groupId ? updated : g).toList();
  }

  List<Group> getSubgroups(String? parentId) {
    return state.where((g) => g.parentId == parentId).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  List<Group> getBreadcrumbs(String? groupId) {
    List<Group> breadcrumbs = [];
    String? currentId = groupId;

    while (currentId != null) {
      try {
        final group = state.firstWhere((g) => g.id == currentId);
        breadcrumbs.insert(0, group);
        currentId = group.parentId;
      } catch (e) {
        break;
      }
    }
    return breadcrumbs;
  }

  /// Returns all groups that can be valid parent targets for a given group.
  List<Group> getValidMoveTargets(String groupId) {
    final descendants = _collectDescendants(groupId, state);
    return state
        .where((g) => g.id != groupId && !descendants.contains(g.id))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }
}
