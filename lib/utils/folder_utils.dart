import '../models/folder_model.dart';
import '../models/sort_option.dart';

class FolderUtils {
  /// Set of folder IDs that have been unlocked in the current session
  static final Set<String> _unlockedFolderIds = <String>{};

  /// Mark a folder as unlocked for the current app session
  static void unlockFolder(String folderId) {
    _unlockedFolderIds.add(folderId);
  }

  /// Mark a folder as locked / remove from session unlocked set
  static void lockFolder(String folderId) {
    _unlockedFolderIds.remove(folderId);
  }

  /// Clear all unlocked folder session states
  static void clearUnlockedFolders() {
    _unlockedFolderIds.clear();
  }

  /// Check if a specific folder is considered unlocked in current session
  static bool isFolderUnlocked(String? folderId) {
    if (folderId == null) return true;
    return _unlockedFolderIds.contains(folderId);
  }

  /// Returns the breadcrumb list of folders from Root to the target folder
  static List<FolderModel> getFolderPath(
    String? folderId,
    List<FolderModel> allFolders, {
    Map<String, FolderModel>? folderMap,
  }) {
    if (folderId == null) return [];

    final Map<String, FolderModel> lookup =
        folderMap ?? {for (var f in allFolders) f.id: f};

    final List<FolderModel> path = [];
    String? currentId = folderId;
    final Set<String> visited = {}; // Prevent cyclic loops

    while (currentId != null && !visited.contains(currentId)) {
      visited.add(currentId);
      final folder = lookup[currentId];
      if (folder != null) {
        path.insert(0, folder);
        currentId = folder.parentId;
      } else {
        break;
      }
    }

    return path;
  }

  /// Checks if the given folder or any of its parent ancestors is locked with a valid password.
  /// Returns the locked folder instance if found, or null if none is locked.
  /// If [currentFolderId] is provided, any ancestors at or above currentFolderId in the hierarchy
  /// are considered already unlocked.
  static FolderModel? getLockedAncestorFolder(
    String? folderId,
    List<FolderModel> allFolders, {
    String? currentFolderId,
    Map<String, FolderModel>? folderMap,
  }) {
    if (folderId == null) return null;
    final lookup = folderMap ?? {for (var f in allFolders) f.id: f};
    final path = getFolderPath(folderId, allFolders, folderMap: lookup);

    // If currentFolderId is provided, any ancestor traversed to reach currentFolderId is already unlocked
    Set<String>? alreadyNavigatedIds;
    if (currentFolderId != null) {
      final currentPath =
          getFolderPath(currentFolderId, allFolders, folderMap: lookup);
      alreadyNavigatedIds = {for (final f in currentPath) f.id};
    }

    for (final folder in path) {
      // If folder was already navigated into or unlocked in session, skip it
      if ((alreadyNavigatedIds != null &&
              alreadyNavigatedIds.contains(folder.id)) ||
          _unlockedFolderIds.contains(folder.id)) {
        continue;
      }
      if (folder.isLocked &&
          folder.password != null &&
          folder.password!.isNotEmpty) {
        return folder;
      }
    }
    return null;
  }

  /// Helper to check if a folder (or any of its parent ancestors) is locked
  static bool isFolderOrAncestorLocked(
    String? folderId,
    List<FolderModel> allFolders, {
    String? currentFolderId,
    Map<String, FolderModel>? folderMap,
  }) {
    return getLockedAncestorFolder(
          folderId,
          allFolders,
          currentFolderId: currentFolderId,
          folderMap: folderMap,
        ) !=
        null;
  }

  /// Returns path as string, e.g. "Pekerjaan > Shift Pagi > Laporan Penjualan"
  static String getFolderPathString(
    String? folderId,
    List<FolderModel> allFolders, {
    String separator = ' > ',
    String rootLabel = 'Utama',
    Map<String, FolderModel>? folderMap,
  }) {
    if (folderId == null) return rootLabel;
    final path = getFolderPath(folderId, allFolders, folderMap: folderMap);
    if (path.isEmpty) return rootLabel;
    return path.map((f) => f.name).join(separator);
  }

