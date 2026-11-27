import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/diary/diary_cubit.dart';
import '../models/diary_entry.dart';
import '../services/location_service.dart';
import '../services/media_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';

/// LW13 "Narxoz Geotagged Photo Diary".
///
/// Take or pick a photo, tag it with a GPS fix, add a caption and save it to
/// an offline diary feed.
class PhotoDiaryScreen extends StatefulWidget {
  const PhotoDiaryScreen({super.key});

  @override
  State<PhotoDiaryScreen> createState() => _PhotoDiaryScreenState();
}

class _PhotoDiaryScreenState extends State<PhotoDiaryScreen> {
  late final MediaService _media = context.read<MediaService>();
  late final LocationService _location = context.read<LocationService>();
  final _caption = TextEditingController();

  String? _photoPath;
  GeoFix? _fix;
  bool _locating = false;
  bool _saving = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  // ───────────────────────── Media ─────────────────────────

  Future<void> _pick(ImageSource source) async {
    try {
      final path = await _media.pickPhoto(source);
      if (path == null || !mounted) return; // user cancelled
      setState(() => _photoPath = path);
      // Tag the new photo right away.
      await _fetchLocation();
    } on MediaException catch (e) {
      if (!mounted) return;
      _snack(
        e.message,
        error: true,
        action: e.openSettings
            ? SnackBarAction(
                label: 'SETTINGS',
                textColor: Colors.white,
                onPressed: _media.openSettings,
              )
            : null,
      );
    }
  }

