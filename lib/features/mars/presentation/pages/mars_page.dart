import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../saved/data/saved_repository.dart';
import '../../data/repositories/mars_repository.dart';
import '../../domain/entities/mars_photo.dart';
import '../../domain/entities/mars_rover.dart';
import '../../domain/entities/rover_manifest.dart';
import '../widgets/mars_photo_card.dart';
import 'mars_photo_detail_page.dart';

enum _MarsQueryMode { earthDate, sol }

/// Mars Rover photos page.
///
/// Loads the rover manifest first (max Sol / max date / cameras) and
/// defaults the query to the manifest's newest date, so the first thing
/// the user sees is real photos — not a date that has none. Photos can be
/// browsed by Earth date or by Sol, optionally filtered by camera.
///
/// When the upstream Mars Photos API is down (it has returned HTTP 404
/// "No such app" for every request since at least 2026-09-29), the
/// manifest load fails and the page shows the honest service-unavailable
/// error with a retry button. A date/Sol with no photos shows the empty
/// state instead — never a fake photo.
class MarsPage extends StatefulWidget {
  const MarsPage({
    super.key,
    this.repository,
    this.savedRepository,
    this.initialRover,
  });

  /// Repository override, used by tests to avoid the live API.
  final MarsRepository? repository;

  /// Saved-items repository, passed to the photo detail page so its
  /// heart button shares storage with the Saved tab.
  final SavedRepository? savedRepository;

  /// Rover to load first; defaults to Curiosity. Used by tests.
  final MarsRover? initialRover;

  @override
  State<MarsPage> createState() => _MarsPageState();
}

class _MarsPageState extends State<MarsPage> {
  late final MarsRepository _repository;
  late MarsRover _rover;
  RoverManifest? _manifest;
  bool _manifestLoading = true;
  String? _manifestError;

  _MarsQueryMode _mode = _MarsQueryMode.earthDate;
  late DateTime _selectedDate;
  late final TextEditingController _solController;
  String? _camera;
  String? _inputError;

  Future<List<MarsPhoto>>? _photosFuture;
  String? _photosError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MarsRepository();
    _rover = widget.initialRover ?? MarsRover.curiosity;
    _selectedDate = DateTime.now();
    _solController = TextEditingController();
    _loadManifest();
  }

  @override
  void dispose() {
    _solController.dispose();
    if (widget.repository == null) _repository.close();
    super.dispose();
  }

  Future<void> _loadManifest() async {
    setState(() {
      _manifestLoading = true;
      _manifestError = null;
      _manifest = null;
      _photosFuture = null;
    });
    try {
      final manifest = await _repository.fetchManifest(_rover);
      if (!mounted) return;
      setState(() {
        _manifest = manifest;
        _manifestLoading = false;
        _selectedDate = manifest.maxDate;
        _solController.text = '${manifest.maxSol}';
        _camera = null;
      });
      _loadPhotos();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _manifestLoading = false;
        _manifestError = e.message;
      });
    }
  }

  void _loadPhotos() {
    if (_manifest == null) return;
    if (_mode == _MarsQueryMode.sol) {
      final sol = int.tryParse(_solController.text.trim());
      if (sol == null || sol < 0 || sol > _manifest!.maxSol) {
        setState(() {
          _inputError = 'Enter a Sol between 0 and ${_manifest!.maxSol}.';
          _photosFuture = null;
        });
        return;
      }
      setState(() {
        _inputError = null;
        _photosError = null;
        // The error is captured in _photosError and the future completes
        // normally with an empty list — never rethrow here, or the error
        // can fire before the FutureBuilder subscribes and surface as an
        // unhandled async error.
        _photosFuture = _repository
            .fetchPhotos(rover: _rover, sol: sol, camera: _camera)
            .catchError((Object error) {
              if (error is ApiException) {
                _photosError = error.message;
              } else {
                _photosError = 'Could not load the photos. Please try again.';
              }
              // Rebuild so the error view (which reads _photosError at
              // build time) is shown — the FutureBuilder alone would only
              // rebuild its own subtree with the stale value, and the
              // page would show the empty state instead of the error.
              // Same fix as the NEO page (Day 4).
              if (mounted) setState(() {});
              return <MarsPhoto>[];
            });
      });
      return;
    }
    setState(() {
      _inputError = null;
      _photosError = null;
      _photosFuture = _repository
          .fetchPhotos(rover: _rover, earthDate: _selectedDate, camera: _camera)
          .catchError((Object error) {
            if (error is ApiException) {
              _photosError = error.message;
            } else {
              _photosError = 'Could not load the photos. Please try again.';
            }
            // Rebuild so the error view (which reads _photosError at
            // build time) is shown — the FutureBuilder alone would only
            // rebuild its own subtree with the stale value, and the
            // page would show the empty state instead of the error.
            // Same fix as the NEO page (Day 4).
            if (mounted) setState(() {});
            return <MarsPhoto>[];
          });
    });
  }

  void _onRoverChanged(MarsRover? rover) {
    if (rover == null || rover == _rover) return;
    setState(() => _rover = rover);
    _loadManifest();
  }

  Future<void> _pickDate() async {
    final manifest = _manifest;
    if (manifest == null) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: manifest.landingDate,
      lastDate: manifest.maxDate,
      helpText: 'Choose an Earth date',
    );
    if (picked != null &&
        (picked.year != _selectedDate.year ||
            picked.month != _selectedDate.month ||
            picked.day != _selectedDate.day)) {
      setState(() => _selectedDate = picked);
      _loadPhotos();
    }
  }

  void _openDetail(MarsPhoto photo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarsPhotoDetailPage(
          photo: photo,
          savedRepository: widget.savedRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mars Rover')),
      body: _manifestLoading
          ? const LoadingView(message: 'Loading rover info…')
          : _manifestError != null
          ? ErrorView(message: _manifestError!, onRetry: _loadManifest)
          : _manifest == null
          ? ErrorView(
              message: 'Could not load the rover info.',
              onRetry: _loadManifest,
            )
          : Column(
              children: [
                _ControlsCard(
                  rover: _rover,
                  onRoverChanged: _onRoverChanged,
                  mode: _mode,
                  onModeChanged: (mode) {
                    setState(() => _mode = mode);
                  },
                  selectedDate: _selectedDate,
                  onPickDate: _pickDate,
                  solController: _solController,
                  maxSol: _manifest!.maxSol,
                  camera: _camera,
                  cameras: _rover.cameras,
                  onCameraChanged: (camera) {
                    setState(() => _camera = camera);
                  },
                  onSearch: _loadPhotos,
                ),
                if (_inputError != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(
                      _inputError!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.negative,
                      ),
                    ),
                  ),
                Expanded(
                  child: _PhotosArea(
                    future: _photosFuture,
                    photosError: _photosError,
                    onRetry: _loadPhotos,
                    onOpenDetail: _openDetail,
                  ),
                ),
              ],
            ),
    );
  }
}

