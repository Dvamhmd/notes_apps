import 'package:uuid/uuid.dart';
import '../models/note_model.dart';

class NoteUtils {
  static const Uuid _uuid = Uuid();

  static const List<String> _indonesianMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Formats a creation date as the default note title (e.g. "2 Des 2026").
  static String formatDefaultTitle(DateTime date) {
    final monthName = _indonesianMonths[date.month - 1];
    return '${date.day} $monthName ${date.year}';
  }

  /// Creates a blank note with its creation date as the default title.
  static NoteModel createNewNote({
    String? folderId,
    DateTime? createdAt,
  }) {
    final now = createdAt ?? DateTime.now();
    return NoteModel(
      id: _uuid.v4(),
      title: formatDefaultTitle(now),
      contentJson: r'[{"insert":"\n"}]',
      plainText: '',
      folderId: folderId,
      createdAt: now,
      updatedAt: now,
      accessCount: 1,
      lastAccessedAt: now,
    );
  }
}
