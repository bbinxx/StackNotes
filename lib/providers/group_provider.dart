import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/group.dart';
import '../services/hive_service.dart';
import 'package:uuid/uuid.dart';

final groupProvider = StateNotifierProvider<GroupNotifier, List<Group>>((ref) {
  final hiveService = ref.watch(hiveServiceProvider);
  return GroupNotifier(hiveService);
});

class GroupNotifier extends StateNotifier<List<Group>> {
  final HiveService _hiveService;
  final Uuid _uuid = const Uuid();

  GroupNotifier(this._hiveService) : super([]) {
    _loadGroups();
  }

  void _loadGroups() {
    state = _hiveService.getGroups();
  }

  Future<Group> addGroup(String name, {String? parentId}) async {
    final newGroup = Group(
      id: _uuid.v4(),
      name: name,
      parentId: parentId,
      createdAt: DateTime.now(),
    );
    await _hiveService.saveGroup(newGroup);
    state = [...state, newGroup];
    return newGroup;
  }

  Future<void> updateGroup(Group group) async {
    await _hiveService.saveGroup(group);
    state = state.map((g) => g.id == group.id ? group : g).toList();
  }

  Future<void> deleteGroup(String id) async {
    await _hiveService.deleteGroup(id);
    state = state.where((g) => g.id != id).toList();
  }

  List<Group> getSubgroups(String? parentId) {
    return state.where((g) => g.parentId == parentId).toList();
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
}