class _ControlsCard extends StatelessWidget {
  const _ControlsCard({
    required this.rover,
    required this.onRoverChanged,
    required this.mode,
    required this.onModeChanged,
    required this.selectedDate,
    required this.onPickDate,
    required this.solController,
    required this.maxSol,
    required this.camera,
    required this.cameras,
    required this.onCameraChanged,
    required this.onSearch,
  });

  final MarsRover rover;
  final ValueChanged<MarsRover?> onRoverChanged;
  final _MarsQueryMode mode;
  final ValueChanged<_MarsQueryMode> onModeChanged;
  final DateTime selectedDate;
  final VoidCallback onPickDate;
  final TextEditingController solController;
  final int maxSol;
  final String? camera;
  final List<String> cameras;
  final ValueChanged<String?> onCameraChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<MarsRover>(
                // The field keeps its own selection state; the key
                // recreates it whenever the parent changes the rover,
                // so the displayed value never goes stale.
                key: ValueKey('rover-${rover.name}'),
                initialValue: rover,
                decoration: const InputDecoration(labelText: 'Rover'),
                items: MarsRover.values
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.displayName),
                      ),
                    )
                    .toList(),
                onChanged: onRoverChanged,
              ),
              const SizedBox(height: 12),
              SegmentedButton<_MarsQueryMode>(
                segments: const [
                  ButtonSegment(
                    value: _MarsQueryMode.earthDate,
                    label: Text('Earth date'),
                    icon: Icon(Icons.calendar_month_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: _MarsQueryMode.sol,
                    label: Text('Sol'),
                    icon: Icon(Icons.tag, size: 18),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (selection) {
                  onModeChanged(selection.first);
                },
              ),
              const SizedBox(height: 12),
              if (mode == _MarsQueryMode.earthDate)
                OutlinedButton.icon(
                  onPressed: onPickDate,
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text(
                    'Earth date: ${AppConfig.formatDate(selectedDate)}',
                    semanticsLabel:
                        'Earth date ${AppConfig.formatDate(selectedDate)}. '
                        'Tap to change date.',
                  ),
                )
              else
                TextField(
                  controller: solController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Sol (0 – $maxSol)',
                    hintText: 'e.g. 1000',
                  ),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: ValueKey('camera-${camera ?? 'all'}'),
                initialValue: camera,
                decoration: const InputDecoration(labelText: 'Camera'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All cameras'),
                  ),
                  ...cameras.map(
                    (c) => DropdownMenuItem<String?>(value: c, child: Text(c)),
                  ),
                ],
                onChanged: onCameraChanged,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onSearch,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Load photos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotosArea extends StatelessWidget {
  const _PhotosArea({
    required this.future,
    required this.photosError,
    required this.onRetry,
    required this.onOpenDetail,
  });

  final Future<List<MarsPhoto>>? future;
  final String? photosError;
  final VoidCallback onRetry;
  final void Function(MarsPhoto photo) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photosFuture = future;
    if (photosFuture == null) {
      return const LoadingView(message: 'Loading photos…');
    }
    return FutureBuilder<List<MarsPhoto>>(
      future: photosFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading photos…');
        }
        // Errors are captured in photosError by _loadPhotos (the future
        // itself always completes normally) — check it before the data.
        if (photosError != null) {
          return SingleChildScrollView(
            child: ErrorView(message: photosError!, onRetry: onRetry),
          );
        }
        final photos = snapshot.data ?? [];
        if (photos.isEmpty) {
          return SingleChildScrollView(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.landscape_outlined,
                      size: 40,
                      color: AppTheme.mutedText,
                      semanticLabel: 'No photos',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Is date par koi photo nahi mili',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Try another date, Sol, or camera.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1,
          ),
          itemCount: photos.length,
          itemBuilder: (context, index) {
            final photo = photos[index];
            return MarsPhotoCard(
              photo: photo,
              onTap: () => onOpenDetail(photo),
            );
          },
        );
      },
    );
  }
}