  /// Modal bottom sheet alternative to the two buttons (tap the preview).
  void _chooseSource() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Camera'),
              subtitle: const Text('Take a new photo'),
              onTap: () {
                Navigator.pop(sheet);
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Gallery'),
              subtitle: const Text('Choose an existing picture'),
              onTap: () {
                Navigator.pop(sheet);
                _pick(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── GPS ─────────────────────────

  Future<void> _fetchLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    LocationException? error;
    try {
      final fix = await _location.getCurrentLocation();
      if (mounted) setState(() => _fix = fix);
    } on LocationException catch (e) {
      error = e;
    } finally {
      // Stop the spinner before any dialog / SnackBar appears.
      if (mounted) setState(() => _locating = false);
    }
    if (error == null || !mounted) return;

    switch (error.problem) {
      case LocationProblem.serviceDisabled:
        await _askToEnableGps();
      case LocationProblem.deniedForever:
        _snack(
          error.message,
          error: true,
          action: SnackBarAction(
            label: 'SETTINGS',
            textColor: Colors.white,
            onPressed: _location.openAppSettings,
          ),
        );
      case LocationProblem.denied || LocationProblem.failed:
        _snack(error.message, error: true);
    }
  }

  Future<void> _askToEnableGps() {
    return showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: const Icon(Icons.location_off_rounded),
        title: const Text('GPS is turned off'),
        content: const Text(
          'Turn on location services so your photo can be geotagged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialog);
              _location.openLocationSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Save ─────────────────────────

  Future<void> _save() async {
    final photo = _photoPath;
    if (photo == null || _saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final kept = await _media.keep(photo);
      final caption = _caption.text.trim();
      if (!mounted) return;
      context.read<DiaryCubit>().add(
        DiaryEntry(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          photoPath: kept,
          caption: caption.isEmpty ? 'Untitled moment' : caption,
          createdAt: DateTime.now(),
          location: _fix,
        ),
      );
      _caption.clear();
      setState(() {
        _photoPath = null;
        _fix = null;
      });
      _snack('Entry saved to diary');
    } on FileSystemException catch (e) {
      if (mounted) {
        _snack('Could not save the photo: ${e.message}', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _delete(DiaryEntry entry) {
    context.read<DiaryCubit>().remove(entry.id);
    _media.delete(entry.photoPath);
    _snack('Entry deleted');
  }

  void _snack(String text, {bool error = false, SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, style: const TextStyle(color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? AppColors.danger : AppColors.ink,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          action: action,
        ),
      );
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final entries = context.watch<DiaryCubit>().state;

    return Scaffold(
      backgroundColor: Palette.of(context).bgBottom,
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          SafeArea(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                ScreenHeader(
                  title: 'Photo Journal',
                  onBack: () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: 18),
                const Text('📸 Narxoz Photo Journal', style: AppText.title),
                const SizedBox(height: 14),
                _PhotoPreview(path: _photoPath, onTap: _chooseSource),
                const SizedBox(height: 14),
                _LocationPanel(fix: _fix, loading: _locating),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.photo_camera_rounded,
                        label: 'Take Photo',
                        onTap: () => _pick(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.photo_library_rounded,
                        label: 'Pick Gallery',
                        onTap: () => _pick(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ActionButton(
                  icon: Icons.my_location_rounded,
                  label: _locating
                      ? 'Acquiring GPS lock…'
                      : 'Fetch Current GPS Location',
                  onTap: _locating ? null : _fetchLocation,
                ),
                const SizedBox(height: 22),
                GlassTextField(
                  key: const Key('captionField'),
                  controller: _caption,
                  hint: 'Caption, e.g. Campus Quad at Narxoz',
                  prefixIcon: Icons.edit_note_rounded,
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: _saving ? 'Saving…' : 'Save Entry',
                  icon: Icons.save_rounded,
                  onTap: _photoPath == null || _saving ? null : _save,
                ),
                const SizedBox(height: 28),
                Text(
                  '📜 Diary Entries (${entries.length})',
                  style: AppText.section,
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  const _EmptyDiary()
                else
                  for (final entry in entries)
                    Padding(
                      key: ValueKey(entry.id),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _EntryCard(
                        entry: entry,
                        onDelete: () => _delete(entry),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Live preview in a rounded container, or a camera placeholder.
class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.path, required this.onTap});

  final String? path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    return Pressable(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
              borderRadius: BorderRadius.circular(26),
            ),
            child: path == null
                ? Column(
                    key: const Key('photoPlaceholder'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.photo_camera_outlined,
                        size: 56,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 10),
                      const Text('No photo yet', style: AppText.section),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap to take or choose a photo',
                        style: AppText.caption,
                      ),
                    ],
                  )
                : Image.file(
                    File(path),
                    key: const Key('photoPreview'),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (_, _, _) =>
                        const _BrokenImage(size: 48, box: null),
                  ),
          ),
        ),
      ),
    );
  }
}

class _LocationPanel extends StatelessWidget {
  const _LocationPanel({required this.fix, required this.loading});

  final GeoFix? fix;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final fix = this.fix;
    return Glass(
      opacity: 0.16,
      padding: const EdgeInsets.all(16),
      child: loading
          ? const Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 14),
                Text('Acquiring GPS lock…', style: AppText.body),
              ],
            )
          : fix == null
          ? Row(
              children: [
                Icon(
                  Icons.location_searching_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'No GPS fix yet. Tap "Fetch Current GPS Location".',
                    style: AppText.body,
                  ),
                ),
              ],
            )
          : Column(
              children: [
                _InfoRow('📍 Latitude', fix.latitude.toStringAsFixed(6)),
                _InfoRow('📍 Longitude', fix.longitude.toStringAsFixed(6)),
                _InfoRow('⛰️ Altitude', '${fix.altitude.toStringAsFixed(1)} m'),
                _InfoRow(
                  '🎯 Accuracy',
                  '± ${fix.accuracy.toStringAsFixed(1)} m',
                ),
                _InfoRow('⏰ Timestamp', formatTimestamp(fix.timestamp)),
              ],
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: AppText.caption.copyWith(fontSize: 14)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.5 : 1,
        duration: const Duration(milliseconds: 200),
        child: Glass(
          radius: 22,
          opacity: 0.2,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, required this.onDelete});

  final DiaryEntry entry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final location = entry.location;
    return Glass(
      radius: 22,
      opacity: 0.16,
      padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(entry.photoPath),
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              cacheWidth: 216, // decode a small thumbnail, not the full photo
              errorBuilder: (_, _, _) => const _BrokenImage(size: 28),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  location?.shortLabel ?? 'No location',
                  style: AppText.caption.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(formatTimestamp(entry.createdAt), style: AppText.caption),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete entry',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _BrokenImage extends StatelessWidget {
  const _BrokenImage({required this.size, this.box = 72});

  final double size;

  /// Square side in px, or null to fill the parent.
  final double? box;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: box ?? double.infinity,
      height: box ?? double.infinity,
      alignment: Alignment.center,
      color: Colors.white.withValues(alpha: 0.12),
      child: Icon(
        Icons.broken_image_outlined,
        size: size,
        color: Colors.white.withValues(alpha: 0.8),
      ),
    );
  }
}

class _EmptyDiary extends StatelessWidget {
  const _EmptyDiary();

  @override
  Widget build(BuildContext context) {
    return Glass(
      opacity: 0.12,
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          Icon(
            Icons.auto_stories_outlined,
            size: 40,
            color: Colors.white.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 10),
          Text(
            'No entries yet. Capture a moment and save it here.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
