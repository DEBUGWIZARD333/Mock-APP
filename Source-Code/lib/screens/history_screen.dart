import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/breakfast_entry.dart';
import '../services/breakfast_tracking_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({this.trackingService, super.key});

  final BreakfastTrackingService? trackingService;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final BreakfastTrackingService _trackingService =
      widget.trackingService ?? BreakfastTrackingService();
  final List<BreakfastEntry> _entries = [];
  BreakfastEntryCursor? _cursor;
  bool _isLoading = false;
  bool _hasMore = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final page = await _trackingService.getHistoryPage(after: _cursor);
      if (!mounted) {
        return;
      }
      setState(() {
        _entries.addAll(page.entries);
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null;
      });
    } on BreakfastTrackingException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Breakfast history')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: _entries.isEmpty && _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (_errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.md),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _loadMore,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try again'),
                        ),
                      ),
                    ],
                    if (_entries.isEmpty &&
                        !_isLoading &&
                        _errorMessage == null)
                      AppCard(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              size: 40,
                              color: DesignColors.mutedInk,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'No breakfast entries yet.',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Completed breakfasts will appear here.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: DesignColors.mutedInk,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ..._entries.map((entry) => _buildEntryCard(context, entry)),
                    if (_isLoading && _entries.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (_hasMore && !_isLoading)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: OutlinedButton.icon(
                          onPressed: _loadMore,
                          icon: const Icon(Icons.expand_more_rounded),
                          label: const Text('Load older entries'),
                        ),
                      ),
                    if (!_hasMore && _entries.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(
                          'You are all caught up.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: DesignColors.mutedInk,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildEntryCard(BuildContext context, BreakfastEntry entry) {
    final date = entry.date;
    final time =
        TimeOfDay.fromDateTime(entry.completedAt.toLocal()).format(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: DesignColors.softGreen,
              child: Icon(Icons.check_rounded, color: DesignColors.green),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MaterialLocalizations.of(context).formatFullDate(date),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Completed at $time',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: DesignColors.mutedInk),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => context.push('/journal', extra: date),
              child: const Text('Details'),
            ),
          ],
        ),
      ),
    );
  }
}
