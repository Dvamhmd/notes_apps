import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/folder_model.dart';
import '../models/note_model.dart';
import '../models/search_filter_model.dart';
import '../models/sort_option.dart';
import '../services/storage_service.dart';
import '../utils/folder_utils.dart';
import '../utils/note_utils.dart';
import '../widgets/custom_selection_controls.dart';
import '../widgets/create_folder_dialog.dart';
import '../widgets/move_note_dialog.dart';
import '../widgets/note_card.dart';
import '../widgets/password_dialog.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/sort_bottom_sheet.dart';
import 'folder_manage_screen.dart';
import 'note_manage_screen.dart';
import 'note_editor_screen.dart';
import 'iq_intro_screen.dart';

class HomeScreen extends StatefulWidget {
  final String? initialFolderId;
  final bool isOpenedFromManage;

  const HomeScreen({
    super.key,
    this.initialFolderId,
    this.isOpenedFromManage = false,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storageService = StorageService();

  List<NoteModel> _allNotes = [];
  List<FolderModel> _folders = [];
  bool _isLoading = true;
  bool _isCreatingNote = false;

  String _searchQuery = '';
  late String? _currentFolderId; // null = Root / Beranda
  SearchFilterConfig _searchFilterConfig = const SearchFilterConfig();
  SortOption _sortOption = SortOption.lastAccessed;

  bool _isSelectionMode = false;
  final Set<String> _selectedNoteIds = {};
  final Set<String> _selectedFolderIds = {};

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _breadcrumbScrollController = ScrollController();

  Object? _draggedItem;
  final ValueNotifier<String?> _activeHoveredFolderId = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _draggingNoteId = ValueNotifier<String?>(null);
  final Map<String, GlobalKey> _targetKeys = {};

  int get _totalSelectedCount => _selectedNoteIds.length + _selectedFolderIds.length;

  bool get _isAllSelected {
    if (_searchQuery.isNotEmpty) {
      final folders = _cachedSearchFolders;
      final notes = _cachedCurrentNotes;
      if (folders.isEmpty && notes.isEmpty) return false;
      final allFoldersSelected =
          folders.isEmpty || folders.every((f) => _selectedFolderIds.contains(f.id));
      final allNotesSelected =
          notes.isEmpty || notes.every((n) => _selectedNoteIds.contains(n.id));
      return allFoldersSelected && allNotesSelected;
    }
    final subfolders = _currentSubfolders;
    final notes = _currentNotes;
    if (subfolders.isEmpty && notes.isEmpty) return false;
    final allFoldersSelected = subfolders.isEmpty || subfolders.every((f) => _selectedFolderIds.contains(f.id));
    final allNotesSelected = notes.isEmpty || notes.every((n) => _selectedNoteIds.contains(n.id));
    return allFoldersSelected && allNotesSelected;
  }

  void _enterSelectionModeWithNote(String noteId) {
    HapticFeedback.mediumImpact();
    setState(() {
      _isSelectionMode = true;
      _selectedNoteIds.add(noteId);
    });
  }

  void _enterSelectionModeWithFolder(String folderId) {
    HapticFeedback.mediumImpact();
    setState(() {
      _isSelectionMode = true;
      _selectedFolderIds.add(folderId);
    });
  }

  void _toggleNoteSelection(String noteId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedNoteIds.contains(noteId)) {
        _selectedNoteIds.remove(noteId);
      } else {
        _selectedNoteIds.add(noteId);
      }
    });
  }

  void _toggleFolderSelection(String folderId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedFolderIds.contains(folderId)) {
        _selectedFolderIds.remove(folderId);
      } else {
        _selectedFolderIds.add(folderId);
      }
    });
  }

  void _toggleSelectAll() {
    HapticFeedback.selectionClick();
    final subfolders = _searchQuery.isNotEmpty ? _cachedSearchFolders : _currentSubfolders;
    final notes = _searchQuery.isNotEmpty ? _cachedCurrentNotes : _currentNotes;
    setState(() {
      if (_isAllSelected) {
        _selectedNoteIds.clear();
        _selectedFolderIds.clear();
      } else {
        _selectedNoteIds.addAll(notes.map((n) => n.id));
        _selectedFolderIds.addAll(subfolders.map((f) => f.id));
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedNoteIds.clear();
      _selectedFolderIds.clear();
    });
  }

  GlobalKey _getKeyForTarget(String targetId) {
    return _targetKeys.putIfAbsent(targetId, () => GlobalKey());
  }

  @override
  void initState() {
    super.initState();
    _currentFolderId = widget.initialFolderId;
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _breadcrumbScrollController.dispose();
    _activeHoveredFolderId.dispose();
    _draggingNoteId.dispose();
    super.dispose();
  }

  Map<String, FolderModel> _folderMap = {};
  Map<String, NoteModel> _noteMap = {};
  Map<String, int> _folderNoteCountMap = {};
  Map<String, int> _subfolderCountMap = {};
  List<FolderModel> _cachedBreadcrumbPath = [];
  List<NoteModel> _cachedCurrentNotes = [];
  List<FolderModel> _cachedCurrentSubfolders = [];
  List<FolderModel> _cachedSearchFolders = [];

  void _recalculateDerivedData() {
    _folderMap = {for (final f in _folders) f.id: f};
    _noteMap = {for (final n in _allNotes) n.id: n};
    _cachedBreadcrumbPath = FolderUtils.getFolderPath(
      _currentFolderId,
      _folders,
      folderMap: _folderMap,
    );

    final noteCounts = <String, int>{};
    for (final n in _allNotes) {
      if (n.folderId != null) {
        noteCounts[n.folderId!] = (noteCounts[n.folderId!] ?? 0) + 1;
      }
    }
    _folderNoteCountMap = noteCounts;

    final subCounts = <String, int>{};
    for (final f in _folders) {
      if (f.parentId != null) {
        subCounts[f.parentId!] = (subCounts[f.parentId!] ?? 0) + 1;
      }
    }
    _subfolderCountMap = subCounts;

    _cachedCurrentSubfolders = FolderUtils.getSubfolders(
      _currentFolderId,
      _folders,
      sorted: true,
      sortOption: _sortOption,
    );
    _recalculateFilteredItems();
  }

  void _sortNotesList(List<NoteModel> notes) {
    notes.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;

      switch (_sortOption) {
        case SortOption.manual:
          return 0; // Preserve natural/manual list order (pinned still top)

        case SortOption.title:
          final titleA = (a.title.isEmpty ? a.plainText : a.title).toLowerCase();
          final titleB = (b.title.isEmpty ? b.plainText : b.title).toLowerCase();
          final cmp = titleA.compareTo(titleB);
          if (cmp != 0) return cmp;
          final timeA = a.lastAccessedAt ?? a.updatedAt;
          final timeB = b.lastAccessedAt ?? b.updatedAt;
          return timeB.compareTo(timeA);

        case SortOption.mostAccessed:
          if (b.accessCount != a.accessCount) {
            return b.accessCount.compareTo(a.accessCount);
          }
          final timeA = a.lastAccessedAt ?? a.updatedAt;
          final timeB = b.lastAccessedAt ?? b.updatedAt;
          return timeB.compareTo(timeA);

        case SortOption.lastAccessed:
          final timeA = a.lastAccessedAt ?? a.updatedAt;
          final timeB = b.lastAccessedAt ?? b.updatedAt;
          final cmp = timeB.compareTo(timeA);
          if (cmp != 0) return cmp;
          final titleA = (a.title.isEmpty ? a.plainText : a.title).toLowerCase();
          final titleB = (b.title.isEmpty ? b.plainText : b.title).toLowerCase();
          return titleA.compareTo(titleB);
      }
    });
  }

  void _recalculateFilteredItems() {
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();

      // 1. Filter Notes
      if (_searchFilterConfig.itemType == SearchItemType.folders) {
        _cachedCurrentNotes = [];
      } else {
        Iterable<NoteModel> notePool;
        if (_searchFilterConfig.scope == SearchScope.currentFolder) {
          notePool = _allNotes.where((n) => n.folderId == _currentFolderId);
        } else {
          notePool = _allNotes;
        }

        final matchedNotes = notePool.where((n) {
          final titleLower = n.title.toLowerCase();
          final contentLower = n.plainText.toLowerCase();

          switch (_searchFilterConfig.target) {
            case SearchTarget.all:
              return titleLower.contains(q) || contentLower.contains(q);
            case SearchTarget.titleOnly:
              return titleLower.contains(q);
            case SearchTarget.contentOnly:
              return contentLower.contains(q);
          }
        }).toList();

        _sortNotesList(matchedNotes);
        _cachedCurrentNotes = matchedNotes;
      }

      // 2. Filter Folders
      if (_searchFilterConfig.itemType == SearchItemType.notes ||
          _searchFilterConfig.target == SearchTarget.contentOnly) {
        _cachedSearchFolders = [];
      } else {
        Iterable<FolderModel> folderPool;
        if (_searchFilterConfig.scope == SearchScope.currentFolder) {
          folderPool = _folders.where((f) => f.parentId == _currentFolderId);
        } else {
          folderPool = _folders;
        }

        final matchedFolders = folderPool.where((f) {
          return f.name.toLowerCase().contains(q);
        }).toList();

        _cachedSearchFolders = FolderUtils.sortFolders(matchedFolders, sortOption: _sortOption);
      }
    } else {
      _cachedSearchFolders = [];
      final list = _allNotes
          .where((n) => n.folderId == _currentFolderId)
          .toList();

      _sortNotesList(list);
      _cachedCurrentNotes = list;
    }
  }

  Future<void> _loadData() async {
    await _storageService.initializeDefaultsIfNeeded();
    final notes = await _storageService.getNotes();
    final folders = await _storageService.getFolders();
    final savedSort = await _storageService.getSortOption(folderId: _currentFolderId);
    if (mounted) {
      setState(() {
        _allNotes = notes;
        _folders = folders;
        _sortOption = savedSort;
        _isLoading = false;

        // Verify if current folder still exists
        if (_currentFolderId != null &&
            !_folders.any((f) => f.id == _currentFolderId)) {
          _currentFolderId = null;
        }
        _recalculateDerivedData();
      });
      _autoScrollBreadcrumbToEnd();
    }
  }

  void _autoScrollBreadcrumbToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_breadcrumbScrollController.hasClients) {
        _breadcrumbScrollController.animateTo(
          _breadcrumbScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  FolderModel? _getFolderById(String? id) {
    if (id == null) return null;
    return _folderMap[id];
  }

  NoteModel? _getNoteById(String? id) {
    if (id == null) return null;
    return _noteMap[id];
  }

  List<FolderModel> get _currentSubfolders => _cachedCurrentSubfolders;

  List<NoteModel> get _currentNotes => _cachedCurrentNotes;

  bool _isNavigatingForward = true;

  void _navigateToFolder(String? folderId) async {
    if (folderId != null) {
      final target = _getFolderById(folderId);
      if (target != null) {
        // If target folder is locked and we're entering it, verify password
        if (target.id != _currentFolderId && target.isLocked && target.password != null && target.password!.isNotEmpty) {
          if (!FolderUtils.isFolderUnlocked(target.id)) {
            final unlocked = await PasswordDialog.showUnlock(
              context,
              title: target.name,
              itemType: 'Folder',
              correctPassword: target.password!,
              onPasswordChanged: (newPass) async {
                final updated = target.copyWith(isLocked: true, password: newPass);
                await _storageService.updateFolder(updated);
                _loadData();
              },
              onPasswordRemoved: () async {
                final updated = target.copyWith(isLocked: false, clearPassword: true);
                await _storageService.updateFolder(updated);
                FolderUtils.lockFolder(target.id);
                _loadData();
              },
            );
            if (!unlocked || !mounted) return;
            FolderUtils.unlockFolder(target.id);
          }
        }

        final updated = target.copyWith(
          accessCount: target.accessCount + 1,
          lastAccessedAt: DateTime.now(),
        );
        _storageService.updateFolder(updated);
        final idx = _folders.indexWhere((f) => f.id == folderId);
        if (idx >= 0) {
          _folders[idx] = updated;
        }
      }
    }

    final oldDepth = _currentFolderId == null
        ? 0
        : FolderUtils.getFolderPath(_currentFolderId, _folders).length;
    final newDepth = folderId == null
        ? 0
        : FolderUtils.getFolderPath(folderId, _folders).length;

    final folderSort = await _storageService.getSortOption(folderId: folderId);
    if (!mounted) return;

    setState(() {
      _isNavigatingForward = newDepth >= oldDepth;
      _currentFolderId = folderId;
      _sortOption = folderSort;
      _searchQuery = '';
      _searchController.clear();
      _recalculateDerivedData();
    });
    _autoScrollBreadcrumbToEnd();
  }

  void _navigateUp() {
    if (_isSelectionMode) {
      _exitSelectionMode();
      return;
    }
    if (_searchQuery.isNotEmpty) {
      _searchController.clear();
      setState(() {
        _searchQuery = '';
      });
      return;
    }
    if (widget.isOpenedFromManage) {
      if (_currentFolderId == widget.initialFolderId || _currentFolderId == null) {
        Navigator.pop(context);
        return;
      }
      final currentFolder = _getFolderById(_currentFolderId);
      _navigateToFolder(currentFolder?.parentId);
      return;
    }

    if (_currentFolderId == null) return;
    final currentFolder = _getFolderById(_currentFolderId);
    _navigateToFolder(currentFolder?.parentId);
  }

  Future<void> _onAddNotePressed() async {
    if (_isCreatingNote) return;
    _isCreatingNote = true;
    try {
      final newNote = NoteUtils.createNewNote(folderId: _currentFolderId);
      await _storageService.saveOrUpdateNote(newNote);
      if (!mounted) return;
      _openNoteEditorDirect(newNote, isNewNote: true);
    } finally {
      _isCreatingNote = false;
    }
  }

  void _showSortBottomSheet() {
    SortBottomSheet.show(
      context,
      currentSortOption: _sortOption,
      onSelect: (newOption) async {
        setState(() {
          _sortOption = newOption;
          _recalculateDerivedData();
        });
        await _storageService.saveSortOption(newOption, folderId: _currentFolderId);
      },
    );
  }

  void _openNoteEditor(NoteModel note) async {
    // 1. Check if folder or any ancestor folder is locked
    final lockedFolder = FolderUtils.getLockedAncestorFolder(note.folderId, _folders, currentFolderId: _currentFolderId);
    if (lockedFolder != null && lockedFolder.password != null && lockedFolder.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedFolder.name,
        itemType: 'Folder',
        correctPassword: lockedFolder.password!,
        onPasswordChanged: (newPass) async {
          final updated = lockedFolder.copyWith(isLocked: true, password: newPass);
          await _storageService.updateFolder(updated);
          await _loadData();
        },
        onPasswordRemoved: () async {
          final updated = lockedFolder.copyWith(isLocked: false, clearPassword: true);
          await _storageService.updateFolder(updated);
          FolderUtils.lockFolder(lockedFolder.id);
          await _loadData();
        },
      );
      if (!unlocked || !mounted) return;
      FolderUtils.unlockFolder(lockedFolder.id);
    }

    // 2. Check if note itself is locked
    NoteModel activeNote = _getNoteById(note.id) ?? note;
    if (activeNote.isLocked && activeNote.password != null && activeNote.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: activeNote.title.isEmpty ? 'Catatan' : activeNote.title,
        itemType: 'Catatan',
        correctPassword: activeNote.password!,
        onPasswordChanged: (newPass) async {
          final updated = activeNote.copyWith(isLocked: true, password: newPass);
          activeNote = updated;
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
        },
        onPasswordRemoved: () async {
          final updated = activeNote.copyWith(isLocked: false, password: null);
          activeNote = updated;
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
        },
      );
      if (!unlocked || !mounted) return;
    }
    activeNote = _getNoteById(note.id) ?? activeNote;
    _openNoteEditorDirect(activeNote);
  }

  void _openNoteEditorDirect(NoteModel note, {bool isNewNote = false}) {
    if (!isNewNote) {
      _storageService.recordNoteAccess(note.id);
    }
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, secondaryAnimation) => RepaintBoundary(
          child: NoteEditorScreen(
            note: note,
            folders: _folders,
            isNewNote: isNewNote,
            onSave: (updated) async {
              await _storageService.saveOrUpdateNote(updated);
              if (!mounted) return;
              setState(() {
                final idx = _allNotes.indexWhere((n) => n.id == updated.id);
                if (idx >= 0) {
                  _allNotes[idx] = updated;
                } else {
                  _allNotes.insert(0, updated);
                }
                _recalculateDerivedData();
              });
            },
            onDelete: (id) async {
              await _storageService.deleteNote(id);
              if (mounted) {
                setState(() {
                  _allNotes.removeWhere((n) => n.id == id);
                  _recalculateDerivedData();
                });
              }
              final noteTitle = note.title.isEmpty ? 'Catatan' : 'Catatan "${note.title}"';
              _showToast(
                '$noteTitle berhasil dihapus',
                icon: Icons.delete_outline_rounded,
                iconColor: const Color(0xFFEF4444),
              );
            },
            onFolderCreated: (newFolder) async {
              await _storageService.addFolder(newFolder);
              if (!mounted) return;
              setState(() {
                _folders.add(newFolder);
                _recalculateDerivedData();
              });
            },
          ),
        ),
        transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
          final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 180),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _showCreateFolderDialog({String? parentId}) async {
    final folder = await showDialog<FolderModel>(
      context: context,
      builder: (ctx) => CreateFolderDialog(
        folders: _folders,
        initialParentId: parentId ?? _currentFolderId,
      ),
    );
    if (folder != null) {
      await _storageService.addFolder(folder);
      await _loadData();
    }
  }

  void _openManageFolders() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, secondaryAnimation) => RepaintBoundary(
          child: FolderManageScreen(
            folders: _folders,
            notes: _allNotes,
            onSelectFolder: (folderId) {
              _navigateToFolder(folderId);
            },
            onTogglePin: (folder) async {
              await _togglePinFolder(folder);
            },
            onAddFolder: (f) async {
              await _storageService.addFolder(f);
              _loadData();
            },
            onDeleteFolder: (id, deleteNotes) async {
              await _storageService.deleteFolder(id, deleteNotes: deleteNotes);
              if (_currentFolderId == id) {
                _currentFolderId = null;
              }
              _loadData();
            },
          ),
        ),
        transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
          final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 180),
      ),
    ).then((_) => _loadData());
  }

  void _openManageNotes({String? folderId}) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (ctx, animation, secondaryAnimation) => RepaintBoundary(
          child: NoteManageScreen(
            notes: _allNotes,
            folders: _folders,
            initialFolderId: folderId,
            onNoteSaved: (updated) {
              _loadData();
            },
            onNoteDeleted: (id) {
              _loadData();
            },
          ),
        ),
        transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
          final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 180),
      ),
    ).then((_) => _loadData());
  }

  Future<void> _togglePinFolder(FolderModel folder) async {
    final updated = folder.copyWith(isPinned: !folder.isPinned);
    await _storageService.updateFolder(updated);
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.isPinned
                ? 'Folder "${folder.name}" disematkan ke atas'
                : 'Sematan folder "${folder.name}" dilepas',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _moveNote(NoteModel note) async {
    final lockedFolder = FolderUtils.getLockedAncestorFolder(note.folderId, _folders, currentFolderId: _currentFolderId);
    if (lockedFolder != null && lockedFolder.password != null && lockedFolder.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedFolder.name,
        itemType: 'Folder',
        correctPassword: lockedFolder.password!,
        onPasswordChanged: (newPass) async {
          final updated = lockedFolder.copyWith(isLocked: true, password: newPass);
          await _storageService.updateFolder(updated);
          await _loadData();
        },
        onPasswordRemoved: () async {
          final updated = lockedFolder.copyWith(isLocked: false, clearPassword: true);
          await _storageService.updateFolder(updated);
          FolderUtils.lockFolder(lockedFolder.id);
          await _loadData();
        },
      );
      if (!unlocked || !mounted) return;
      FolderUtils.unlockFolder(lockedFolder.id);
    }
    NoteModel activeNote = _getNoteById(note.id) ?? note;
    if (activeNote.isLocked && activeNote.password != null && activeNote.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: activeNote.title.isEmpty ? 'Catatan' : activeNote.title,
        itemType: 'Catatan',
        correctPassword: activeNote.password!,
        onPasswordChanged: (newPass) async {
          final updated = activeNote.copyWith(isLocked: true, password: newPass);
          activeNote = updated;
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
        },
        onPasswordRemoved: () async {
          final updated = activeNote.copyWith(isLocked: false, password: null);
          activeNote = updated;
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
        },
      );
      if (!unlocked || !mounted) return;
    }
    activeNote = _getNoteById(note.id) ?? activeNote;

    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => MoveNoteDialog(
        folders: _folders,
        currentFolderId: activeNote.folderId,
        onFolderCreated: (f) async {
          await _storageService.addFolder(f);
          await _loadData();
        },
      ),
    );

    if (selected != null && mounted) {
      final targetFolderId = (selected == '__UNASSIGNED__' || selected == '__NONE__') ? null : selected;
      await _storageService.moveNote(activeNote.id, targetFolderId);
      await _loadData();
    }
  }

  Future<void> _deleteNote(String noteId, {String? noteTitle}) async {
    await _storageService.deleteNote(noteId);
    await _loadData();
    final name = (noteTitle != null && noteTitle.isNotEmpty) ? noteTitle : 'Catatan';
    _showToast(
      '$name berhasil dihapus',
      icon: Icons.delete_outline_rounded,
      iconColor: const Color(0xFFEF4444),
    );
  }

  Future<void> _togglePin(NoteModel note) async {
    final lockedFolder = FolderUtils.getLockedAncestorFolder(note.folderId, _folders, currentFolderId: _currentFolderId);
    if (lockedFolder != null && lockedFolder.password != null && lockedFolder.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedFolder.name,
        itemType: 'Folder',
        correctPassword: lockedFolder.password!,
        onPasswordChanged: (newPass) async {
          final updated = lockedFolder.copyWith(isLocked: true, password: newPass);
          await _storageService.updateFolder(updated);
          await _loadData();
        },
        onPasswordRemoved: () async {
          final updated = lockedFolder.copyWith(isLocked: false, clearPassword: true);
          await _storageService.updateFolder(updated);
          FolderUtils.lockFolder(lockedFolder.id);
          await _loadData();
        },
      );
      if (!unlocked || !mounted) return;
      FolderUtils.unlockFolder(lockedFolder.id);
    }
    NoteModel activeNote = _getNoteById(note.id) ?? note;
    if (activeNote.isLocked && activeNote.password != null && activeNote.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: activeNote.title.isEmpty ? 'Catatan' : activeNote.title,
        itemType: 'Catatan',
        correctPassword: activeNote.password!,
        onPasswordChanged: (newPass) async {
          final updated = activeNote.copyWith(isLocked: true, password: newPass);
          activeNote = updated;
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
        },
        onPasswordRemoved: () async {
          final updated = activeNote.copyWith(isLocked: false, password: null);
          activeNote = updated;
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
        },
      );
      if (!unlocked || !mounted) return;
    }
    activeNote = _getNoteById(note.id) ?? activeNote;

    final updated = activeNote.copyWith(isPinned: !activeNote.isPinned);
    await _storageService.saveOrUpdateNote(updated);
    await _loadData();
  }

  void _confirmBatchDelete() async {
    final noteCount = _selectedNoteIds.length;
    final folderCount = _selectedFolderIds.length;
    final totalCount = _totalSelectedCount;

    if (totalCount == 0) return;

    // Check if any selected folder or its subfolder is locked
    for (final folderId in _selectedFolderIds) {
      final allDescendants = FolderUtils.getDescendantFolderIds(folderId, _folders);
      final allFolderIds = {folderId, ...allDescendants};
      FolderModel? lockedTarget;
      final lockedAncestor = FolderUtils.getLockedAncestorFolder(folderId, _folders);
      if (lockedAncestor != null && lockedAncestor.password != null && lockedAncestor.password!.isNotEmpty) {
        lockedTarget = lockedAncestor;
      } else {
        for (final id in allFolderIds) {
          final f = _folders.cast<FolderModel?>().firstWhere((item) => item?.id == id, orElse: () => null);
          if (f != null && f.isLocked && f.password != null && f.password!.isNotEmpty) {
            lockedTarget = f;
            break;
          }
        }
      }
      if (lockedTarget != null && lockedTarget.password != null && lockedTarget.password!.isNotEmpty) {
        final unlocked = await PasswordDialog.showUnlock(
          context,
          title: lockedTarget.name,
          itemType: 'Folder',
          correctPassword: lockedTarget.password!,
        );
        if (!unlocked || !mounted) return;
      }
    }

    // Check if any selected note is locked
    for (final noteId in _selectedNoteIds) {
      final note = _allNotes.cast<NoteModel?>().firstWhere((n) => n?.id == noteId, orElse: () => null);
      if (note != null && note.isLocked && note.password != null && note.password!.isNotEmpty) {
        final unlocked = await PasswordDialog.showUnlock(
          context,
          title: note.title.isEmpty ? 'Catatan' : note.title,
          itemType: 'Catatan',
          correctPassword: note.password!,
        );
        if (!unlocked || !mounted) return;
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.delete_sweep_rounded,
                color: Color(0xFFEF4444),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Hapus $totalCount Item?',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Anda akan menghapus ${[
                if (noteCount > 0) '$noteCount catatan',
                if (folderCount > 0) '$folderCount folder'
              ].join(' dan ')}.',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF1E293B),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              folderCount > 0
                  ? 'Semua catatan dan subfolder di dalam folder yang dipilih juga akan terhapus secara permanen.'
                  : 'Catatan yang dipilih akan dihapus secara permanen.',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final deletedTotal = _totalSelectedCount;

              // Delete selected notes
              for (final noteId in _selectedNoteIds) {
                await _storageService.deleteNote(noteId);
              }

              // Delete selected folders (and child contents)
              for (final folderId in _selectedFolderIds) {
                await _storageService.deleteFolder(folderId, deleteNotes: true);
                if (_currentFolderId == folderId) {
                  _currentFolderId = null;
                }
              }

              _exitSelectionMode();
              await _loadData();
              _showToast(
                '$deletedTotal item berhasil dihapus',
                icon: Icons.delete_sweep_rounded,
                iconColor: const Color(0xFFEF4444),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
  }

  void _showNoteOptions(NoteModel note) {
    final folder = _getFolderById(note.folderId);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.description_rounded,
                          color: Color(0xFF4F46E5),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.title.isEmpty ? 'Tanpa Judul' : note.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            Text(
                              folder != null
                                  ? 'Folder: ${folder.name}'
                                  : 'Folder: Tanpa Folder (Utama)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Option 0: Multi-Select Mode
                  _buildBottomSheetActionTile(
                    label: 'Pilih Banyak Item',
                    onTap: () {
                      Navigator.pop(ctx);
                      _enterSelectionModeWithNote(note.id);
                    },
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Option 1: Pin / Unpin
                  _buildBottomSheetActionTile(
                    label: note.isPinned
                        ? 'Lepas Sematan (Unpin)'
                        : 'Sematkan Catatan (Pin)',
                    onTap: () {
                      Navigator.pop(ctx);
                      _togglePin(note);
                    },
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Option 2: Rename
                  _buildBottomSheetActionTile(
                    label: 'Ganti Judul Catatan',
                    onTap: () {
                      Navigator.pop(ctx);
                      _showRenameNoteDialog(note);
                    },
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Option 3: Move
                  _buildBottomSheetActionTile(
                    label: 'Pindahkan Folder',
                    onTap: () {
                      Navigator.pop(ctx);
                      _moveNote(note);
                    },
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Option: Password / Kunci Catatan
                  _buildBottomSheetActionTile(
                    label: note.isLocked
                        ? 'Kelola Kata Sandi (Password)'
                        : 'Kunci Catatan (Password)',
                    icon: note.isLocked ? Icons.lock_rounded : Icons.lock_outline_rounded,
                    iconColor: note.isLocked ? const Color(0xFFD97706) : const Color(0xFF4F46E5),
                    onTap: () {
                      Navigator.pop(ctx);
                      _handleLockNote(note);
                    },
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                  // Option 4: Delete
                  _buildBottomSheetActionTile(
                    label: 'Hapus Catatan',
                    textColor: const Color(0xFFEF4444),
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeleteNote(note);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showFolderOptions(FolderModel folder) {
    final noteCount = _folderNoteCountMap[folder.id] ?? 0;
    final subfolderCount = _subfolderCountMap[folder.id] ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Color(folder.colorValue).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.folder_rounded,
                        color: Color(folder.colorValue),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  folder.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              if (folder.isLocked) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 15,
                                  color: Color(0xFFD97706),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            '$noteCount catatan • $subfolderCount subfolder',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                // Option 0: Multi-Select Mode
                _buildBottomSheetActionTile(
                  label: 'Pilih Banyak Item',
                  onTap: () {
                    Navigator.pop(ctx);
                    _enterSelectionModeWithFolder(folder.id);
                  },
                ),
                const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                // Option: Pin / Unpin Folder
                _buildBottomSheetActionTile(
                  label: folder.isPinned ? 'Lepas Sematan (Unpin)' : 'Sematkan Folder (Pin)',
                  onTap: () {
                    Navigator.pop(ctx);
                    _togglePinFolder(folder);
                  },
                ),
                const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                // Option 1: Rename & Color
                _buildBottomSheetActionTile(
                  label: 'Ganti Nama & Warna Folder',
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditFolderDialog(folder);
                  },
                ),
                const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                // Option 2: Move Folder
                _buildBottomSheetActionTile(
                  label: 'Pindahkan Folder Ini',
                  onTap: () {
                    Navigator.pop(ctx);
                    _showMoveFolderDialog(folder);
                  },
                ),
                const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                // Option: Password / Kunci Folder
                _buildBottomSheetActionTile(
                  label: folder.isLocked
                      ? 'Kelola Kata Sandi (Password)'
                      : 'Kunci Folder (Password)',
                  icon: folder.isLocked ? Icons.lock_rounded : Icons.lock_outline_rounded,
                  iconColor: folder.isLocked ? const Color(0xFFD97706) : const Color(0xFF4F46E5),
                  onTap: () {
                    Navigator.pop(ctx);
                    _handleLockFolder(folder);
                  },
                ),
                const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

                // Option 3: Delete Folder
                _buildBottomSheetActionTile(
                  label: 'Hapus Folder',
                  textColor: const Color(0xFFEF4444),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDeleteFolder(folder);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  void _handleLockNote(NoteModel note) async {
    final lockedFolder = FolderUtils.getLockedAncestorFolder(note.folderId, _folders, currentFolderId: _currentFolderId);
    if (lockedFolder != null && lockedFolder.password != null && lockedFolder.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedFolder.name,
        itemType: 'Folder',
        correctPassword: lockedFolder.password!,
        onPasswordChanged: (newPass) async {
          final updated = lockedFolder.copyWith(isLocked: true, password: newPass);
          await _storageService.updateFolder(updated);
          _loadData();
        },
        onPasswordRemoved: () async {
          final updated = lockedFolder.copyWith(isLocked: false, clearPassword: true);
          await _storageService.updateFolder(updated);
          FolderUtils.lockFolder(lockedFolder.id);
          _loadData();
        },
      );
      if (!unlocked || !mounted) return;
      FolderUtils.unlockFolder(lockedFolder.id);
    }

    if (!note.isLocked || note.password == null || note.password!.isEmpty) {
      final newPass = await PasswordDialog.showSetPassword(
        context,
        title: note.title.isEmpty ? 'Catatan' : note.title,
        itemType: 'Catatan',
      );
      if (newPass != null && mounted) {
        final updated = note.copyWith(
          isLocked: true,
          password: newPass,
        );
        await _storageService.saveOrUpdateNote(updated);
        await _loadData();
        _showToast(
          'Catatan berhasil dikunci dengan kata sandi',
          icon: Icons.lock_rounded,
          iconColor: const Color(0xFF10B981),
        );
      }
    } else {
      final result = await PasswordDialog.showManagePassword(
        context,
        title: note.title,
        itemType: 'Catatan',
        currentPassword: note.password!,
      );

      if (result != null && mounted) {
        if (result.action == PasswordManageAction.removed) {
          final updated = note.copyWith(
            isLocked: false,
            password: null,
          );
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
          _showToast(
            'Kunci catatan berhasil dihapus',
            icon: Icons.lock_open_rounded,
            iconColor: const Color(0xFF10B981),
          );
        } else if (result.action == PasswordManageAction.changed && result.newPassword != null) {
          final updated = note.copyWith(
            isLocked: true,
            password: result.newPassword,
          );
          await _storageService.saveOrUpdateNote(updated);
          await _loadData();
          _showToast(
            'Kata sandi catatan berhasil diubah',
            icon: Icons.check_circle_outline_rounded,
            iconColor: const Color(0xFF10B981),
          );
        }
      }
    }
  }

  void _handleLockFolder(FolderModel folder) async {
    if (!folder.isLocked || folder.password == null || folder.password!.isEmpty) {
      final newPass = await PasswordDialog.showSetPassword(
        context,
        title: folder.name,
        itemType: 'Folder',
      );
      if (newPass != null && mounted) {
        final updated = folder.copyWith(
          isLocked: true,
          password: newPass,
        );
        await _storageService.updateFolder(updated);
        await _loadData();
        _showToast(
          'Folder "${folder.name}" berhasil dikunci dengan kata sandi',
          icon: Icons.lock_rounded,
          iconColor: const Color(0xFF10B981),
        );
      }
    } else {
      final result = await PasswordDialog.showManagePassword(
        context,
        title: folder.name,
        itemType: 'Folder',
        currentPassword: folder.password!,
      );

      if (result != null && mounted) {
        if (result.action == PasswordManageAction.removed) {
          final updated = folder.copyWith(
            isLocked: false,
            clearPassword: true,
          );
          await _storageService.updateFolder(updated);
          await _loadData();
          _showToast(
            'Kunci folder "${folder.name}" berhasil dihapus',
            icon: Icons.lock_open_rounded,
            iconColor: const Color(0xFF10B981),
          );
        } else if (result.action == PasswordManageAction.changed && result.newPassword != null) {
          final updated = folder.copyWith(
            isLocked: true,
            password: result.newPassword,
          );
          await _storageService.updateFolder(updated);
          await _loadData();
          _showToast(
            'Kata sandi folder "${folder.name}" berhasil diubah',
            icon: Icons.check_circle_outline_rounded,
            iconColor: const Color(0xFF10B981),
          );
        }
      }
    }
  }

  Widget _buildBottomSheetActionTile({
    required String label,
    IconData? icon,
    Color? iconColor,
    Color textColor = const Color(0xFF1E293B),
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      leading: icon != null
          ? Icon(icon, size: 20, color: iconColor ?? textColor)
          : null,
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: Color(0xFFCBD5E1),
      ),
    );
  }

  void _showRenameNoteDialog(NoteModel note) async {
    final lockedFolder = FolderUtils.getLockedAncestorFolder(note.folderId, _folders, currentFolderId: _currentFolderId);
    if (lockedFolder != null && lockedFolder.password != null && lockedFolder.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedFolder.name,
        itemType: 'Folder',
        correctPassword: lockedFolder.password!,
        onPasswordChanged: (newPass) async {
          final updated = lockedFolder.copyWith(isLocked: true, password: newPass);
          await _storageService.updateFolder(updated);
          _loadData();
        },
        onPasswordRemoved: () async {
          final updated = lockedFolder.copyWith(isLocked: false, clearPassword: true);
          await _storageService.updateFolder(updated);
          FolderUtils.lockFolder(lockedFolder.id);
          _loadData();
        },
      );
      if (!unlocked || !mounted) return;
      FolderUtils.unlockFolder(lockedFolder.id);
    }
    if (note.isLocked && note.password != null && note.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: note.title.isEmpty ? 'Catatan' : note.title,
        itemType: 'Catatan',
        correctPassword: note.password!,
        onPasswordChanged: (newPass) async {
          final updated = note.copyWith(isLocked: true, password: newPass);
          await _storageService.saveOrUpdateNote(updated);
          _loadData();
        },
        onPasswordRemoved: () async {
          final updated = note.copyWith(isLocked: false, password: null);
          await _storageService.saveOrUpdateNote(updated);
          _loadData();
        },
      );
      if (!unlocked || !mounted) return;
    }

    final controller = TextEditingController(text: note.title);
    final formKey = GlobalKey<FormState>();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(
              Icons.drive_file_rename_outline_rounded,
              color: Color(0xFF4F46E5),
              size: 22,
            ),
            SizedBox(width: 10),
            Text(
              'Ganti Judul Catatan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            selectionControls: CustomTouchTextSelectionControls.instance,
            enableInteractiveSelection: true,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: 'Judul Catatan...',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF4F46E5), width: 1.8),
              ),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Judul tidak boleh kosong';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                final updated = note.copyWith(
                  title: controller.text.trim(),
                  updatedAt: DateTime.now(),
                );
                _storageService.saveOrUpdateNote(updated);
                _loadData();
                Navigator.pop(ctx);
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final updated = note.copyWith(
                  title: controller.text.trim(),
                  updatedAt: DateTime.now(),
                );
                _storageService.saveOrUpdateNote(updated);
                _loadData();
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteNote(NoteModel note) async {
    final lockedFolder = FolderUtils.getLockedAncestorFolder(note.folderId, _folders, currentFolderId: _currentFolderId);
    if (lockedFolder != null && lockedFolder.password != null && lockedFolder.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedFolder.name,
        itemType: 'Folder',
        correctPassword: lockedFolder.password!,
        onPasswordChanged: (newPass) async {
          final updated = lockedFolder.copyWith(isLocked: true, password: newPass);
          await _storageService.updateFolder(updated);
          _loadData();
        },
        onPasswordRemoved: () async {
          final updated = lockedFolder.copyWith(isLocked: false, clearPassword: true);
          await _storageService.updateFolder(updated);
          FolderUtils.lockFolder(lockedFolder.id);
          _loadData();
        },
      );
      if (!unlocked || !mounted) return;
      FolderUtils.unlockFolder(lockedFolder.id);
    }
    if (note.isLocked && note.password != null && note.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: note.title.isEmpty ? 'Catatan' : note.title,
        itemType: 'Catatan',
        correctPassword: note.password!,
        onPasswordChanged: (newPass) async {
          final updated = note.copyWith(isLocked: true, password: newPass);
          await _storageService.saveOrUpdateNote(updated);
          _loadData();
        },
        onPasswordRemoved: () async {
          final updated = note.copyWith(isLocked: false, password: null);
          await _storageService.saveOrUpdateNote(updated);
          _loadData();
        },
      );
      if (!unlocked || !mounted) return;
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Catatan Ini?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus catatan "${note.title.isEmpty ? "Tanpa Judul" : note.title}"? Tindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
          ),
            ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteNote(
                note.id,
                noteTitle: note.title.isEmpty ? 'Catatan' : 'Catatan "${note.title}"',
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showEditFolderDialog(FolderModel folder) {
    final nameController = TextEditingController(text: folder.name);
    final formKey = GlobalKey<FormState>();
    int selectedColor = folder.colorValue;

    final List<int> palette = [
      0xFF4F46E5, // Indigo
      0xFF3B82F6, // Blue
      0xFF06B6D4, // Cyan
      0xFF10B981, // Emerald
      0xFF84CC16, // Lime
      0xFFF59E0B, // Amber
      0xFFF97316, // Orange
      0xFFEF4444, // Red
      0xFFEC4899, // Pink
      0xFF8B5CF6, // Purple
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Ubah Folder',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nama Folder',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: nameController,
                    selectionControls: CustomTouchTextSelectionControls.instance,
                    enableInteractiveSelection: true,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: 'Nama folder...',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Color(selectedColor),
                          width: 1.8,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Nama folder tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Warna Folder',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: palette.map((c) {
                      final isSelected = selectedColor == c;
                      return GestureDetector(
                        onTap: () {
                          setDialogState(() {
                            selectedColor = c;
                          });
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? Colors.white : Colors.transparent,
                              width: 2.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Color(c).withValues(alpha: 0.5),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    )
                                  ]
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    final updated = folder.copyWith(
                      name: nameController.text.trim(),
                      colorValue: selectedColor,
                    );
                    await _storageService.updateFolder(updated);
                    await _loadData();
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(selectedColor),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showMoveFolderDialog(FolderModel folder) {
    // Closed by default so dialog is compact
    final Set<String> expandedFolderIds = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final currentTree =
              FolderUtils.buildFolderTree(_folders, excludeFolderId: folder.id);
          final parentIds = FolderUtils.getParentFolderIds(currentTree);
          final hasNested = parentIds.isNotEmpty;
          final allExpanded =
              hasNested && expandedFolderIds.length >= parentIds.length;
          final visibleNodes =
              FolderUtils.getVisibleTreeNodes(currentTree, expandedFolderIds);

          return AlertDialog(
            backgroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    'Pindahkan Folder "${folder.name}"',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
                if (hasNested)
                  IconButton(
                    tooltip: allExpanded
                        ? 'Tutup Semua Subfolder'
                        : 'Buka Semua Subfolder',
                    icon: Icon(
                      allExpanded
                          ? Icons.unfold_less_rounded
                          : Icons.unfold_more_rounded,
                      size: 20,
                      color: const Color(0xFF64748B),
                    ),
                    onPressed: () {
                      setDialogState(() {
                        if (expandedFolderIds.length >= parentIds.length) {
                          expandedFolderIds.clear();
                        } else {
                          expandedFolderIds.addAll(parentIds);
                        }
                      });
                    },
                  ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420, maxHeight: 340),
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: folder.parentId == null
                        ? const Color(0xFFEEF2FF)
                        : Colors.transparent,
                    leading: const Icon(
                      Icons.home_rounded,
                      color: Color(0xFF4F46E5),
                      size: 20,
                    ),
                    title: const Text(
                      'Folder Utama (Root / Beranda)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    trailing: folder.parentId == null
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF4F46E5),
                            size: 18,
                          )
                        : null,
                    onTap: () async {
                      final updated = folder.copyWith(parentId: null);
                      await _storageService.updateFolder(updated);
                      await _loadData();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                  const Divider(height: 10, color: Color(0xFFF1F5F9)),
                  ...visibleNodes.map((node) {
                    final itemFolder = node.folder;
                    final isSelected = folder.parentId == itemFolder.id;
                    final isExpanded = expandedFolderIds.contains(itemFolder.id);
                    final indent = node.depth * 16.0;

                    return Padding(
                      padding: EdgeInsets.only(left: indent),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        tileColor: isSelected
                            ? Color(itemFolder.colorValue).withValues(alpha: 0.12)
                            : Colors.transparent,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (node.hasChildren)
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () {
                                  setDialogState(() {
                                    if (expandedFolderIds.contains(itemFolder.id)) {
                                      expandedFolderIds.remove(itemFolder.id);
                                    } else {
                                      expandedFolderIds.add(itemFolder.id);
                                    }
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(4.0),
                                  child: Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_down_rounded
                                        : Icons.keyboard_arrow_right_rounded,
                                    size: 18,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              )
                            else if (node.depth > 0)
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(
                                  Icons.subdirectory_arrow_right_rounded,
                                  size: 16,
                                  color: Color(0xFFCBD5E1),
                                ),
                              )
                            else
                              const SizedBox(width: 26),
                            Icon(
                              Icons.folder_rounded,
                              size: 18,
                              color: Color(itemFolder.colorValue),
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                itemFolder.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight:
                                      isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: const Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            if (!isExpanded && node.hasChildren)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '+${node.children.length}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: Color(itemFolder.colorValue),
                                size: 18,
                              )
                            : null,
                        onTap: () async {
                          final updated = folder.copyWith(parentId: itemFolder.id);
                          await _storageService.updateFolder(updated);
                          await _loadData();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteFolder(FolderModel folder) async {
    final allDescendants =
        FolderUtils.getDescendantFolderIds(folder.id, _folders);
    final allFolderIds = {folder.id, ...allDescendants};

    // Check if folder itself, ancestor, or any of its descendant subfolders is locked
    FolderModel? lockedTarget;
    final lockedAncestor = FolderUtils.getLockedAncestorFolder(folder.id, _folders);
    if (lockedAncestor != null && lockedAncestor.password != null && lockedAncestor.password!.isNotEmpty) {
      lockedTarget = lockedAncestor;
    } else {
      for (final id in allFolderIds) {
        final f = _folders.cast<FolderModel?>().firstWhere((item) => item?.id == id, orElse: () => null);
        if (f != null && f.isLocked && f.password != null && f.password!.isNotEmpty) {
          lockedTarget = f;
          break;
        }
      }
    }

    if (lockedTarget != null && lockedTarget.password != null && lockedTarget.password!.isNotEmpty) {
      final unlocked = await PasswordDialog.showUnlock(
        context,
        title: lockedTarget.name,
        itemType: 'Folder',
        correctPassword: lockedTarget.password!,
      );
      if (!unlocked || !mounted) return;
    }

    final totalNotesCount = _allNotes
        .where((n) => n.folderId != null && allFolderIds.contains(n.folderId))
        .length;
    final subfolderCount = allDescendants.length;

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFEF4444),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Hapus Folder "${folder.name}"?',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 440,
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subfolderCount > 0
                      ? 'Folder ini memiliki $subfolderCount subfolder dan total $totalNotesCount catatan di dalamnya.'
                      : (totalNotesCount > 0
                          ? 'Folder ini berisi $totalNotesCount catatan.'
                          : 'Folder ini tidak memiliki catatan.'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'PILIH CARA PENGHAPUSAN:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF94A3B8),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 12),

                // Opsi 1: Hapus Folder Saja (Simpan Catatan ke Beranda)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _storageService.deleteFolder(folder.id, deleteNotes: false);
                    if (_currentFolderId == folder.id || allDescendants.contains(_currentFolderId)) {
                      _currentFolderId = null;
                    }
                    await _loadData();
                    _showToast(
                      'Folder "${folder.name}" dihapus. Catatan dipindahkan ke Beranda',
                      icon: Icons.delete_outline_rounded,
                      iconColor: const Color(0xFFEF4444),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.drive_file_move_rounded,
                            color: Color(0xFF4F46E5),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hapus Folder Saja',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Catatan tetap disimpan dan dipindahkan ke halaman utama (Tanpa Folder).',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Opsi 2: Hapus Semua (Folder & Catatan)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _storageService.deleteFolder(folder.id, deleteNotes: true);
                    if (_currentFolderId == folder.id || allDescendants.contains(_currentFolderId)) {
                      _currentFolderId = null;
                    }
                    await _loadData();
                    _showToast(
                      'Folder "${folder.name}" dan isinya berhasil dihapus',
                      icon: Icons.delete_forever_rounded,
                      iconColor: const Color(0xFFEF4444),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.delete_forever_rounded,
                            color: Color(0xFFEF4444),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hapus Semua (Folder & Isinya)',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Folder beserta seluruh catatan dan subfolder di dalamnya akan dihapus permanen.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF991B1B),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _openIqTest() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const IqIntroScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentFolder = _getFolderById(_currentFolderId);
    final breadcrumbPath = _cachedBreadcrumbPath;

    final canPopDirectly = !_isSelectionMode &&
        _searchQuery.isEmpty &&
        (!widget.isOpenedFromManage
            ? _currentFolderId == null
            : _currentFolderId == widget.initialFolderId);

    return PopScope(
      canPop: canPopDirectly,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isSelectionMode) {
          _exitSelectionMode();
          return;
        }
        if (_searchQuery.isNotEmpty) {
          _searchController.clear();
          setState(() {
            _searchQuery = '';
            _recalculateFilteredItems();
          });
          return;
        }
        if (widget.isOpenedFromManage &&
            (_currentFolderId == widget.initialFolderId || _currentFolderId == null)) {
          Navigator.pop(context);
          return;
        }
        if (_currentFolderId != null) {
          _navigateUp();
        } else if (widget.isOpenedFromManage) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: _isSelectionMode
            ? AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF1E293B),
                    size: 22,
                  ),
                  tooltip: 'Batal Memilih',
                  onPressed: _exitSelectionMode,
                ),
                title: Text(
                  _totalSelectedCount == 0
                      ? 'Pilih Item'
                      : '$_totalSelectedCount Terpilih',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: Icon(
                      _isAllSelected
                          ? Icons.deselect_rounded
                          : Icons.select_all_rounded,
                      color: const Color(0xFF4F46E5),
                      size: 22,
                    ),
                    tooltip: _isAllSelected
                        ? 'Batal Pilih Semua'
                        : 'Pilih Semua Item',
                    onPressed: _toggleSelectAll,
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: _totalSelectedCount > 0
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFCBD5E1),
                      size: 22,
                    ),
                    tooltip: 'Hapus Item Terpilih',
                    onPressed:
                        _totalSelectedCount > 0 ? _confirmBatchDelete : null,
                  ),
                  const SizedBox(width: 8),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(
                    height: 1,
                    color: const Color(0xFFE2E8F0),
                  ),
                ),
              )
            : AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                scrolledUnderElevation: 0,
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(
                    height: 1,
                    color: const Color(0xFFE2E8F0),
                  ),
                ),
                leading: (_currentFolderId != null || widget.isOpenedFromManage)
                    ? IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: Color(0xFF1E293B),
                        ),
                        tooltip: widget.isOpenedFromManage &&
                                _currentFolderId == widget.initialFolderId
                            ? 'Kembali ke Semua Folder'
                            : 'Kembali',
                        onPressed: _navigateUp,
                      )
                    : null,
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: currentFolder != null
                            ? Color(currentFolder.colorValue)
                            : const Color(0xFF4F46E5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        currentFolder != null
                            ? Icons.folder_rounded
                            : Icons.edit_note_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentFolder != null ? currentFolder.name : 'Notes',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.5,
                            ),
                          ),
                          if (currentFolder != null)
                            Text(
                              '${_currentNotes.length} catatan • ${_currentSubfolders.length} subfolder',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF64748B),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  // Three dots popup menu button (Point #3)
                  PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Icon(
                        Icons.more_vert_rounded,
                        color: Color(0xFF334155),
                        size: 20,
                      ),
                    ),
                    tooltip: 'Menu Opsi',
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    onSelected: (val) {
                      if (val == 'manage_folders') {
                        _openManageFolders();
                      } else if (val == 'manage_notes') {
                        _openManageNotes(folderId: _currentFolderId);
                      } else if (val == 'create_folder') {
                        _showCreateFolderDialog();
                      } else if (val == 'create_note') {
                        _onAddNotePressed();
                      } else if (val == 'sort_items') {
                        _showSortBottomSheet();
                      } else if (val == 'iq_test') {
                        _openIqTest();
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'sort_items',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.swap_vert_rounded,
                                size: 18,
                                color: Color(0xFF4F46E5),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Urutkan File & Folder',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'create_folder',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.create_new_folder_outlined,
                                size: 18,
                                color: Color(0xFF4F46E5),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _currentFolderId != null
                                    ? 'Buat Subfolder'
                                    : 'Buat Folder Baru',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'manage_folders',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.folder_outlined,
                                size: 18,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Kelola Folder',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'create_note',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.note_add_outlined,
                                size: 18,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Catatan Baru',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'manage_notes',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.description_outlined,
                                size: 18,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Kelola Catatan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'iq_test',
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F3FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.psychology_rounded,
                                size: 18,
                                color: Color(0xFF7C3AED),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Tes IQ',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                ],
              ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF4F46E5),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    children: [
                      // Search Bar with Filter Button
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: !_searchFilterConfig.isDefault
                                  ? const Color(0xFF4F46E5).withValues(alpha: 0.6)
                                  : const Color(0xFFE2E8F0),
                              width: !_searchFilterConfig.isDefault ? 1.5 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: !_searchFilterConfig.isDefault
                                    ? const Color(0xFF4F46E5).withValues(alpha: 0.08)
                                    : const Color(0xFF0F172A).withValues(alpha: 0.02),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  selectionControls: CustomTouchTextSelectionControls.instance,
                                  enableInteractiveSelection: true,
                                  onChanged: (val) {
                                    setState(() {
                                      _searchQuery = val;
                                      _recalculateFilteredItems();
                                    });
                                  },
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF1E293B),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: _getSearchHintText(currentFolder),
                                    hintStyle: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      color: Color(0xFF94A3B8),
                                      size: 20,
                                    ),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.clear_rounded,
                                              color: Color(0xFF94A3B8),
                                              size: 18,
                                            ),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {
                                                _searchQuery = '';
                                                _recalculateFilteredItems();
                                              });
                                            },
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                              // Filter Button with Blue Dot Badge (Shown when filter is applied)
                              IconButton(
                                tooltip: 'Filter Pencarian',
                                icon: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      Icons.tune_rounded,
                                      size: 20,
                                      color: !_searchFilterConfig.isDefault
                                          ? const Color(0xFF4F46E5)
                                          : const Color(0xFF64748B),
                                    ),
                                    if (!_searchFilterConfig.isDefault)
                                      Positioned(
                                        top: -2,
                                        right: -2,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF4F46E5),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                onPressed: () {
                                  SearchFilterSheet.show(
                                    context,
                                    currentConfig: _searchFilterConfig,
                                    currentFolder: currentFolder,
                                    onApply: (newConfig) {
                                      setState(() {
                                        _searchFilterConfig = newConfig;
                                        _recalculateFilteredItems();
                                      });
                                    },
                                  );
                                },
                              ),
                              const SizedBox(width: 4),
                            ],
                          ),
                        ),
                      ),

                      // Breadcrumbs / Hierarchy Navigator
                      _buildBreadcrumbBar(breadcrumbPath, currentFolder),

                      const SizedBox(height: 8),

                      // Main Content View (Subfolders + Notes with Smooth Transition)
                      Expanded(
                        child: _searchQuery.isNotEmpty
                            ? _buildSearchResultsView()
                            : AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                reverseDuration: const Duration(milliseconds: 150),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                layoutBuilder: (currentChild, previousChildren) {
                                  return Stack(
                                    alignment: Alignment.topCenter,
                                    children: <Widget>[
                                      ...previousChildren,
                                      ?currentChild,
                                    ],
                                  );
                                },
                                transitionBuilder: (child, animation) {
                                  final isIncoming = child.key ==
                                      ValueKey(_currentFolderId ?? '__ROOT__');

                                  final double beginX = _isNavigatingForward
                                      ? (isIncoming ? 0.03 : -0.03)
                                      : (isIncoming ? -0.03 : 0.03);

                                  final slideAnimation = Tween<Offset>(
                                    begin: Offset(beginX, 0),
                                    end: Offset.zero,
                                  ).animate(animation);

                                  return RepaintBoundary(
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: slideAnimation,
                                        child: child,
                                      ),
                                    ),
                                  );
                                },
                                child: KeyedSubtree(
                                  key: ValueKey(_currentFolderId ?? '__ROOT__'),
                                  child: _buildFolderContentView(),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
        floatingActionButton: _isSelectionMode
            ? null
            : FloatingActionButton.extended(
                onPressed: _onAddNotePressed,
                backgroundColor: currentFolder != null
                    ? Color(currentFolder.colorValue)
                    : const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                elevation: 4,
                highlightElevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                icon: const Icon(Icons.add_rounded, size: 22),
                label: Text(
                  currentFolder != null ? 'Catatan di Folder Ini' : 'Catatan Baru',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
      ),
    );
  }

  void _showToast(
    String message, {
    IconData icon = Icons.check_rounded,
    Color iconColor = const Color(0xFF10B981),
    Duration duration = const Duration(milliseconds: 2400),
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        backgroundColor: const Color(0xFF1E293B),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        elevation: 6,
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        duration: duration,
      ),
    );
  }

  void _showMoveSuccessSnackBar(String message) {
    _showToast(message, icon: Icons.check_rounded, iconColor: const Color(0xFF10B981));
  }

  Future<void> _handleNoteDroppedIntoFolder(
    NoteModel note,
    FolderModel targetFolder,
  ) async {
    await _storageService.moveNote(note.id, targetFolder.id);
    await _loadData();
    _showMoveSuccessSnackBar(
      'Catatan "${note.title.isEmpty ? 'Tanpa Judul' : note.title}" dipindahkan ke "${targetFolder.name}"',
    );
  }

  Future<void> _handleFolderDroppedIntoFolder(
    FolderModel draggedFolder,
    FolderModel targetFolder,
  ) async {
    final updated = draggedFolder.copyWith(parentId: targetFolder.id);
    await _storageService.updateFolder(updated);
    await _loadData();
    _showMoveSuccessSnackBar(
      'Folder "${draggedFolder.name}" dipindahkan ke "${targetFolder.name}"',
    );
  }

  bool _isValidDropTarget(String targetId) {
    final dragged = _draggedItem;
    if (dragged == null) return false;

    if (dragged is NoteModel) {
      if (targetId == '__ROOT__') {
        return dragged.folderId != null;
      }
      return dragged.folderId != targetId;
    } else if (dragged is FolderModel) {
      if (targetId == '__ROOT__') {
        return dragged.parentId != null;
      }
      if (dragged.id == targetId) return false;
      if (dragged.parentId == targetId) return false;
      final descendants = FolderUtils.getDescendantFolderIds(
        dragged.id,
        _folders,
      );
      if (descendants.contains(targetId)) return false;
      return true;
    }
    return false;
  }

  void _onDragUpdatePosition(Offset pointerPosition, {required bool isNote}) {
    if (_draggedItem == null) return;

    final double cardWidth = isNote ? 250.0 : 220.0;
    final double cardHeight = 56.0;
    final Offset anchor = Offset(cardWidth / 2, cardHeight / 2);

    final Rect floatingCardRect = Rect.fromLTWH(
      pointerPosition.dx - anchor.dx,
      pointerPosition.dy - anchor.dy,
      cardWidth,
      cardHeight,
    );

    String? bestTargetId;
    double maxOverlapArea = 0.0;

    // 1. Check Root target in Breadcrumb
    if (_isValidDropTarget('__ROOT__')) {
      final key = _targetKeys['__ROOT__'];
      final renderObject = key?.currentContext?.findRenderObject();
      if (renderObject is RenderBox && renderObject.hasSize && renderObject.attached) {
        final targetRect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
        if (floatingCardRect.overlaps(targetRect)) {
          final intersection = floatingCardRect.intersect(targetRect);
          final area = intersection.width * intersection.height;
          if (area > maxOverlapArea) {
            maxOverlapArea = area;
            bestTargetId = '__ROOT__';
          }
        }
      }
    }

    // 2. Check Breadcrumb folder items
    final breadcrumbPath = _cachedBreadcrumbPath;
    for (final bf in breadcrumbPath) {
      if (_isValidDropTarget(bf.id)) {
        final key = _targetKeys['breadcrumb_${bf.id}'];
        final renderObject = key?.currentContext?.findRenderObject();
        if (renderObject is RenderBox && renderObject.hasSize && renderObject.attached) {
          final targetRect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
          if (floatingCardRect.overlaps(targetRect)) {
            final intersection = floatingCardRect.intersect(targetRect);
            final area = intersection.width * intersection.height;
            if (area > maxOverlapArea) {
              maxOverlapArea = area;
              bestTargetId = bf.id;
            }
          }
        }
      }
    }

    // 3. Check Subfolders in current view
    for (final subfolder in _currentSubfolders) {
      if (_isValidDropTarget(subfolder.id)) {
        final key = _targetKeys[subfolder.id];
        final renderObject = key?.currentContext?.findRenderObject();
        if (renderObject is RenderBox && renderObject.hasSize && renderObject.attached) {
          final targetRect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
          if (floatingCardRect.overlaps(targetRect)) {
            final intersection = floatingCardRect.intersect(targetRect);
            final area = intersection.width * intersection.height;
            if (area > maxOverlapArea) {
              maxOverlapArea = area;
              bestTargetId = subfolder.id;
            }
          }
        }
      }
    }

    if (_activeHoveredFolderId.value != bestTargetId) {
      _activeHoveredFolderId.value = bestTargetId;
    }
  }

  Future<bool?> _showConfirmDropDialog({
    required String itemTitle,
    required bool isNote,
    required String targetName,
    required Color targetColor,
    Color? itemColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.drive_file_move_rounded,
                color: Color(0xFF4F46E5),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isNote ? 'Pindahkan Catatan?' : 'Pindahkan Folder?',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            Text(
              'Apakah Anda yakin ingin memindahkan ${isNote ? 'catatan' : 'folder'} ini?',
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  // Item asal
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: (itemColor ?? const Color(0xFF4F46E5)).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          isNote ? Icons.description_rounded : Icons.folder_rounded,
                          size: 16,
                          color: itemColor ?? const Color(0xFF4F46E5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          itemTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(width: 12),
                        Icon(
                          Icons.arrow_downward_rounded,
                          size: 16,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Folder tujuan
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: targetColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          targetName == 'Beranda' || targetName == 'Semua Folder'
                              ? (widget.isOpenedFromManage ? Icons.folder_copy_rounded : Icons.home_rounded)
                              : Icons.folder_rounded,
                          size: 16,
                          color: targetColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          targetName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: targetColor == const Color(0xFF4F46E5)
                                ? const Color(0xFF1E293B)
                                : targetColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF64748B),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              'Batal',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              'Pindahkan',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDropOnEnd() async {
    final targetId = _activeHoveredFolderId.value;
    final dragged = _draggedItem;
    _draggedItem = null;
    _activeHoveredFolderId.value = null;

    if (targetId == null || dragged == null) return;

    final targetName = targetId == '__ROOT__'
        ? (widget.isOpenedFromManage ? 'Semua Folder' : 'Beranda')
        : (_getFolderById(targetId)?.name ?? 'Folder Target');

    final targetColor = targetId == '__ROOT__'
        ? const Color(0xFF4F46E5)
        : Color(_getFolderById(targetId)?.colorValue ?? 0xFF4F46E5);

    if (dragged is NoteModel) {
      final confirmed = await _showConfirmDropDialog(
        itemTitle: dragged.title.isEmpty ? 'Tanpa Judul' : dragged.title,
        isNote: true,
        targetName: targetName,
        targetColor: targetColor,
      );
      if (confirmed != true) return;

      if (targetId == '__ROOT__') {
        await _storageService.moveNote(dragged.id, null);
        await _loadData();
        _showMoveSuccessSnackBar(
          'Catatan "${dragged.title.isEmpty ? 'Tanpa Judul' : dragged.title}" dipindahkan ke $targetName',
        );
      } else {
        final targetFolder = _getFolderById(targetId);
        if (targetFolder != null) {
          await _handleNoteDroppedIntoFolder(dragged, targetFolder);
        }
      }
    } else if (dragged is FolderModel) {
      final confirmed = await _showConfirmDropDialog(
        itemTitle: dragged.name,
        isNote: false,
        targetName: targetName,
        targetColor: targetColor,
        itemColor: Color(dragged.colorValue),
      );
      if (confirmed != true) return;

      if (targetId == '__ROOT__') {
        final updated = dragged.copyWith(clearParent: true);
        await _storageService.updateFolder(updated);
        await _loadData();
        _showMoveSuccessSnackBar(
          'Folder "${dragged.name}" dipindahkan ke $targetName',
        );
      } else {
        final targetFolder = _getFolderById(targetId);
        if (targetFolder != null) {
          await _handleFolderDroppedIntoFolder(dragged, targetFolder);
        }
      }
    }
  }

  Widget _buildNoteDragFeedback(NoteModel note) {
    return Material(
      color: Colors.transparent,
      child: Transform.rotate(
        angle: -0.03,
        child: Container(
          width: 250,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF4F46E5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.description_rounded,
                  color: Color(0xFF4F46E5),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      note.title.isEmpty ? 'Tanpa Judul' : note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Geser ke folder target...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF4F46E5),
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Drag handle in the top-right corner of a note card so scrolling the card body never triggers drag.
  Widget _buildNoteDragHandle(NoteModel note) {
    return Tooltip(
      message: 'Geser untuk memindahkan catatan',
      child: Draggable<Object>(
        data: note,
        dragAnchorStrategy: (draggable, context, point) => const Offset(125, 28),
        feedback: _buildNoteDragFeedback(note),
        onDragStarted: () {
          HapticFeedback.selectionClick();
          _draggedItem = note;
          _draggingNoteId.value = note.id;
        },
        onDragUpdate: (details) {
          _onDragUpdatePosition(details.globalPosition, isNote: true);
        },
        onDragEnd: (details) {
          _draggingNoteId.value = null;
          _handleDropOnEnd();
        },
        onDraggableCanceled: (velocity, offset) {
          _draggingNoteId.value = null;
          _handleDropOnEnd();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.pan_tool_rounded,
                size: 15,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDraggableNoteCard({
    required NoteModel note,
    required FolderModel? folder,
    required bool isFolderLocked,
    String? folderPath,
  }) {
    return ValueListenableBuilder<String?>(
      valueListenable: _draggingNoteId,
      builder: (context, draggingId, child) {
        return Opacity(
          opacity: draggingId == note.id ? 0.35 : 1.0,
          child: child,
        );
      },
      child: NoteCard(
        note: note,
        folder: folder,
        folderPath: folderPath,
        searchQuery: _searchQuery,
        isFolderLocked: isFolderLocked,
        trailing: _buildNoteDragHandle(note),
        onTap: () => _openNoteEditor(note),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showNoteOptions(note);
        },
      ),
    );
  }

  Widget _buildFolderDragFeedback(FolderModel folder) {
    return Material(
      color: Colors.transparent,
      child: Transform.rotate(
        angle: -0.03,
        child: Container(
          width: 220,
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Color(folder.colorValue),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Color(folder.colorValue).withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Color(folder.colorValue).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.folder_rounded,
                  color: Color(folder.colorValue),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      folder.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pindahkan folder...',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(folder.colorValue),
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Modern Breadcrumbs Bar showing folder hierarchy path (e.g. pekerjaan > shift pagi > laporan penjualan)
  Widget _buildBreadcrumbBar(
    List<FolderModel> breadcrumbPath,
    FolderModel? currentFolder,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: _breadcrumbScrollController,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Root / Beranda item (Drag Target for moving note/folder to root)
            KeyedSubtree(
              key: _getKeyForTarget('__ROOT__'),
              child: ValueListenableBuilder<String?>(
                valueListenable: _activeHoveredFolderId,
                builder: (context, hoveredId, child) {
                  final isHovered = hoveredId == '__ROOT__';
                  return _buildBreadcrumbItem(
                    label: widget.isOpenedFromManage ? 'Semua Folder' : 'Beranda',
                    icon: widget.isOpenedFromManage ? Icons.folder_copy_rounded : Icons.home_rounded,
                    isActive: _currentFolderId == null && !widget.isOpenedFromManage,
                    isDropHovered: isHovered,
                    onTap: () {
                      if (widget.isOpenedFromManage) {
                        Navigator.pop(context);
                      } else {
                        _navigateToFolder(null);
                      }
                    },
                    color: const Color(0xFF4F46E5),
                  );
                },
              ),
            ),

            // Nested Folder path items
            for (int i = 0; i < breadcrumbPath.length; i++) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
              ),
              KeyedSubtree(
                key: _getKeyForTarget('breadcrumb_${breadcrumbPath[i].id}'),
                child: ValueListenableBuilder<String?>(
                  valueListenable: _activeHoveredFolderId,
                  builder: (context, hoveredId, child) {
                    final isHovered = hoveredId == breadcrumbPath[i].id;
                    return _buildBreadcrumbItem(
                      label: breadcrumbPath[i].name,
                      icon: Icons.folder_rounded,
                      isActive: i == breadcrumbPath.length - 1,
                      isDropHovered: isHovered,
                      onTap: () => _navigateToFolder(breadcrumbPath[i].id),
                      color: Color(breadcrumbPath[i].colorValue),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBreadcrumbItem({
    required String label,
    required IconData icon,
    required bool isActive,
    bool isDropHovered = false,
    required VoidCallback onTap,
    required Color color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isDropHovered
                ? color.withValues(alpha: 0.25)
                : (isActive ? color.withValues(alpha: 0.12) : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: isDropHovered
                ? Border.all(color: color, width: 2)
                : (isActive
                    ? Border.all(color: color.withValues(alpha: 0.3), width: 1)
                    : null),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDropHovered ? Icons.drive_file_move_rounded : icon,
                size: 15,
                color: isDropHovered || isActive ? color : const Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isDropHovered || isActive
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: isDropHovered || isActive ? color : const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Folder Content View with Subfolders grid/list + Notes list (lazy slivers)
  Widget _buildFolderContentView() {
    final subfolders = _currentSubfolders;
    final notes = _currentNotes;
    final isRoot = _currentFolderId == null;
    final displayedFolders = isRoot ? subfolders.take(4).toList() : subfolders;
    final displayedNotes = notes.take(4).toList();

    if (subfolders.isEmpty && notes.isEmpty) {
      return _buildEmptyState();
    }

    final isFolderLocked = FolderUtils.isFolderOrAncestorLocked(
      _currentFolderId,
      _folders,
      currentFolderId: _currentFolderId,
      folderMap: _folderMap,
    );

    return CustomScrollView(
      slivers: [
        if (subfolders.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isRoot
                        ? 'FOLDER (${subfolders.length})'
                        : 'SUBFOLDER (${subfolders.length})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF94A3B8),
                      letterSpacing: 0.8,
                    ),
                  ),
                  if (isRoot)
                    InkWell(
                      onTap: () => _openManageFolders(),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          children: [
                            Text(
                              'Lihat Semua',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4F46E5),
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: Color(0xFF4F46E5),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    InkWell(
                      onTap: () => _showCreateFolderDialog(),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: Color(0xFF4F46E5),
                            ),
                            SizedBox(width: 2),
                            Text(
                              'Subfolder Baru',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4F46E5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: _buildSubfoldersSliverGrid(displayedFolders),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],

        // Notes Section Header
        SliverPadding(
          padding: EdgeInsets.fromLTRB(20, subfolders.isEmpty ? 8 : 0, 20, 10),
          sliver: SliverToBoxAdapter(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'CATATAN (${notes.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF94A3B8),
                        letterSpacing: 0.8,
                      ),
                    ),
                    if (notes.isNotEmpty && _currentFolderId == null) ...[
                      const SizedBox(width: 6),
                      const Text(
                        '• Tanpa Folder',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ],
                ),
                InkWell(
                  onTap: () => _openManageNotes(folderId: _currentFolderId),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        Text(
                          'Lihat Semua',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: Color(0xFF4F46E5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (notes.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    const Icon(
                      Icons.note_alt_outlined,
                      size: 32,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentFolderId != null
                          ? 'Belum ada catatan di dalam folder ini'
                          : 'Belum ada catatan di luar folder',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tekan tombol Catatan di bawah untuk membuat catatan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
            sliver: SliverList.builder(
              itemCount: displayedNotes.length,
              itemBuilder: (context, index) {
                final note = displayedNotes[index];
                final folder = _getFolderById(note.folderId);
                final isSelected = _selectedNoteIds.contains(note.id);

                if (_isSelectionMode) {
                  return NoteCard(
                    note: note,
                    folder: folder,
                    searchQuery: _searchQuery,
                    isFolderLocked: isFolderLocked,
                    isSelectionMode: true,
                    isSelected: isSelected,
                    onTap: () => _toggleNoteSelection(note.id),
                    onLongPress: () => _toggleNoteSelection(note.id),
                  );
                }

                return _buildDraggableNoteCard(
                  note: note,
                  folder: folder,
                  isFolderLocked: isFolderLocked,
                );
              },
            ),
          ),
      ],
    );
  }

  /// Modern Lazy Sliver Grid cards for Subfolders with DragTarget & Draggable
  Widget _buildSubfoldersSliverGrid(List<FolderModel> subfolders) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.crossAxisExtent > 720
            ? 4
            : (constraints.crossAxisExtent > 480 ? 3 : 2);
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 76,
          ),
          itemCount: subfolders.length,
          itemBuilder: (ctx, index) {
            final folder = subfolders[index];
            final noteCount = _folderNoteCountMap[folder.id] ?? 0;
            final subChildCount = _subfolderCountMap[folder.id] ?? 0;
            final isSelected = _selectedFolderIds.contains(folder.id);

            if (_isSelectionMode) {
              return _buildFolderCardContent(
                folder: folder,
                noteCount: noteCount,
                subChildCount: subChildCount,
                isDropHovered: false,
                isSelectionMode: true,
                isSelected: isSelected,
                onTap: () => _toggleFolderSelection(folder.id),
                onLongPress: () => _toggleFolderSelection(folder.id),
              );
            }

            return KeyedSubtree(
              key: _getKeyForTarget(folder.id),
              child: ValueListenableBuilder<String?>(
                valueListenable: _activeHoveredFolderId,
                builder: (context, hoveredId, child) {
                  final isHovered = hoveredId == folder.id;

                  return Draggable<Object>(
                    data: folder,
                    dragAnchorStrategy: (draggable, context, point) => const Offset(110, 28),
                    feedback: _buildFolderDragFeedback(folder),
                    onDragStarted: () {
                      _draggedItem = folder;
                    },
                    onDragUpdate: (details) {
                      _onDragUpdatePosition(details.globalPosition, isNote: false);
                    },
                    onDragEnd: (details) {
                      _handleDropOnEnd();
                    },
                    onDraggableCanceled: (velocity, offset) {
                      _handleDropOnEnd();
                    },
                    childWhenDragging: Opacity(
                      opacity: 0.35,
                      child: _buildFolderCardContent(
                        folder: folder,
                        noteCount: noteCount,
                        subChildCount: subChildCount,
                        isDropHovered: false,
                      ),
                    ),
                    child: _buildFolderCardContent(
                      folder: folder,
                      noteCount: noteCount,
                      subChildCount: subChildCount,
                      isDropHovered: isHovered,
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        _showFolderOptions(folder);
                      },
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFolderCardContent({
    required FolderModel folder,
    required int noteCount,
    required int subChildCount,
    required bool isDropHovered,
    bool isSelectionMode = false,
    bool isSelected = false,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
  }) {
    final borderColor = isSelectionMode
        ? (isSelected
            ? Color(folder.colorValue)
            : const Color(0xFFE2E8F0))
        : (isDropHovered
            ? Color(folder.colorValue)
            : Color(folder.colorValue).withValues(alpha: 0.25));

    final cardBg = isSelectionMode && isSelected
        ? Color(folder.colorValue).withValues(alpha: 0.08)
        : (isDropHovered
            ? Color(folder.colorValue).withValues(alpha: 0.18)
            : Colors.white);

    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: isDropHovered
            ? Matrix4.diagonal3Values(1.03, 1.03, 1.0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: (isSelectionMode && isSelected) || isDropHovered ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isDropHovered
                  ? Color(folder.colorValue).withValues(alpha: 0.2)
                  : (isSelectionMode && isSelected
                      ? Color(folder.colorValue).withValues(alpha: 0.12)
                      : const Color(0xFF0F172A).withValues(alpha: 0.02)),
              blurRadius: isDropHovered || (isSelectionMode && isSelected) ? 10 : 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap ?? () => _navigateToFolder(folder.id),
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  if (isSelectionMode) ...[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Color(folder.colorValue)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? Color(folder.colorValue)
                              : const Color(0xFFCBD5E1),
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: isDropHovered
                          ? Color(folder.colorValue)
                          : Color(folder.colorValue).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isDropHovered
                          ? Icons.file_download_rounded
                          : Icons.folder_rounded,
                      color: isDropHovered
                          ? Colors.white
                          : Color(folder.colorValue),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                folder.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDropHovered
                                      ? Color(folder.colorValue)
                                      : const Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            if (folder.isLocked) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.lock_rounded,
                                size: 12,
                                color: Color(0xFFD97706),
                              ),
                            ],
                            if (folder.isPinned) ...[
                              const SizedBox(width: 4),
                              Transform.rotate(
                                angle: 0.45,
                                child: Icon(
                                  Icons.push_pin_rounded,
                                  size: 13,
                                  color: Color(folder.colorValue),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isDropHovered
                              ? 'Pindahkan ke sini'
                              : (subChildCount > 0
                                  ? '$noteCount note • $subChildCount sub'
                                  : '$noteCount catatan'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isDropHovered
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isDropHovered
                                ? Color(folder.colorValue)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isSelectionMode)
                    Icon(
                      isDropHovered
                          ? Icons.arrow_downward_rounded
                          : Icons.chevron_right_rounded,
                      size: 16,
                      color: isDropHovered
                          ? Color(folder.colorValue)
                          : const Color(0xFFCBD5E1),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getSearchHintText(FolderModel? currentFolder) {
    final folderName = currentFolder?.name ?? 'Beranda';
    if (_searchFilterConfig.scope == SearchScope.currentFolder) {
      if (_searchFilterConfig.itemType == SearchItemType.notes) {
        return 'Cari catatan di "$folderName"...';
      } else if (_searchFilterConfig.itemType == SearchItemType.folders) {
        return 'Cari subfolder di "$folderName"...';
      }
      return 'Cari di folder "$folderName"...';
    } else {
      if (_searchFilterConfig.itemType == SearchItemType.notes) {
        return 'Cari di semua catatan...';
      } else if (_searchFilterConfig.itemType == SearchItemType.folders) {
        return 'Cari di semua folder...';
      }
      return 'Cari catatan & folder...';
    }
  }

  /// Search Results View across all folders or current folder
  Widget _buildSearchResultsView() {
    final matchedFolders = _cachedSearchFolders;
    final matchedNotes = _cachedCurrentNotes;
    final totalResults = matchedFolders.length + matchedNotes.length;

    if (totalResults == 0) {
      return _buildSearchEmptyState();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
      children: [
        // Match Summary Header
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE0E7FF)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: Color(0xFF4F46E5),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ditemukan ${[
                    if (matchedFolders.isNotEmpty) '${matchedFolders.length} folder',
                    if (matchedNotes.isNotEmpty) '${matchedNotes.length} catatan',
                  ].join(' dan ')} untuk "$_searchQuery"',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3730A3),
                  ),
                ),
              ),
              if (!_searchFilterConfig.isDefault)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _searchFilterConfig = const SearchFilterConfig();
                      _recalculateFilteredItems();
                    });
                  },
                  child: const Text(
                    'Reset Filter',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4F46E5),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // 1. Folders Section (if any matched)
        if (matchedFolders.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_outlined,
                  size: 16,
                  color: Color(0xFF475569),
                ),
                const SizedBox(width: 6),
                Text(
                  'Folder (${matchedFolders.length})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          ...matchedFolders.map((folder) => _buildSearchFolderCard(folder)),
          const SizedBox(height: 12),
        ],

        // 2. Notes Section (if any matched)
        if (matchedNotes.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.note_alt_outlined,
                  size: 16,
                  color: Color(0xFF475569),
                ),
                const SizedBox(width: 6),
                Text(
                  'Catatan (${matchedNotes.length})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          ...matchedNotes.map((note) {
            final folder = _getFolderById(note.folderId);
            final isFolderLocked = FolderUtils.isFolderOrAncestorLocked(
              note.folderId,
              _folders,
              currentFolderId: _currentFolderId,
              folderMap: _folderMap,
            );
            final isLockedForDisplay = isFolderLocked;
            final folderPathStr = FolderUtils.getFolderPathString(
              note.folderId,
              _folders,
              separator: ' > ',
              rootLabel: 'Utama',
              folderMap: _folderMap,
            );
            final isSelected = _selectedNoteIds.contains(note.id);

            if (_isSelectionMode) {
              return NoteCard(
                note: note,
                folder: folder,
                folderPath: folderPathStr,
                searchQuery: _searchQuery,
                isFolderLocked: isLockedForDisplay,
                isSelectionMode: true,
                isSelected: isSelected,
                onTap: () => _toggleNoteSelection(note.id),
              );
            }

            return _buildDraggableNoteCard(
              note: note,
              folder: folder,
              folderPath: folderPathStr,
              isFolderLocked: isLockedForDisplay,
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSearchFolderCard(FolderModel folder) {
    final parentPathStr = FolderUtils.getFolderPathString(
      folder.parentId,
      _folders,
      separator: ' > ',
      rootLabel: 'Folder Utama (Root)',
      folderMap: _folderMap,
    );
    final noteCount = _folderNoteCountMap[folder.id] ?? 0;
    final subChildCount = _subfolderCountMap[folder.id] ?? 0;
    final isSelected = _selectedFolderIds.contains(folder.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? Color(folder.colorValue).withValues(alpha: 0.08)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? Color(folder.colorValue)
              : const Color(0xFFE2E8F0),
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSelectionMode
              ? () => _toggleFolderSelection(folder.id)
              : () => _navigateToFolder(folder.id),
          onLongPress: _isSelectionMode
              ? () => _toggleFolderSelection(folder.id)
              : () {
                  HapticFeedback.mediumImpact();
                  _showFolderOptions(folder);
                },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                if (_isSelectionMode) ...[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Color(folder.colorValue)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? Color(folder.colorValue)
                            : const Color(0xFFCBD5E1),
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                ],
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Color(folder.colorValue).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.folder_rounded,
                    color: Color(folder.colorValue),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              folder.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          if (folder.isLocked) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.lock_rounded,
                              size: 13,
                              color: Color(0xFFD97706),
                            ),
                          ],
                          if (folder.isPinned) ...[
                            const SizedBox(width: 4),
                            Transform.rotate(
                              angle: 0.45,
                              child: Icon(
                                Icons.push_pin_rounded,
                                size: 13,
                                color: Color(folder.colorValue),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.subdirectory_arrow_right_rounded,
                            size: 13,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              parentPathStr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            subChildCount > 0
                                ? '$noteCount note • $subChildCount sub'
                                : '$noteCount catatan',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!_isSelectionMode)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Color(0xFFCBD5E1),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchEmptyState() {
    final hasCustom = !_searchFilterConfig.isDefault;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 42,
                color: Color(0xFF4F46E5),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tidak Ada Hasil Ditemukan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tidak ada item yang cocok dengan "$_searchQuery".',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded,
                          size: 16, color: Color(0xFFF59E0B)),
                      SizedBox(width: 6),
                      Text(
                        'Saran Pencarian:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_searchFilterConfig.scope == SearchScope.currentFolder)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• Coba ubah cakupan ke "Semua Menyeluruh".',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ),
                  if (_searchFilterConfig.target != SearchTarget.all)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• Coba cari berdasarkan "Judul & Isi Teks".',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ),
                  if (_searchFilterConfig.itemType != SearchItemType.all)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• Coba ubah jenis item ke "Semua Jenis".',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ),
                  const Text(
                    '• Periksa kembali ejaan kata kunci pencarian.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            if (hasCustom) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _searchFilterConfig = const SearchFilterConfig();
                    _recalculateFilteredItems();
                  });
                },
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reset Semua Filter'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final currentFolder = _getFolderById(_currentFolderId);
    final themeColor = currentFolder != null
        ? Color(currentFolder.colorValue)
        : const Color(0xFF4F46E5);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: themeColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.folder_open_rounded,
                size: 52,
                color: themeColor,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _currentFolderId != null
                  ? 'Folder Ini Masih Kosong'
                  : 'Belum Ada Catatan & Folder',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _currentFolderId != null
                  ? 'Folder "${currentFolder?.name ?? ''}" belum memiliki catatan atau subfolder.'
                  : 'Mulai buat catatan atau folder baru untuk mengatur ide Anda.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF94A3B8),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
