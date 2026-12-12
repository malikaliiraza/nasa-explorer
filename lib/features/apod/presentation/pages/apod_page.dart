import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/network_image.dart';
import '../../data/repositories/apod_repository.dart';
import '../../domain/entities/apod.dart';
import '../../../saved/data/saved_repository.dart';
import '../../../saved/domain/entities/saved_item.dart';
import '../../../saved/presentation/widgets/save_button.dart';
import '../widgets/apod_card.dart';

/// Astronomy Picture of the Day page.
///
/// Shows today's picture by default; the date button opens a date
/// picker (APOD archive starts 16 June 1995). Loading, error/retry
/// and video states are all handled explicitly.
class ApodPage extends StatefulWidget {
  const ApodPage({
    super.key,
    this.repository,
    this.savedRepository,
    this.initialDate,
  });

  /// Repository override, used by tests to avoid the live API.
  final ApodRepository? repository;

  /// Saved-items repository for the heart button. A real one is
  /// created when none is supplied, so the button works everywhere.
  final SavedRepository? savedRepository;

  /// Date to load first; defaults to today. Used by tests.
  final DateTime? initialDate;

  @override
  State<ApodPage> createState() => _ApodPageState();
}

class _ApodPageState extends State<ApodPage> {
  static final DateTime _firstApodDate = DateTime(1995, 6, 16);

  late final ApodRepository _repository;
  late final SavedRepository _savedRepository;
  late DateTime _selectedDate;
  Future<Apod?>? _future;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ApodRepository();
    _savedRepository = widget.savedRepository ?? SavedRepository();
    final today = DateTime.now();
    _selectedDate =
        widget.initialDate ?? DateTime(today.year, today.month, today.day);
    _load();
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.close();
    super.dispose();
  }

  void _load() {
    setState(() {
      _errorMessage = null;
      // On failure the future completes with null and the message is kept
      // in _errorMessage — never rethrow here, or the error can fire
      // before the FutureBuilder subscribes and surface as an unhandled
      // async error.
      _future = _repository
          .fetchApod(date: _selectedDate)
          .then<Apod?>((apod) => apod)
          .catchError((Object error) {
            if (error is ApiException) {
              _errorMessage = error.message;
            } else {
              _errorMessage = 'Could not load the picture. Please try again.';
            }
            return null;
          });
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _firstApodDate,
      lastDate: DateTime.now(),
      helpText: 'Choose a picture date',
    );
    if (picked != null &&
        (picked.year != _selectedDate.year ||
            picked.month != _selectedDate.month ||
            picked.day != _selectedDate.day)) {
      setState(() => _selectedDate = picked);
      _load();
    }
  }

  Future<void> _openVideo(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the video link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NASA Explorer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Choose date',
            onPressed: _pickDate,
            // 48dp touch target.
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
      body: FutureBuilder<Apod?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Loading today’s picture…');
          }
          if (snapshot.data == null) {
            return ErrorView(
              message:
                  _errorMessage ??
                  'Could not load the picture. Please try again.',
              onRetry: _load,
            );
          }
          final apod = snapshot.data!;
          return _ApodContent(
            apod: apod,
            savedRepository: _savedRepository,
            onOpenVideo: _openVideo,
            onPickDate: _pickDate,
            onRetry: _load,
          );
        },
      ),
    );
  }
}

class _ApodContent extends StatelessWidget {
  const _ApodContent({
    required this.apod,
    required this.savedRepository,
    required this.onOpenVideo,
    required this.onPickDate,
    required this.onRetry,
  });

  final Apod apod;
  final SavedRepository savedRepository;
  final Future<void> Function(String url) onOpenVideo;
  final Future<void> Function() onPickDate;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget media;
    if (apod.isPlaceholder) {
      // Never present NASA's generic logo as if it were the picture of
      // the day. Show an explicit placeholder panel instead; the real
      // explanation is still shown below.
      media = const ColoredBox(
        color: AppTheme.surface,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.image_not_supported_outlined,
                  size: 40,
                  color: AppTheme.mutedText,
                  semanticLabel: 'Placeholder image from NASA',
                ),
                SizedBox(height: 12),
                Text(
                  'NASA placeholder image',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.primaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    } else if (apod.isVideo) {
      final thumb = apod.displayImageUrl;
      media = Stack(
        fit: StackFit.expand,
        children: [
          if (thumb != null)
            NasaNetworkImage(
              imageUrl: thumb,
              semanticLabel: 'Video thumbnail for ${apod.title}',
            )
          else
            const ColoredBox(
              color: AppTheme.surface,
              child: Center(
                child: Icon(
                  Icons.play_circle_outline,
                  size: 48,
                  color: AppTheme.mutedText,
                ),
              ),
            ),
          Center(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.play_arrow,
                size: 48,
                color: Colors.white,
                semanticLabel: 'Play video',
              ),
            ),
          ),
        ],
      );
    } else {
      final imageUrl = apod.displayImageUrl ?? apod.url;
      media = NasaNetworkImage(imageUrl: imageUrl, semanticLabel: apod.title);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (apod.isPlaceholder) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.hairline),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_outlined,
                    size: 20,
                    color: AppTheme.warning,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NASA is returning a placeholder image for this date, '
                          'not the real picture. The explanation below is the '
                          'real one.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: onRetry,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onPickDate,
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(
                      'Picture date: ${AppConfig.formatDate(apod.date)}',
                      semanticsLabel:
                          'Picture date ${AppConfig.formatDate(apod.date)}. Tap to change date.',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SaveButton(
                  item: SavedItem.fromApod(apod),
                  repository: savedRepository,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ApodCard(apod: apod, media: media),
          if (apod.isVideo) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => onOpenVideo(apod.url),
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Watch video'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Today’s picture is a video. Tap above to watch it in your browser.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
