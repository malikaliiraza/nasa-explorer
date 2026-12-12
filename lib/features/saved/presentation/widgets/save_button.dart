import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/saved_repository.dart';
import '../../domain/entities/saved_item.dart';

/// Heart button that saves / unsaves one item.
///
/// Owns its saved state: it checks the repository on first build and
/// toggles on tap, with a SnackBar confirming the result. The caller
/// only supplies the item and (optionally) the repository — the same
/// button is used on the APOD page and on the Mars photo detail page.
class SaveButton extends StatefulWidget {
  const SaveButton({
    super.key,
    required this.item,
    this.repository,
    this.onChanged,
  });

  final SavedItem item;

  /// Repository override, used by tests. Defaults to a real repository.
  final SavedRepository? repository;

  /// Called after every toggle with the new saved state.
  final ValueChanged<bool>? onChanged;

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  late final SavedRepository _repository;
  bool _isSaved = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SavedRepository();
    _checkSaved();
  }

  Future<void> _checkSaved() async {
    // Storage can fail (e.g. unmocked in a widget test) — the page
    // must never break because of it; the button just starts unsaved.
    var saved = false;
    try {
      saved = await _repository.contains(widget.item.id);
    } catch (_) {
      saved = false;
    }
    if (!mounted) return;
    setState(() {
      _isSaved = saved;
      _checked = true;
    });
  }

  Future<void> _toggle() async {
    try {
      if (_isSaved) {
        await _repository.remove(widget.item.id);
      } else {
        await _repository.add(widget.item);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isSaved = !_isSaved);
    widget.onChanged?.call(_isSaved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isSaved ? 'Saved to favourites.' : 'Removed from favourites.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        _isSaved ? Icons.favorite : Icons.favorite_outline,
        semanticLabel: _isSaved ? 'Remove from favourites' : 'Save',
      ),
      color: _isSaved ? AppTheme.negative : null,
      tooltip: _isSaved ? 'Remove from favourites' : 'Save',
      onPressed: _checked ? _toggle : null,
      // 48dp touch target.
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    );
  }
}
