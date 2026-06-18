// hotel_search_bar.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:royalcontinent/utils/app_theme.dart';

/// HotelSearchBar — sticky search bar with debounce + suggestions dropdown.
class HotelSearchBar extends StatefulWidget {
  final String initialQuery;

  /// Fired when user presses enter or taps search icon.
  final ValueChanged<String> onSearch;

  /// Fired when user types; will be debounced from inside the widget.
  final ValueChanged<String>? onQueryChangedDebounced;

  /// Called after debounce when user types.
  /// Should return city suggestions.
  final Future<List<String>> Function(String query)? onGetSuggestions;

  /// Used by parent to provide latest searches to display when input is empty.
  final Future<List<String>> Function()? onGetLatest;

  final VoidCallback? onFilterTap;
  final VoidCallback? onSearchIconTap;

  final bool showFilters;
  final int activeFilterCount;
  final String hintText;

  const HotelSearchBar({
    super.key,
    this.initialQuery = '',
    required this.onSearch,
    this.onQueryChangedDebounced,
    this.onGetSuggestions,
    this.onGetLatest,
    this.onFilterTap,
    this.onSearchIconTap,
    this.showFilters = true,
    this.activeFilterCount = 0,
    this.hintText = 'Search destination…',
  });

  @override
  State<HotelSearchBar> createState() => _HotelSearchBarState();
}

