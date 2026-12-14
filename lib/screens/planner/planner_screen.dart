import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import 'planner_state.dart';
import 'shoot_card.dart';

List<String> _labels(PlannerKind kind) => kind == PlannerKind.shoot
    ? [
        'Клієнт',
        'Дата',
        'Час початку',
        'Локація',
        'Статус',
        'Команда',
        'Інвентар',
      ]
    : ['Категорія', 'Email', 'Примітки'];

List<String> _categories(PlannerKind kind) => kind == PlannerKind.shoot
    ? ['Заплановано', 'Підтверджено', 'Завершено']
    : ['Клієнт', 'Команда'];

int _categoryIndex(PlannerKind kind) => kind == PlannerKind.shoot ? 4 : 0;
String _newLabel(PlannerKind kind) =>
    kind == PlannerKind.shoot ? 'Нова зйомка' : 'Новий контакт';

Future<void> openPlannerEditor(
  BuildContext context,
  PlannerKind kind, {
  PlannerEntry? previous,
}) async {
  final planner = context.read<PlannerState>(); //✨✨✨
  await Navigator.of(context).push<PlannerEntry>(
    MaterialPageRoute(builder: (_) => _PlannerEditor(planner, kind, previous)),
  );
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.kind});
  final PlannerKind kind;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  String _query = '';
  String _category = '';
  bool _alphabetical = false;
  String? _deletingId;

  Future<void> _deleteFromList(PlannerState planner, PlannerEntry entry) async {
    if (_deletingId != null) return;
    setState(() => _deletingId = entry.id);
    try {
      if (!await _confirmPlannerDelete(context, entry) || !mounted) return;
      final deleted = await planner.remove(entry);
      if (!mounted || deleted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(planner.message ?? 'Не вдалося видалити запис.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  Widget _toolbar(PlannerState planner, PlannerKind kind) {
    final shoots = kind == PlannerKind.shoot;
    final title = Text(
      shoots ? 'Мої зйомки' : 'Клієнти та команда',
      style: Theme.of(context).textTheme.titleLarge,
    );
    final search = TextField(
      decoration: InputDecoration(
        hintText: shoots ? 'Пошук зйомок…' : 'Пошук контактів…',
        prefixIcon: const Icon(Icons.search, size: 18),
        prefixIconConstraints: const BoxConstraints(minWidth: 36),
      ),
      onChanged: (query) => setState(() => _query = query.trim().toLowerCase()),
    );
    final filters = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<String>(
          tooltip: shoots ? 'Фільтр за статусом' : 'Фільтр за категорією',
          initialValue: _category,
          icon: Icon(
            Icons.filter_list,
            color: _category.isEmpty ? AppTheme.muted : AppTheme.blue,
            size: 20,
          ),
          onSelected: (value) => setState(() => _category = value),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: '',
              child: Text(shoots ? 'Усі статуси' : 'Усі категорії'),
            ),
            for (final value in _categories(kind))
              PopupMenuItem(value: value, child: Text(value)),
          ],
        ),
        IconButton(
          tooltip: _alphabetical
              ? 'Сортування за назвою'
              : (shoots ? 'Сортування за датою' : 'Сортування за категорією'),
          onPressed: () => setState(() => _alphabetical = !_alphabetical),
          icon: const Icon(Icons.sort, size: 20),
        ),
      ],
    );
    final create = FilledButton.icon(
      onPressed: planner.loading || planner.busy
          ? null
          : () => openPlannerEditor(context, kind),
      icon: const Icon(Icons.add, size: 18),
      label: Text(shoots ? 'Додати зйомку' : _newLabel(kind)),
    );
    return Material(
      color: const Color(0xFFFAFAFA),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.line)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 665) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [title, create],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: search),
                      const SizedBox(width: 4),
                      filters,
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                title,
                const SizedBox(width: 16),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 258),
                      child: search,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                filters,
                const SizedBox(width: 12),
                create,
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final shoots = kind == PlannerKind.shoot;
    return ColoredBox(
      color: AppTheme.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Consumer<PlannerState>(
            builder: (_, planner, _) => _toolbar(planner, kind),
          ),
          Expanded(
            child: Consumer<PlannerState>(
              builder: (context, planner, _) {
                if (planner.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = planner.entries(kind);
                if (!planner.success &&
                    planner.message != null &&
                    all.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(planner.message!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: planner.load,
                          child: const Text('Повторити'),
                        ),
                      ],
                    ),
                  );
                }
                final entries =
                    all.where((entry) {
                      final matchesCategory =
                          _category.isEmpty ||
                          entry.fields[_categoryIndex(kind)] == _category;
                      return matchesCategory &&
                          [
                            entry.title,
                            ...entry.fields,
                          ].join(' ').toLowerCase().contains(_query);
                    }).toList()..sort(
                      (a, b) => _alphabetical
                          ? a.title.toLowerCase().compareTo(
                              b.title.toLowerCase(),
                            )
                          : a.fields[shoots ? 1 : 0].compareTo(
                              b.fields[shoots ? 1 : 0],
                            ),
                    );
                if (entries.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        all.isEmpty
                            ? (shoots
                                  ? 'Фотосесій ще немає.'
                                  : 'Контактів ще немає.')
                            : 'Записів за цим фільтром не знайдено.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    void open() => openPlannerDetails(context, planner, entry);
                    if (shoots) {
                      final enabled = _deletingId == null && !planner.busy;
                      return ShootCard(
                        entry: entry,
                        onOpen: open,
                        onEdit: enabled
                            ? () => openPlannerEditor(
                                context,
                                kind,
                                previous: entry,
                              )
                            : null,
                        onDelete: enabled
                            ? () => _deleteFromList(planner, entry)
                            : null,
                        showActions: true,
                      );
                    }
                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppTheme.line),
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.person_outline,
                          color: AppTheme.blue,
                        ),
                        title: Text(entry.title),
                        subtitle: Text(
                          '${entry.fields[0]} · ${entry.fields[1]}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: open,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> openPlannerDetails(
  BuildContext context,
  PlannerState planner,
  PlannerEntry entry,
) => Navigator.of(context).push<void>(
  MaterialPageRoute(builder: (_) => _PlannerDetails(planner, entry)),
);

Future<bool> _confirmPlannerDelete(
  BuildContext context,
  PlannerEntry entry,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          entry.kind == PlannerKind.shoot
              ? 'Видалити фотосесію?'
              : 'Видалити запис?',
        ),
        content: Text(entry.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Видалити'),
          ),
        ],
      ),
    ) ??
    false;

