import '../../core/auth.dart';
import '../../core/request_state.dart';
import 'planner_entry.dart';
import 'planner_repository.dart';

export 'planner_entry.dart';

class PlannerState extends RequestState {
  PlannerState(this.repository);
  final PlannerRepository repository;
  List<PlannerEntry> _entries = [];
  bool loading = true;
  bool _disposed = false;

  Future<void> load() async {
    if (_disposed || busy) return;
    loading = true;
    await run(() async {
      _entries = await repository.load();
    });
    if (_disposed) return;
    loading = false;
    notifyListeners();
  }

  Iterable<PlannerEntry> entries(PlannerKind kind) =>
      _entries.where((entry) => entry.kind == kind);

  Future<PlannerEntry?> save(
    PlannerEntry entry, {
    PlannerEntry? previous,
  }) async {
    PlannerEntry? saved;
    await run(() async {
      saved = await repository.save(entry, previous: previous);
      final index = _entries.indexWhere(
        (item) => item.kind == entry.kind && item.id == saved!.id,
      );
      if (index < 0) {
        _entries.add(saved!);
      } else {
        _entries[index] = saved!;
      }
    });
    return saved;
  }

  Future<bool> remove(PlannerEntry entry) => run(() async {
    await repository.remove(entry);
    _entries.removeWhere(
      (item) => item.kind == entry.kind && item.id == entry.id,
    );
  });

  @override
  void dispose() {
    _disposed = true;
    repository.close();
    super.dispose();
  }
}

class MemoryPlannerRepository implements PlannerRepository {
  final _entries = [
    for (final (index, entry) in _samples.indexed) entry.withId('demo-$index'),
  ];
  static const _samples = [
    PlannerEntry(PlannerKind.shoot, 'Рекламна зйомка бренду', [
      'Studio North',
      '2026-12-04',
      '14:00',
      'Студія «Квадрат», Львів',
      'Підтверджено',
      'Марія Коваль',
      'Камера, софтбокс',
    ]),
    PlannerEntry(PlannerKind.shoot, 'Портретна зйомка', [
      'Ірина Мельник',
      '2026-12-10',
      '10:30',
      'Стрийський парк',
      'Заплановано',
      'Андрій Лев',
      'Камера, відбивач',
    ]),
    PlannerEntry(PlannerKind.contact, 'Studio North', [
      'Клієнт',
      'studio@example.com',
      'Брендова фотозйомка',
    ]),
    PlannerEntry(PlannerKind.contact, 'Марія Коваль', [
      'Команда',
      'maria@example.com',
      'Візажистка',
    ]),
    PlannerEntry(PlannerKind.contact, 'Андрій Лев', [
      'Команда',
      'andrii@example.com',
      'Асистент',
    ]),
  ];
  int _nextId = 0;

  @override
  Future<List<PlannerEntry>> load() async => List.of(_entries);

  @override
  Future<PlannerEntry> save(
    PlannerEntry entry, {
    PlannerEntry? previous,
  }) async {
    final saved = entry.withId(previous?.id ?? 'new-${_nextId++}');
    final index = _entries.indexWhere((item) => item.id == saved.id);
    if (previous != null && index < 0) {
      throw const AuthFailure('Запис не знайдено.');
    }
    if (index < 0) {
      _entries.add(saved);
    } else {
      _entries[index] = saved;
    }
    return saved;
  }

  @override
  Future<void> remove(PlannerEntry entry) async {
    _entries.removeWhere((item) => item.id == entry.id);
  }

  @override
  void close() {}
}
