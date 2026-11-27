import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/bloc/diary/diary_cubit.dart';
import 'package:habitflow/main.dart';
import 'package:habitflow/models/diary_entry.dart';
import 'package:habitflow/screens/photo_diary_screen.dart';
import 'package:habitflow/services/location_service.dart';
import 'package:habitflow/services/media_service.dart';
import 'package:habitflow/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

final narxoz = GeoFix(
  latitude: 43.238949,
  longitude: 76.889709,
  altitude: 812.3,
  accuracy: 12.4,
  timestamp: DateTime(2026, 11, 24, 14, 30, 15),
);

class FakeLocation implements LocationService {
  Completer<GeoFix>? pending;
  LocationException? error;
  var openedLocationSettings = 0;
  var openedAppSettings = 0;

  @override
  Future<GeoFix> getCurrentLocation() async {
    if (error != null) throw error!;
    if (pending != null) return pending!.future;
    return narxoz;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings++;
    return true;
  }
}

class FakeMedia extends MediaService {
  FakeMedia(this.photoPath);

  final String photoPath;
  final sources = <ImageSource>[];
  MediaException? error;
  final deleted = <String>[];

  @override
  Future<String?> pickPhoto(ImageSource source) async {
    sources.add(source);
    if (error != null) throw error!;
    return photoPath;
  }

  @override
  Future<String> keep(String tempPath) async => tempPath;

  @override
  Future<void> delete(String path) async => deleted.add(path);

  @override
  Future<bool> openSettings() async => true;
}

/// The diary's ListView builds lazily, so scroll until [finder] exists.
Future<void> scrollTo(WidgetTester tester, Finder finder) =>
    tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(PhotoDiaryScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );

