enum PlannerKind {
  shoot('shoots', [
    'client',
    'date',
    'time',
    'location',
    'status',
    'team',
    'inventory',
  ]),
  contact('contacts', ['category', 'email', 'notes']);

  const PlannerKind(this.collection, this.keys);
  final String collection;
  final List<String> keys;
}

class PlannerEntry {
  const PlannerEntry(this.kind, this.title, this.fields, {this.id = ''});
  final String id;
  final PlannerKind kind;
  final String title;
  final List<String> fields;

  PlannerEntry withId(String id) => PlannerEntry(kind, title, fields, id: id);
}
