import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../models/journal_entry.dart';
import '../services/journal_service.dart';
import '../utilities/calendar_date.dart';
import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/private_storage_image.dart';
import '../widgets/status_message.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({this.initialDate, this.journalService, super.key});

  final DateTime? initialDate;
  final JournalService? journalService;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  late final JournalService _journalService =
      widget.journalService ?? JournalService();
  late DateTime? _filterDate = widget.initialDate;
  List<JournalEntry> _entries = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final entries = await _journalService.getEntries(date: _filterDate);
      if (mounted) {
        setState(() => _entries = entries);
      }
    } on JournalServiceException catch (error) {
      if (mounted) {
        setState(() {
          _entries = [];
          _errorMessage = error.message;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectFilterDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _filterDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (selected != null) {
      setState(() => _filterDate = CalendarDate.fromDateTime(selected));
      await _loadEntries();
    }
  }

  Future<void> _openEditor({JournalEntry? entry}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _JournalEditorDialog(
        entry: entry,
        initialDate: _filterDate,
        journalService: _journalService,
        onSave: ({
          required date,
          required name,
          required description,
          required photo,
          required removePhoto,
        }) =>
            _journalService.saveEntry(
          date: date,
          name: name,
          description: description,
          existing: entry,
          photo: photo,
          removePhoto: removePhoto,
        ),
      ),
    );
    if (saved == true) {
      await _loadEntries();
    }
  }

  Future<void> _deleteEntry(JournalEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete journal entry?'),
        content: const Text(
          'This removes the entry and its breakfast photo permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    try {
      await _journalService.deleteEntry(entry);
      await _loadEntries();
    } on JournalServiceException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Breakfast journal'),
        actions: [
          IconButton(
            onPressed: () => context.push('/tips'),
            tooltip: 'Healthy breakfast tips',
            icon: const Icon(Icons.lightbulb_outline_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add entry'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectFilterDate,
                        icon: const Icon(Icons.filter_list_rounded),
                        label: Text(
                          _filterDate == null
                              ? 'All dates'
                              : MaterialLocalizations.of(context)
                                  .formatMediumDate(_filterDate!),
                        ),
                      ),
                    ),
                    if (_filterDate != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      IconButton(
                        onPressed: () {
                          setState(() => _filterDate = null);
                          _loadEntries();
                        },
                        tooltip: 'Clear date filter',
                        icon: const Icon(Icons.clear_rounded),
                      ),
                    ],
                  ],
                ),
              ),
              if (_errorMessage case final message?)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: StatusMessage(message: message, isError: true),
                ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                        ? Center(
                            child: OutlinedButton.icon(
                              onPressed: _loadEntries,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Try again'),
                            ),
                          )
                        : _entries.isEmpty
                            ? _buildEmptyState(context)
                            : RefreshIndicator(
                                onRefresh: _loadEntries,
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  itemCount: _entries.length,
                                  itemBuilder: (context, index) =>
                                      _buildEntryCard(context, _entries[index]),
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xxxl),
        AppCard(
          child: Column(
            children: [
              const Icon(
                Icons.menu_book_outlined,
                size: 44,
                color: DesignColors.mutedInk,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _filterDate == null
                    ? 'Your breakfast notes will appear here.'
                    : 'No journal entries for this date.',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Save a breakfast name, a note, and an optional photo.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEntryCard(BuildContext context, JournalEntry entry) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => _openEditor(entry: entry),
                  tooltip: 'Edit entry',
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  onPressed: () => _deleteEntry(entry),
                  tooltip: 'Delete entry',
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Text(
              MaterialLocalizations.of(context).formatFullDate(entry.date),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (entry.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(entry.description),
            ],
            if (entry.imagePath case final imagePath?) ...[
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: PrivateStorageImage(
                  key: ValueKey(imagePath),
                  loadImage: () => _journalService.loadPhoto(imagePath),
                  height: 190,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

typedef _SaveJournalEntry = Future<JournalEntry> Function({
  required DateTime date,
  required String name,
  required String description,
  required XFile? photo,
  required bool removePhoto,
});

class _JournalEditorDialog extends StatefulWidget {
  const _JournalEditorDialog({
    required this.initialDate,
    required this.onSave,
    required this.journalService,
    this.entry,
  });

  final DateTime? initialDate;
  final JournalEntry? entry;
  final JournalService journalService;
  final _SaveJournalEntry onSave;

  @override
  State<_JournalEditorDialog> createState() => _JournalEditorDialogState();
}

class _JournalEditorDialogState extends State<_JournalEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController = TextEditingController(
    text: widget.entry?.name ?? '',
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.entry?.description ?? '');
  late DateTime _date = widget.entry?.date ??
      widget.initialDate ??
      CalendarDate.fromDateTime(DateTime.now());
  XFile? _photo;
  bool _removeExistingPhoto = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (photo != null && mounted) {
        setState(() {
          _photo = photo;
          _removeExistingPhoto = false;
        });
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () => _errorMessage =
              'We could not open your photo library. Check app permissions.',
        );
      }
    }
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (selected != null) {
      setState(() => _date = CalendarDate.fromDateTime(selected));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSave(
        date: _date,
        name: _nameController.text,
        description: _descriptionController.text,
        photo: _photo,
        removePhoto: _removeExistingPhoto,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on JournalServiceException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingImagePath = widget.entry?.imagePath;
    final localPhoto = _photo;

    return AlertDialog(
      title: Text(widget.entry == null ? 'New breakfast entry' : 'Edit entry'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMessage case final message?) ...[
                StatusMessage(message: message, isError: true),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                controller: _nameController,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Breakfast name',
                  hintText: 'For example, oatmeal with berries',
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  return name.isEmpty ? 'Enter a breakfast name.' : null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _descriptionController,
                maxLength: 2000,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  MaterialLocalizations.of(context).formatMediumDate(_date),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _choosePhoto,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  localPhoto == null ? 'Add a photo' : 'Change photo',
                ),
              ),
              if (localPhoto != null) ...[
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: Image.file(
                    File(localPhoto.path),
                    height: 130,
                    fit: BoxFit.cover,
                  ),
                ),
              ] else if (existingImagePath != null &&
                  !_removeExistingPhoto) ...[
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  child: PrivateStorageImage(
                    key: ValueKey(existingImagePath),
                    loadImage: () =>
                        widget.journalService.loadPhoto(existingImagePath),
                    height: 130,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              if (existingImagePath != null &&
                  localPhoto == null &&
                  !_removeExistingPhoto)
                TextButton.icon(
                  onPressed: () => setState(() => _removeExistingPhoto = true),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Remove photo'),
                ),
              if (_removeExistingPhoto)
                Text(
                  'The saved photo will be removed when you save this entry.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