void main() {
  late String photo;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('diary_test');
    photo = '${dir.path}/photo.jpg';
    await File(photo).writeAsBytes([0]);
  });

  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1179, 2556);
    view.devicePixelRatio = 3;
  });

  group('DiaryEntry', () {
    test('survives a JSON round-trip, with and without GPS', () {
      final entries = [
        DiaryEntry(
          id: '1',
          photoPath: '/a.jpg',
          caption: 'Campus Quad',
          createdAt: DateTime(2026, 11, 24, 14, 30, 15),
          location: narxoz,
        ),
        DiaryEntry(
          id: '2',
          photoPath: '/b.jpg',
          caption: 'Indoors',
          createdAt: DateTime(2026, 11, 25),
        ),
      ];
      expect(DiaryEntry.decodeList(DiaryEntry.encodeList(entries)), entries);
      expect(DiaryEntry.decodeList('garbage'), isEmpty);
      expect(DiaryEntry.decodeList(null), isEmpty);
    });

    test('formatting', () {
      expect(narxoz.shortLabel, '43.2389° N, 76.8897° E');
      expect(formatTimestamp(narxoz.timestamp), '2026-11-24 14:30:15');
    });

    test('DiaryCubit persists across a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final entry = DiaryEntry(
        id: 'x',
        photoPath: '/x.jpg',
        caption: 'Saved',
        createdAt: DateTime(2026),
        location: narxoz,
      );
      DiaryCubit(prefs: prefs).add(entry);
      expect(DiaryCubit(prefs: prefs).state, [entry]);

      DiaryCubit(prefs: prefs).remove('x');
      expect(DiaryCubit(prefs: prefs).state, isEmpty);
    });
  });

  group('Photo Diary screen', () {
    late FakeLocation location;
    late FakeMedia media;
    late SharedPreferences prefs;

    Future<void> openDiary(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      location = FakeLocation();
      media = FakeMedia(photo);
      await tester.pumpWidget(
        HabitflowApp(
          state: AppState(),
          prefs: prefs,
          requireLogin: false,
          locationService: location,
          mediaService: media,
        ),
      );
      await tester.tap(find.byIcon(Icons.person_outline_rounded).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Geotagged Photo Diary'));
      await tester.tap(find.text('Geotagged Photo Diary'));
      await tester.pumpAndSettle();
    }

    testWidgets('pick → auto GPS with spinner → save → feed → delete', (
      tester,
    ) async {
      await openDiary(tester);
      expect(find.byKey(const Key('photoPlaceholder')), findsOneWidget);
      expect(find.text('📜 Diary Entries (0)'), findsOneWidget);

      location.pending = Completer();
      await tester.tap(find.text('Pick Gallery'));
      await tester.pump();
      await tester.pump();
      expect(media.sources, [ImageSource.gallery]);
      expect(find.byKey(const Key('photoPreview')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Acquiring GPS lock…'), findsWidgets);

      location.pending!.complete(narxoz);
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('43.238949'), findsOneWidget);
      expect(find.text('76.889709'), findsOneWidget);
      expect(find.text('± 12.4 m'), findsOneWidget);
      expect(find.text('812.3 m'), findsOneWidget);
      expect(find.text('2026-11-24 14:30:15'), findsOneWidget);

      await scrollTo(tester, find.byKey(const Key('captionField')));
      await tester.enterText(
        find.byKey(const Key('captionField')),
        'Campus Quad',
      );
      await scrollTo(tester, find.text('Save Entry'));
      await tester.tap(find.text('Save Entry'));
      await tester.pumpAndSettle();

      expect(find.text('Entry saved to diary'), findsOneWidget);
      await scrollTo(tester, find.text('Campus Quad'));
      expect(find.text('📜 Diary Entries (1)'), findsOneWidget);
      expect(find.text('Campus Quad'), findsOneWidget);
      expect(find.text('43.2389° N, 76.8897° E'), findsOneWidget);
      final saved = DiaryEntry.decodeList(prefs.getString(kDiaryKey)).single;
      expect(saved.photoPath, photo);
      expect(saved.location, narxoz);

      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      expect(find.text('📜 Diary Entries (0)'), findsOneWidget);
      expect(media.deleted, [photo]);
      expect(DiaryEntry.decodeList(prefs.getString(kDiaryKey)), isEmpty);
      await tester.drag(
        find.text('📜 Diary Entries (0)'),
        const Offset(0, 2000),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('photoPlaceholder')), findsOneWidget);
    });

    testWidgets('GPS off → dialog that opens location settings', (
      tester,
    ) async {
      await openDiary(tester);
      location.error = const LocationException(
        LocationProblem.serviceDisabled,
        'off',
      );
      await tester.tap(find.text('Fetch Current GPS Location'));
      await tester.pumpAndSettle();
      expect(find.text('GPS is turned off'), findsOneWidget);

      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();
      expect(location.openedLocationSettings, 1);
      expect(find.text('GPS is turned off'), findsNothing);
    });

    testWidgets('permission denials are handled without crashing', (
      tester,
    ) async {
      await openDiary(tester);

      location.error = const LocationException(
        LocationProblem.deniedForever,
        'Location is blocked.',
      );
      await tester.tap(find.text('Fetch Current GPS Location'));
      await tester.pumpAndSettle();
      expect(find.text('Location is blocked.'), findsOneWidget);
      await tester.tap(find.text('SETTINGS'));
      await tester.pumpAndSettle();
      expect(location.openedAppSettings, 1);

      media.error = const MediaException(
        'Camera access is blocked.',
        openSettings: true,
      );
      await tester.tap(find.text('Take Photo'));
      await tester.pumpAndSettle();
      expect(media.sources, [ImageSource.camera]);
      expect(find.text('Camera access is blocked.'), findsOneWidget);
      expect(find.byKey(const Key('photoPlaceholder')), findsOneWidget);
    });

    testWidgets('bottom sheet offers Camera and Gallery', (tester) async {
      await openDiary(tester);
      await tester.tap(find.text('No photo yet'));
      await tester.pumpAndSettle();
      expect(find.text('Camera'), findsOneWidget);
      await tester.tap(find.text('Camera'));
      await tester.pumpAndSettle();
      expect(media.sources, [ImageSource.camera]);
      expect(find.text('43.238949'), findsOneWidget);
    });
  });
}