class _HotelSearchBarState extends State<HotelSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  final Duration _debounceDuration = const Duration(milliseconds: 350);

  Timer? _debounceTimer;
  bool _focused = false;
  bool _hasText = false;

  bool _loading = false;
  bool _isFetchingLatest = false; // Separate loader for latest searches
  List<String> _suggestions = <String>[];
  List<String> _latest = <String>[];

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.initialQuery);
    _hasText = widget.initialQuery.trim().isNotEmpty;

    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() => _focused = _focusNode.hasFocus);
      if (_focusNode.hasFocus && !_hasText) {
        _loadLatestIfNeeded();
      }
    });

    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasText) {
        setState(() {
          _hasText = has;
        });
      }
      _onTyping();
    });

    if (!_hasText) {
      // Preload latest so dropdown is instant when user focuses.
      _loadLatestIfNeeded();
    }
  }

  @override
  void didUpdateWidget(covariant HotelSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery) {
      _controller.text = widget.initialQuery;
      _hasText = widget.initialQuery.trim().isNotEmpty;
      if (!_hasText) {
        _loadLatestIfNeeded();
      }
    }
  }

  Future<void> _loadLatestIfNeeded() async {
    if (widget.onGetLatest == null) return;
    if (!_focused) return;
    
    // Don't load if already loading
    if (_isFetchingLatest) return;

    setState(() => _isFetchingLatest = true);
    try {
      final items = await widget.onGetLatest!.call();
      if (!mounted) return;
      _latest = (items).whereType<String>().toList();
    } finally {
      if (mounted) setState(() => _isFetchingLatest = false);
    }
  }

  bool get _shouldShowLatest {
    // Requirement: don't show suggestions dropdown for this feature.
    return false;
  }




  void _onTyping() {
    final query = _controller.text.trim();

    // No dropdown suggestions UI in this screen (per requirement),
    // but we still debounce the query and notify parent.
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      widget.onQueryChangedDebounced?.call(query);
    });
  }

  @override
  void dispose() {

    _debounceTimer?.cancel();
    _controller.removeListener(_onTyping);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSubmit() {
    // Search icon and Enter key do nothing on home page.
    _focusNode.unfocus();
  }


  void _clearText() {
    // Cancel any pending debounce so the stale city never fires.
    _debounceTimer?.cancel();
    _debounceTimer = null;

    _controller.clear();
    setState(() {
      _suggestions = <String>[];
      _hasText = false;
    });

    // Immediately tell parent field is empty → fetch all hotels.
    widget.onQueryChangedDebounced?.call('');

    // Requirement: after tapping the X, keyboard should remain/appear again.
    // Request focus explicitly (clearing can sometimes cause the keyboard to dismiss).
    if (!_focusNode.hasFocus) {
      FocusScope.of(context).requestFocus(_focusNode);
    }

    // Keep dropdown / state consistent.
  }

  @override
  Widget build(BuildContext context) {
    final dropdownItems = _hasText ? _suggestions : _latest;
    final hasItems = dropdownItems.isNotEmpty;
    final isLoading = _hasText ? _loading : _isFetchingLatest;
    
    // Check if we should show the dropdown
    final shouldShowDropdown = _focused && 
        ((_hasText && (hasItems || isLoading)) || 
         (!_hasText && (hasItems || isLoading)));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _focused ? AppColors.primary.withOpacity(0.4) : AppColors.border,
              width: _focused ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _focused ? AppColors.primary.withOpacity(0.12) : Colors.black.withOpacity(0.05),
                blurRadius: _focused ? 12 : 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              if (widget.showFilters)
                GestureDetector(
                  onTap: widget.onFilterTap,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        margin: const EdgeInsets.only(left: 10, right: 10),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.tune_rounded, color: AppColors.primary, size: 20),
                      ),
                      if (widget.activeFilterCount > 0)
                        const Positioned(
                          right: 4,
                          top: 4,
                          child: CircleAvatar(
                            radius: 5,
                            backgroundColor: Colors.red,
                          ),
                        ),
                    ],
                  ),
                ),

              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textDark),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _onSubmit(),
                ),
              ),

              // Show loading indicator in search bar while typing
              if (_loading && _hasText)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                  ),
                ),

              if (_hasText && !_loading)
                GestureDetector(
                  onTap: _clearText,
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.close_rounded, size: 15, color: AppColors.textMuted),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: GestureDetector(
                  onTap: () {
                    // Search icon does nothing on home page.
                    _focusNode.unfocus();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Dropdown UI (latest searches) shown only when input is empty.
        // Suggestions dropdown intentionally not shown.
        if (widget.onGetLatest != null)
          if (_hasText)
            const SizedBox.shrink()
          else
            AnimatedSwitcher(


            duration: const Duration(milliseconds: 200),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return SizeTransition(
                sizeFactor: animation,
                axisAlignment: 0.0,
                child: child,
              );
            },
            child: _hasText
                ? _buildDropdown(
                    title: 'Suggestions',
                    items: dropdownItems,
                    showLoading: isLoading,
                  )
                : _buildDropdown(
                    title: 'Latest searches',
                    items: dropdownItems,
                    showLoading: isLoading,
                  ),
          ),
      ],
    );
  }

  Widget _buildDropdown({
    required String title,
    required List<String> items,
    required bool showLoading,
  }) {
    final hasItems = items.isNotEmpty;

    // Don't show anything if no items and not loading
    if (!hasItems && !showLoading) {
      return const SizedBox.shrink();
    }

    return Container(
      key: ValueKey<String>('dd_${_hasText ? 's' : 'l'}'),
      margin: const EdgeInsets.only(top: 8, left: 4, right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Dynamic height - shrinks to content
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
              GestureDetector(
                onTap: () {
                  _focusNode.unfocus();
                  setState(() {
                    _latest = [];
                  });
                },
                child: Icon(Icons.close_rounded, size: 16, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (showLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            )
          else if (!hasItems)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No results',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true, // Takes only needed height
              physics: const NeverScrollableScrollPhysics(), // Disable internal scrolling when content is small
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final city = items[i];
                return InkWell(
                  onTap: () {
                    _controller.text = city;
                    _controller.selection = TextSelection.fromPosition(
                      TextPosition(offset: _controller.text.length),
                    );
                    _focusNode.unfocus();
                    // Autocomplete only — no hotel fetch.
                    widget.onQueryChangedDebounced?.call(city);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                    child: Text(
                      city,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}