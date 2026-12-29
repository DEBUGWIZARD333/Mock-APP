import 'package:flutter/material.dart';

import '../models/notification_history_record.dart';
import '../services/notification_settings_service.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/status_message.dart';

class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({
    this.notificationSettingsService,
    super.key,
  });

  final NotificationSettingsService? notificationSettingsService;

  @override
  State<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  late final NotificationSettingsService _service =
      widget.notificationSettingsService ?? NotificationSettingsService();
  List<NotificationHistoryRecord> _records = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final records = await _service.getRecentHistory();
      if (mounted) {
        setState(() => _records = records);
      }
    } on NotificationSettingsException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _clearHistory() async {
    if (_records.isEmpty) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear notification history?'),
        content: const Text(
          'This permanently removes your notification history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear history'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await _service.clearHistory();
      if (mounted) {
        setState(() => _records = []);
      }
    } on NotificationSettingsException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification history'),
        actions: [
          IconButton(
            onPressed: _records.isEmpty ? null : _clearHistory,
            tooltip: 'Clear notification history',
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (_errorMessage case final message?) ...[
                      StatusMessage(message: message, isError: true),
                      const SizedBox(height: AppSpacing.md),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton(
                          onPressed: _loadHistory,
                          child: const Text('Try again'),
                        ),
                      ),
                    ],
                    if (_records.isEmpty && _errorMessage == null)
                      const AppCard(
                        child: Text(
                          'No notification history yet. Scheduled reminders '
                          'and unlocked streak achievements will appear here.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ..._records.map((record) => _buildRecord(context, record)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildRecord(BuildContext context, NotificationHistoryRecord record) {
    final isAchievement = record.type == 'achievement';
    final createdAt = record.createdAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: DesignColors.softGreen,
            child: Icon(
              isAchievement
                  ? Icons.emoji_events_outlined
                  : Icons.notifications_active_outlined,
              color: DesignColors.green,
            ),
          ),
          title: Text(record.title),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(record.body),
              if (createdAt != null)
                Text(
                  MaterialLocalizations.of(context).formatMediumDate(createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
