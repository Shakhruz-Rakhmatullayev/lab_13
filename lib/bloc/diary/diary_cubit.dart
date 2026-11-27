import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/diary_entry.dart';

const kDiaryKey = 'photo_diary_entries';

/// The saved diary pages, newest first. The list is written to
/// SharedPreferences as one JSON string after every change, so the diary
/// works fully offline and survives an app restart.
class DiaryCubit extends Cubit<List<DiaryEntry>> {
  DiaryCubit({SharedPreferences? prefs})
    : _prefs = prefs,
      super(
        List.unmodifiable(DiaryEntry.decodeList(prefs?.getString(kDiaryKey))),
      );

  final SharedPreferences? _prefs;

  void add(DiaryEntry entry) => _set([entry, ...state]);

  void remove(String id) => _set([
    for (final e in state)
      if (e.id != id) e,
  ]);

  void _set(List<DiaryEntry> entries) {
    emit(List.unmodifiable(entries));
    _prefs?.setString(kDiaryKey, DiaryEntry.encodeList(entries));
  }
}