class _PlannerDetails extends StatefulWidget {
  const _PlannerDetails(this.planner, this.entry);
  final PlannerState planner;
  final PlannerEntry entry;

  @override
  State<_PlannerDetails> createState() => _PlannerDetailsState();
}

class _PlannerDetailsState extends State<_PlannerDetails> {
  late PlannerEntry _entry = widget.entry;
  bool _acting = false;

  Future<void> _edit() async {
    setState(() => _acting = true);
    try {
      final updated = await Navigator.of(context).push<PlannerEntry>(
        MaterialPageRoute(
          builder: (_) => _PlannerEditor(widget.planner, _entry.kind, _entry),
        ),
      );
      if (!mounted || updated == null) return;
      setState(() => _entry = updated);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _delete() async {
    setState(() => _acting = true);
    final confirmed = await _confirmPlannerDelete(context, _entry);
    if (!mounted) return;
    if (confirmed) {
      final deleted = await widget.planner.remove(_entry);
      if (!mounted) return;
      if (deleted) {
        Navigator.pop(context);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.planner.message ?? 'Не вдалося видалити запис.'),
        ),
      );
      setState(() => _acting = false);
    } else {
      setState(() => _acting = false);
    }
  }

  Widget _shootDetails(BuildContext context) {
    final theme = Theme.of(context);
    final fields = _entry.fields;
    final date = DateTime.tryParse(fields[1]);
    final dateLabel = date == null
        ? fields[1]
        : '${date.day.toString().padLeft(2, '0')}.'
              '${date.month.toString().padLeft(2, '0')}.${date.year}';
    final (statusIcon, statusColor, statusBackground) = switch (fields[4]) {
      'Підтверджено' => (
        Icons.check_circle_outline,
        const Color(0xFF146344),
        const Color(0xFFE2F4E9),
      ),
      'Завершено' => (
        Icons.task_alt,
        const Color(0xFF46516A),
        const Color(0xFFE8EDF6),
      ),
      _ => (Icons.schedule, const Color(0xFF785019), const Color(0xFFFFEFCF)),
    };
    final information = _ShootSection(
      title: 'Деталі зйомки',
      icon: Icons.info_outline,
      children: [
        _ShootDetailValue(
          icon: Icons.person_outline,
          label: 'Клієнт',
          value: fields[0],
        ),
        _ShootDetailValue(
          icon: Icons.location_on_outlined,
          label: 'Локація',
          value: fields[3],
        ),
      ],
    );
    final resources = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShootSection(
          title: 'Команда',
          icon: Icons.groups_outlined,
          children: [
            _ShootDetailTags(
              value: fields[5],
              emptyLabel: 'Учасників ще не додано',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _ShootSection(
          title: 'Інвентар',
          icon: Icons.category_outlined,
          children: [
            _ShootDetailTags(
              value: fields[6],
              emptyLabel: 'Техніку та реквізит ще не додано',
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Фотосесія'),
        backgroundColor: const Color(0xFFF5F7FA),
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD5E5F6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.camera_alt_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        Chip(
                          avatar: Icon(
                            statusIcon,
                            size: 18,
                            color: statusColor,
                          ),
                          label: Text(fields[4]),
                          labelStyle: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                          backgroundColor: statusBackground,
                          side: BorderSide.none,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(_entry.title, style: theme.textTheme.headlineLarge),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 24,
                      runSpacing: 12,
                      children: [
                        _ShootDetailValue(
                          icon: Icons.calendar_today_outlined,
                          label: 'Дата',
                          value: dateLabel,
                        ),
                        _ShootDetailValue(
                          icon: Icons.schedule,
                          label: 'Час початку',
                          value: fields[2],
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _acting ? null : _edit,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Редагувати'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _acting ? null : _delete,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Видалити'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            side: const BorderSide(color: Color(0xFFE0B7B4)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 660) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        information,
                        const SizedBox(height: 16),
                        resources,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: information),
                      const SizedBox(width: 20),
                      Expanded(flex: 2, child: resources),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_entry.kind == PlannerKind.shoot) return _shootDetails(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Контакт')),
      body: _PageContent(
        children: [
          Text(_entry.title, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 16),
          for (final (index, label) in _labels(_entry.kind).indexed)
            ListTile(
              title: Text(label),
              subtitle: Text(
                _entry.fields[index].isEmpty ? '—' : _entry.fields[index],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _acting ? null : _edit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Редагувати'),
              ),
              OutlinedButton.icon(
                onPressed: _acting ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Видалити'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShootDetailValue extends StatelessWidget {
  const _ShootDetailValue({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 19, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value.trim().isEmpty ? '—' : value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShootDetailTags extends StatelessWidget {
  const _ShootDetailTags({required this.value, required this.emptyLabel});
  final String value;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final tags = value
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty);
    if (tags.isEmpty) {
      return Text(
        emptyLabel,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 14,
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final tag in tags)
          Chip(
            label: Text(tag, maxLines: 2, overflow: TextOverflow.ellipsis),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFDCE3EB)),
          ),
      ],
    );
  }
}

class _PlannerEditor extends StatefulWidget {
  const _PlannerEditor(this.planner, this.kind, this.previous);
  final PlannerState planner;
  final PlannerKind kind;
  final PlannerEntry? previous;

  @override
  State<_PlannerEditor> createState() => _PlannerEditorState();
}

class _PlannerEditorState extends State<_PlannerEditor> {
  // ✨✨✨
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.previous?.title);
  late final _fields = [
    for (final (index, _) in _labels(widget.kind).indexed)
      TextEditingController(
        text: widget.kind == PlannerKind.shoot && index >= 5
            ? null
            : widget.previous?.fields[index],
      ),
  ];
  late String _category =
      widget.previous?.fields[_categoryIndex(widget.kind)] ??
      _categories(widget.kind).first;

  @override
  void dispose() {
    _title.dispose();
    for (final controller in _fields) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _saving = false;
  String? _saveError;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final entry = PlannerEntry(widget.kind, _title.text.trim(), [
      for (final (index, controller) in _fields.indexed)
        index == _categoryIndex(widget.kind)
            ? _category
            : widget.kind == PlannerKind.shoot && index >= 5
            ? _withDraft(
                index == 5 ? _team : _inventory,
                controller.text,
              ).join(', ')
            : controller.text.trim(),
    ]);
    final saved = await widget.planner.save(entry, previous: widget.previous);
    if (!mounted) return;
    if (saved != null) {
      Navigator.pop(context, saved);
    } else {
      setState(() {
        _saving = false;
        _saveError = widget.planner.message ?? 'Не вдалося зберегти запис.';
      });
    }
  }

  List<Widget> _saveFeedback() => [
    if (_saving) const LinearProgressIndicator(),
    if (_saveError case final error?)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ),
  ];

  String? _validateField(int index, String? input) {
    final value = input?.trim() ?? '';
    if (widget.kind == PlannerKind.contact) {
      return index == 1 &&
              value.isNotEmpty &&
              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
          ? 'Вкажіть коректний email'
          : null;
    }
    if (index <= 3 && value.isEmpty) return 'Заповніть поле';
    if (index == 1) {
      final date = DateTime.tryParse(value);
      if (date == null || date.toIso8601String().split('T').first != value) {
        return 'Вкажіть дату у форматі РРРР-ММ-ДД';
      }
    }
    if (index == 2 && !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) {
      return 'Вкажіть час у форматі ГГ:ХХ';
    }
    return null;
  }

  List<String> _initialTags(int index) => (widget.previous?.fields[index] ?? '')
      .split(',')
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toList();

  late final _team = _initialTags(5);
  late final _inventory = _initialTags(6);

  List<String> _withDraft(List<String> tags, String draft) {
    return {
      ...tags,
      ...draft
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty),
    }.toList();
  }

  Future<void> _pickDate() async {
    final first = DateTime(1900);
    final last = DateTime(2200, 12, 31);
    final current = DateTime.tryParse(_fields[1].text.trim());
    final selected = await showDatePicker(
      context: context,
      initialDate:
          current != null && !current.isBefore(first) && !current.isAfter(last)
          ? current
          : DateTime.now(),
      firstDate: first,
      lastDate: last,
    );
    if (mounted && selected != null) {
      _fields[1].text = selected.toIso8601String().split('T').first;
    }
  }

  Future<void> _pickTime() async {
    final parts = _fields[2].text.trim().split(':');
    final hour = int.tryParse(parts.first);
    final minute = parts.length == 2 ? int.tryParse(parts.last) : null;
    final selected = await showTimePicker(
      context: context,
      initialTime:
          hour != null &&
              hour >= 0 &&
              hour < 24 &&
              minute != null &&
              minute >= 0 &&
              minute < 60
          ? TimeOfDay(hour: hour, minute: minute)
          : TimeOfDay.now(),
    );
    if (mounted && selected != null) {
      final hour = selected.hour.toString().padLeft(2, '0');
      final minute = selected.minute.toString().padLeft(2, '0');
      _fields[2].text = '$hour:$minute';
    }
  }

  Widget _shootField(
    int index,
    String label,
    String hint, {
    IconData? icon,
    Widget? suffix,
  }) => _ShootInput(
    label: label,
    child: TextFormField(
      controller: _fields[index],
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon, size: 18),
        suffixIcon: suffix,
      ),
      validator: (value) => _validateField(index, value),
    ),
  );

  Widget _tags(int index, List<String> tags, String hint) {
    final controller = _fields[index];
    void addTag() {
      final updated = _withDraft(tags, controller.text);
      setState(() {
        tags
          ..clear()
          ..addAll(updated);
        controller.clear();
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(hintText: hint),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => addTag(),
              ),
            ),
            const SizedBox(width: 8),
            if (index == 5)
              IconButton.outlined(
                onPressed: addTag,
                icon: const Icon(Icons.add, size: 17),
                tooltip: 'Додати учасника',
                style: IconButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFCCCCCC)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              )
            else
              OutlinedButton(onPressed: addTag, child: const Text('Додати')),
          ],
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final tag in tags)
                InputChip(
                  label: Text(tag),
                  avatar: Icon(
                    index == 5
                        ? Icons.person_outline
                        : Icons.inventory_2_outlined,
                    size: 15,
                  ),
                  backgroundColor: Colors.white,
                  deleteIconColor: const Color(0xFFD22530),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  side: const BorderSide(color: AppTheme.line),
                  onDeleted: () => setState(() => tags.remove(tag)),
                  deleteButtonTooltipMessage: 'Видалити $tag',
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildShootEditor() {
    final theme = Theme.of(context);
    final title = widget.previous == null
        ? 'Створення фотосесії'
        : 'Редагування фотосесії';
    final dateField = _shootField(
      1,
      'Дата',
      'РРРР-ММ-ДД',
      suffix: IconButton(
        tooltip: 'Вибрати дату',
        onPressed: _pickDate,
        icon: const Icon(Icons.calendar_today_outlined, size: 18),
      ),
    );
    final timeField = _shootField(
      2,
      'Час початку',
      'ГГ:ХХ',
      suffix: IconButton(
        tooltip: 'Вибрати час',
        onPressed: _pickTime,
        icon: const Icon(Icons.schedule, size: 18),
      ),
    );
    final main = _ShootSection(
      title: 'Основна інформація',
      icon: Icons.info_outline,
      children: [
        _ShootInput(
          label: 'Назва зйомки *',
          child: TextFormField(
            controller: _title,
            decoration: const InputDecoration(
              hintText: 'Напр. Студійна портретна зйомка',
            ),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Заповніть поле' : null,
          ),
        ),
        _shootField(0, 'Клієнт', 'Ім’я або назва', icon: Icons.person_outline),
        _ShootInput(
          label: 'Статус',
          child: DropdownButtonFormField<String>(
            initialValue: _category,
            isExpanded: true,
            items: [
              for (final status in _categories(PlannerKind.shoot))
                DropdownMenuItem(value: status, child: Text(status)),
            ],
            onChanged: (status) {
              if (status != null) _category = status;
            },
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 315) {
              return Column(
                children: [dateField, const SizedBox(height: 14), timeField],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: dateField),
                const SizedBox(width: 14),
                Expanded(child: timeField),
              ],
            );
          },
        ),
        _shootField(
          3,
          'Локація (студія або адреса)',
          'Введіть локацію',
          icon: Icons.location_on_outlined,
        ),
      ],
    );
    final extras = Column(
      children: [
        _ShootSection(
          title: 'Команда (підрядники)',
          icon: Icons.groups_outlined,
          children: [_tags(5, _team, 'Додати члена команди…')],
        ),
        const SizedBox(height: 20),
        _ShootSection(
          title: 'Організація та інвентар',
          icon: Icons.category_outlined,
          children: [_tags(6, _inventory, 'Додати техніку чи реквізит…')],
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.canvas,
        toolbarHeight: 68,
        shape: const Border(bottom: BorderSide(color: AppTheme.line)),
        title: Text(title, style: theme.textTheme.titleLarge),
        actions: [
          if (MediaQuery.sizeOf(context).width >= 630)
            OutlinedButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Зберегти'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Form(
        key: _form,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: ListView(
              padding: const EdgeInsets.all(32),
              children: [
                ..._saveFeedback(),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 740) {
                      return Column(
                        children: [main, const SizedBox(height: 20), extras],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: main),
                        const SizedBox(width: 32),
                        Expanded(child: extras),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    if (kind == PlannerKind.shoot) return _buildShootEditor();
    final title = widget.previous == null
        ? _newLabel(kind)
        : 'Редагування контакту';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _form,
        child: _PageContent(
          children: [
            ..._saveFeedback(),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Назва або ім’я'),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Заповніть поле' : null,
            ),
            for (final (index, label) in _labels(kind).indexed)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: index == _categoryIndex(kind)
                    ? DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: InputDecoration(labelText: label),
                        items: [
                          for (final item in _categories(kind))
                            DropdownMenuItem(value: item, child: Text(item)),
                        ],
                        onChanged: (value) => _category = value!,
                      )
                    : TextFormField(
                        controller: _fields[index],
                        decoration: InputDecoration(labelText: label),
                        validator: (value) => _validateField(index, value),
                      ),
              ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: const Text('Зберегти'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShootInput extends StatelessWidget {
  const _ShootInput({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

class _ShootSection extends StatelessWidget {
  const _ShootSection({
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFFAFAFA),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE3E3E3)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFE3E3E3)),
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: 14),
            child,
          ],
        ],
      ),
    ),
  );
}

class _PageContent extends StatelessWidget {
  const _PageContent({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: ListView(padding: const EdgeInsets.all(28), children: children),
    ),
  );
}