  /// Sort folders: Pinned always first, then sorted according to selected [SortOption]
  static List<FolderModel> sortFolders(
    List<FolderModel> folders, {
    SortOption sortOption = SortOption.lastAccessed,
  }) {
    final list = List<FolderModel>.from(folders);
    list.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;

      switch (sortOption) {
        case SortOption.manual:
          return 0; // Preserve natural/manual list order (pinned still top)

        case SortOption.title:
          final cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          if (cmp != 0) return cmp;
          return (b.lastAccessedAt ?? b.createdAt).compareTo(a.lastAccessedAt ?? a.createdAt);

        case SortOption.mostAccessed:
          if (b.accessCount != a.accessCount) {
            return b.accessCount.compareTo(a.accessCount);
          }
          final timeA = a.lastAccessedAt ?? a.createdAt;
          final timeB = b.lastAccessedAt ?? b.createdAt;
          return timeB.compareTo(timeA);

        case SortOption.lastAccessed:
          final timeA = a.lastAccessedAt ?? a.createdAt;
          final timeB = b.lastAccessedAt ?? b.createdAt;
          final cmp = timeB.compareTo(timeA);
          if (cmp != 0) return cmp;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
    });
    return list;
  }

  /// Returns direct subfolders of the given parent (null for root)
  static List<FolderModel> getSubfolders(
    String? parentId,
    List<FolderModel> allFolders, {
    bool sorted = true,
    SortOption sortOption = SortOption.lastAccessed,
  }) {
    final direct = allFolders.where((f) => f.parentId == parentId).toList();
    if (sorted) {
      return sortFolders(direct, sortOption: sortOption);
    }
    return direct;
  }

  /// Returns all descendant folder IDs (children, grandchildren, etc.)
  static Set<String> getDescendantFolderIds(
    String folderId,
    List<FolderModel> allFolders,
  ) {
    final Map<String?, List<String>> childrenByParent = {};
    for (final f in allFolders) {
      (childrenByParent[f.parentId] ??= []).add(f.id);
    }

    final Set<String> result = {};
    void collect(String pid) {
      final children = childrenByParent[pid];
      if (children == null) return;
      for (final childId in children) {
        if (result.add(childId)) {
          collect(childId);
        }
      }
    }

    collect(folderId);
    return result;
  }

  static Map<String?, List<FolderModel>> _groupSortedByParent(
    List<FolderModel> allFolders,
    Set<String> excludedIds,
  ) {
    final Map<String?, List<FolderModel>> grouped = {};
    for (final f in allFolders) {
      if (excludedIds.contains(f.id)) continue;
      (grouped[f.parentId] ??= []).add(f);
    }
    for (final entry in grouped.entries) {
      if (entry.value.length > 1) {
        grouped[entry.key] = sortFolders(entry.value);
      }
    }
    return grouped;
  }

  /// Build a flat list of folders with indentation levels for dropdowns / pickers
  static List<FolderTreeItem> getFolderTreeItems(
    List<FolderModel> allFolders, {
    String? excludeFolderId, // E.g. when picking parent for an existing folder
  }) {
    final Set<String> excludedIds = excludeFolderId != null
        ? {excludeFolderId, ...getDescendantFolderIds(excludeFolderId, allFolders)}
        : const {};

    final grouped = _groupSortedByParent(allFolders, excludedIds);
    final List<FolderTreeItem> items = [];

    void traverse(String? parentId, int depth) {
      final children = grouped[parentId];
      if (children == null) return;
      for (final child in children) {
        items.add(FolderTreeItem(folder: child, depth: depth));
        traverse(child.id, depth + 1);
      }
    }

    traverse(null, 0);
    return items;
  }

  /// Build hierarchical tree nodes
  static List<FolderTreeNode> buildFolderTree(
    List<FolderModel> allFolders, {
    String? excludeFolderId,
  }) {
    final Set<String> excludedIds = excludeFolderId != null
        ? {excludeFolderId, ...getDescendantFolderIds(excludeFolderId, allFolders)}
        : const {};

    final grouped = _groupSortedByParent(allFolders, excludedIds);

    List<FolderTreeNode> getChildren(String? parentId, int depth) {
      final subfolders = grouped[parentId];
      if (subfolders == null) return const [];
      return subfolders.map((folder) {
        return FolderTreeNode(
          folder: folder,
          depth: depth,
          children: getChildren(folder.id, depth + 1),
        );
      }).toList();
    }

    return getChildren(null, 0);
  }

  /// Flattens tree nodes into a visible list based on expanded folder IDs
  static List<FolderTreeNode> getVisibleTreeNodes(
    List<FolderTreeNode> rootNodes,
    Set<String> expandedFolderIds,
  ) {
    final List<FolderTreeNode> visible = [];

    void traverse(FolderTreeNode node) {
      visible.add(node);
      if (expandedFolderIds.contains(node.folder.id)) {
        for (final child in node.children) {
          traverse(child);
        }
      }
    }

    for (final rootNode in rootNodes) {
      traverse(rootNode);
    }

    return visible;
  }

  /// Returns all folder IDs that have child subfolders
  static Set<String> getParentFolderIds(List<FolderTreeNode> nodes) {
    final Set<String> result = {};
    void check(FolderTreeNode node) {
      if (node.hasChildren) {
        result.add(node.folder.id);
        for (final child in node.children) {
          check(child);
        }
      }
    }

    for (final node in nodes) {
      check(node);
    }
    return result;
  }

  /// Returns all folder IDs in the tree
  static Set<String> getAllFolderIds(List<FolderTreeNode> nodes) {
    final Set<String> result = {};
    void collect(FolderTreeNode node) {
      result.add(node.folder.id);
      for (final child in node.children) {
        collect(child);
      }
    }

    for (final node in nodes) {
      collect(node);
    }
    return result;
  }
}

class FolderTreeItem {
  final FolderModel folder;
  final int depth;

  FolderTreeItem({required this.folder, required this.depth});
}

class FolderTreeNode {
  final FolderModel folder;
  final int depth;
  final List<FolderTreeNode> children;

  FolderTreeNode({
    required this.folder,
    required this.depth,
    this.children = const [],
  });

  bool get hasChildren => children.isNotEmpty;
}
