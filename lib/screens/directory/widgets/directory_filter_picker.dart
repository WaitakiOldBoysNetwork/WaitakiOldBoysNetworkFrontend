import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';

/// Result returned by [DirectoryNumericFilterDialog] so dismissing the dialog
/// preserves any existing active selection while explicit clearing resets it.
class NumericFilterResult {
  final bool cleared;
  final int? value;

  const NumericFilterResult({this.cleared = false, this.value});
}

class _QuickFilterRange {
  final String label;
  final int min;
  final int max;

  const _QuickFilterRange(this.label, this.min, this.max);
}

/// Searchable dialog with quick range shortcuts for long numeric directory
/// filters (Graduation Year and Age), avoiding 75+ item scrolling menus.
class DirectoryNumericFilterDialog extends StatefulWidget {
  final String title;
  final String searchHint;
  final String clearLabel;
  final List<int> items;
  final List<_QuickFilterRange> quickRanges;
  final String Function(int value) itemLabelBuilder;
  final int? currentValue;

  const DirectoryNumericFilterDialog._({
    required this.title,
    required this.searchHint,
    required this.clearLabel,
    required this.items,
    required this.quickRanges,
    required this.itemLabelBuilder,
    this.currentValue,
  });

  static Future<NumericFilterResult?> showGradYearPicker(
    BuildContext context, {
    int? currentValue,
  }) {
    final maxYear = DateTime.now().year + 4;
    const minYear = 1950;
    final years = List.generate(maxYear - minYear + 1, (i) => maxYear - i);
    final quickRanges = <_QuickFilterRange>[
      _QuickFilterRange('2020s', 2020, maxYear),
      const _QuickFilterRange('2010s', 2010, 2019),
      const _QuickFilterRange('2000s', 2000, 2009),
      const _QuickFilterRange('1990s', 1990, 1999),
      const _QuickFilterRange('1980s', 1980, 1989),
      const _QuickFilterRange('1970s', 1970, 1979),
      const _QuickFilterRange('1960s', 1960, 1969),
      const _QuickFilterRange('1950s', 1950, 1959),
    ];

    return showDialog<NumericFilterResult>(
      context: context,
      builder: (_) => DirectoryNumericFilterDialog._(
        title: 'Filter by Graduation Year',
        searchHint: 'Type a year (e.g. 1984)...',
        clearLabel: 'All Years',
        items: years,
        quickRanges: quickRanges,
        itemLabelBuilder: (y) => 'Class of $y',
        currentValue: currentValue,
      ),
    );
  }

  static Future<NumericFilterResult?> showAgePicker(
    BuildContext context, {
    int? currentValue,
  }) {
    final ages = List.generate(100 - 13 + 1, (i) => 13 + i);
    const quickRanges = <_QuickFilterRange>[
      _QuickFilterRange('13–19', 13, 19),
      _QuickFilterRange('20–29', 20, 29),
      _QuickFilterRange('30–39', 30, 39),
      _QuickFilterRange('40–49', 40, 49),
      _QuickFilterRange('50–59', 50, 59),
      _QuickFilterRange('60+', 60, 100),
    ];

    return showDialog<NumericFilterResult>(
      context: context,
      builder: (_) => DirectoryNumericFilterDialog._(
        title: 'Filter by Age',
        searchHint: 'Type an age (e.g. 60)...',
        clearLabel: 'All Ages',
        items: ages,
        quickRanges: quickRanges,
        itemLabelBuilder: (a) => '$a years old',
        currentValue: currentValue,
      ),
    );
  }

  @override
  State<DirectoryNumericFilterDialog> createState() =>
      _DirectoryNumericFilterDialogState();
}

class _DirectoryNumericFilterDialogState
    extends State<DirectoryNumericFilterDialog> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  _QuickFilterRange? _selectedRange;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<int> get _filteredItems {
    final query = _searchController.text.trim();
    return widget.items.where((value) {
      if (_selectedRange != null &&
          (value < _selectedRange!.min || value > _selectedRange!.max)) {
        return false;
      }
      if (query.isEmpty) return true;
      return value.toString().contains(query) ||
          widget.itemLabelBuilder(value).toLowerCase().contains(
                query.toLowerCase(),
              );
    }).toList();
  }

  void _submitSearch(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed != null && widget.items.contains(parsed)) {
      Navigator.of(context).pop(NumericFilterResult(value: parsed));
      return;
    }
    final matches = _filteredItems;
    if (matches.length == 1) {
      Navigator.of(context).pop(NumericFilterResult(value: matches.first));
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: screenWidth < 480 ? 14 : 24,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: AppFontSize.headline,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading(context),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                onSubmitted: _submitSearch,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  isDense: true,
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.quickRanges.map((range) {
                  final selected = _selectedRange?.label == range.label;
                  return ChoiceChip(
                    label: Text(range.label),
                    selected: selected,
                    visualDensity: VisualDensity.compact,
                    onSelected: (isSelected) {
                      setState(() {
                        _selectedRange = isSelected ? range : null;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          'No matching options.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: AppFontSize.callout,
                            color: AppColors.subtext(context),
                          ),
                        ),
                      )
                    : Scrollbar(
                        controller: _scrollController,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: _scrollController,
                          shrinkWrap: true,
                          itemCount: items.length,
                          itemBuilder: (ctx, index) {
                            final value = items[index];
                            final isSelected = value == widget.currentValue;
                            return ListTile(
                              dense: true,
                              selected: isSelected,
                              selectedTileColor: AppColors.brand(context)
                                  .withValues(alpha: 0.1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              title: Text(
                                widget.itemLabelBuilder(value),
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              trailing: isSelected
                                  ? Icon(
                                      Icons.check_circle,
                                      size: 18,
                                      color: AppColors.brand(context),
                                    )
                                  : null,
                              onTap: () => Navigator.of(context).pop(
                                NumericFilterResult(value: value),
                              ),
                            );
                          },
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(
                      const NumericFilterResult(cleared: true),
                    ),
                    child: Text(widget.clearLabel),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
