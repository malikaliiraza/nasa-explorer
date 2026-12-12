import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/network_image.dart';
import '../../../mars/presentation/pages/mars_photo_detail_page.dart';
import '../../data/saved_repository.dart';
import '../../domain/entities/saved_item.dart';
import 'saved_apod_detail_page.dart';

/// Saved favourites page: APOD entries and Mars photos saved on this
/// device, newest first. Tap an item to open it again; the delete
/// button removes it. Items are stored in SharedPreferences, so they
/// survive app restarts.
///
/// The page reloads whenever [refreshToken] changes — the home shell
/// bumps it each time the Saved tab is opened, because the page stays
/// alive in the IndexedStack while the user saves items elsewhere.
class SavedPage extends StatefulWidget {
  const SavedPage({super.key, this.repository, this.refreshToken = 0});

  /// Repository override, used by tests. Defaults to a real repository.
  final SavedRepository? repository;

  /// Bumped by the home shell whenever the Saved tab is opened.
  final int refreshToken;

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  late final SavedRepository _repository;
  Future<List<SavedItem>>? _future;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SavedRepository();
    _load();
  }

  @override
  void didUpdateWidget(SavedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  void _load() {
    setState(() {
      _future = _repository.load();
    });
  }

  Future<void> _remove(SavedItem item) async {
    await _repository.remove(item.id);
    if (!mounted) return;
    _load();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Removed from favourites.')));
  }

  void _open(SavedItem item) {
    if (item.kind == SavedItemKind.apod) {
      final apod = item.apod;
      if (apod == null) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SavedApodDetailPage(apod: apod)),
      );
    } else {
      final photo = item.marsPhoto;
      if (photo == null) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MarsPhotoDetailPage(photo: photo)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: FutureBuilder<List<SavedItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Loading saved items…');
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.bookmark_outline,
                      size: 40,
                      color: AppTheme.mutedText,
                      semanticLabel: 'No saved items',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Abhi kuch save nahi kiya',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap the heart on a picture or a Mars photo to save '
                      'it here.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SavedItemCard(
                  item: item,
                  onTap: () => _open(item),
                  onRemove: () => _remove(item),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SavedItemCard extends StatelessWidget {
  const _SavedItemCard({
    required this.item,
    required this.onTap,
    required this.onRemove,
  });

  final SavedItem item;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = item.imageUrl;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl != null && imageUrl.isNotEmpty)
              SizedBox(
                width: 96,
                height: 96,
                child: NasaNetworkImage(
                  imageUrl: imageUrl,
                  semanticLabel: item.title,
                ),
              )
            else
              const SizedBox(
                width: 96,
                height: 96,
                child: ColoredBox(
                  color: AppTheme.surface,
                  child: Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.kind == SavedItemKind.apod ? 'APOD' : 'Mars photo'} • ${item.subtitle}',
                      style: AppTheme.monoMeta,
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Remove ${item.title} from favourites',
              onPressed: onRemove,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ],
        ),
      ),
    );
  }
}
