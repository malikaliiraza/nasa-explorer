import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../data/repositories/neo_repository.dart';
import '../../domain/entities/near_earth_object.dart';
import '../widgets/neo_card.dart';
import 'neo_detail_page.dart';

/// Asteroids (Near Earth Objects) page.
///
/// Loads the NeoWs feed for a date range — today to today + 7 days by
/// default. NASA's feed accepts at most a 7-day range (HTTP 400 for
/// longer ranges, verified live 2026-11-26), so the date pickers and
/// the repository both enforce that limit. Objects are grouped by
/// close-approach date, newest first within each day, with a red badge
/// for potentially hazardous asteroids and a green one otherwise.
class NeoPage extends StatefulWidget {
  const NeoPage({
    super.key,
    this.repository,
    this.initialStartDate,
    this.initialEndDate,
  });

  /// Repository override, used by tests to avoid the live API.
  final NeoRepository? repository;

  /// Range to load first; defaults to today..today + 7 days.
  /// Used by tests (including the range-validation test).
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;

  @override
  State<NeoPage> createState() => _NeoPageState();
}

class _NeoPageState extends State<NeoPage> {
  late final NeoRepository _repository;
  late DateTime _startDate;
  late DateTime _endDate;
  Future<List<NearEarthObject>>? _future;
  String? _errorMessage;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? NeoRepository();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    _startDate = widget.initialStartDate ?? todayDate;
    _endDate =
        widget.initialEndDate ??
        todayDate.add(const Duration(days: AppConfig.neoFeedMaxDays));
    _load();
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.close();
    super.dispose();
  }

  void _load() {
    if (!AppConfig.isNeoRangeValid(_startDate, _endDate)) {
      setState(() {
        _inputError =
            'Date range can be at most ${AppConfig.neoFeedMaxDays} days. '
            'Choose a shorter range.';
        _future = null;
        _errorMessage = null;
      });
      return;
    }
    setState(() {
      _inputError = null;
      _errorMessage = null;
      // On failure the future completes with an empty list and the
      // message is kept in _errorMessage — never rethrow here, or the
      // error can fire before the FutureBuilder subscribes and surface
      // as an unhandled async error. The setState rebuilds the page so
      // the error view (which reads _errorMessage at build time) is
      // shown — the FutureBuilder alone would only rebuild its own
      // subtree with the stale value.
      _future = _repository
          .fetchFeed(startDate: _startDate, endDate: _endDate)
          .catchError((Object error) {
            if (error is ApiException) {
              _errorMessage = error.message;
            } else {
              _errorMessage = 'Could not load the asteroids. Please try again.';
            }
            if (mounted) setState(() {});
            return <NearEarthObject>[];
          });
    });
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime.now().add(
        const Duration(days: AppConfig.neoFeedMaxDays),
      ),
      helpText: 'Choose a start date',
    );
    if (picked != null && picked != _startDate) {
      setState(() {
        _startDate = picked;
        // Keep the end inside the 7-day window when the start moves.
        final maxEnd = _startDate.add(
          const Duration(days: AppConfig.neoFeedMaxDays),
        );
        if (_endDate.isAfter(maxEnd)) _endDate = maxEnd;
        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
      });
      _load();
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: _startDate,
      lastDate: _startDate.add(const Duration(days: AppConfig.neoFeedMaxDays)),
      helpText: 'Choose an end date (max 7 days after start)',
    );
    if (picked != null && picked != _endDate) {
      setState(() => _endDate = picked);
      _load();
    }
  }

  void _openDetail(NearEarthObject neo) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => NeoDetailPage(neo: neo)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Asteroids')),
      body: Column(
        children: [
          _ControlsCard(
            startDate: _startDate,
            endDate: _endDate,
            onPickStartDate: _pickStartDate,
            onPickEndDate: _pickEndDate,
            onLoad: _load,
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
            child: _FeedArea(
              future: _future,
              errorMessage: _errorMessage,
              onRetry: _load,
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
    required this.startDate,
    required this.endDate,
    required this.onPickStartDate,
    required this.onPickEndDate,
    required this.onLoad,
  });

  final DateTime startDate;
  final DateTime endDate;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickEndDate;
  final VoidCallback onLoad;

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
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickStartDate,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        'From ${AppConfig.formatDate(startDate)}',
                        semanticsLabel:
                            'Start date ${AppConfig.formatDate(startDate)}. '
                            'Tap to change date.',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickEndDate,
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        'To ${AppConfig.formatDate(endDate)}',
                        semanticsLabel:
                            'End date ${AppConfig.formatDate(endDate)}. '
                            'Tap to change date.',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'NASA allows at most 7 days between the two dates.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: onLoad,
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Load asteroids'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedArea extends StatelessWidget {
  const _FeedArea({
    required this.future,
    required this.errorMessage,
    required this.onRetry,
    required this.onOpenDetail,
  });

  final Future<List<NearEarthObject>>? future;
  final String? errorMessage;
  final VoidCallback onRetry;
  final void Function(NearEarthObject neo) onOpenDetail;

  static final DateFormat _dayFormat = DateFormat('EEE, d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feedFuture = future;
    if (feedFuture == null) {
      // No query yet — happens only when the range is invalid.
      return const LoadingView(message: 'Choose a valid date range…');
    }
    return FutureBuilder<List<NearEarthObject>>(
      future: feedFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading asteroids…');
        }
        // Errors are captured in errorMessage by _load (the future
        // itself always completes normally) — check it before the data.
        if (errorMessage != null) {
          return SingleChildScrollView(
            child: ErrorView(message: errorMessage!, onRetry: onRetry),
          );
        }
        final objects = snapshot.data ?? [];
        if (objects.isEmpty) {
          return SingleChildScrollView(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.public_outlined,
                      size: 40,
                      color: AppTheme.mutedText,
                      semanticLabel: 'No asteroids',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Is range mein koi asteroid nahi mila',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Try another date range.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        // Group by close-approach day, days in ascending order.
        final byDay = <DateTime, List<NearEarthObject>>{};
        for (final neo in objects) {
          final day = DateTime(
            neo.closeApproachDate.year,
            neo.closeApproachDate.month,
            neo.closeApproachDate.day,
          );
          (byDay[day] ??= []).add(neo);
        }
        final days = byDay.keys.toList()..sort();
        final hazardousCount = objects
            .where((o) => o.isPotentiallyHazardous)
            .length;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: days.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${objects.length} asteroids in this range'
                  '${hazardousCount > 0 ? ' • $hazardousCount potentially hazardous' : ''}',
                  style: AppTheme.monoMeta.copyWith(fontSize: 13),
                ),
              );
            }
            final day = days[index - 1];
            final dayObjects = byDay[day]!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Text(
                    '${_dayFormat.format(day)} • ${dayObjects.length}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                ...dayObjects.map(
                  (neo) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: NeoCard(neo: neo, onTap: () => onOpenDetail(neo)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
