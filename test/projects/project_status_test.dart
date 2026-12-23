import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/mappers.dart';
import 'package:proffer/domain/models.dart';

final _createdAt = DateTime(2026, 6, 24, 9);

Project _project(ProjectStatus status) => Project(
  id: 'p1',
  contactId: 'c1',
  title: 'Website',
  agreedPriceCents: 125000,
  status: status,
  createdAt: _createdAt,
);

void main() {
  test('legacy current and complicated values migrate to in progress', () {
    for (final legacy in ['current', 'complicated']) {
      final map = projectToMap(_project(ProjectStatus.inProgress))
        ..['status'] = legacy;
      expect(projectFromMap(map).status, ProjectStatus.inProgress);
    }
  });

  test('completed status round-trips through the mapper', () {
    final project = _project(ProjectStatus.completed);
    expect(
      projectFromMap(projectToMap(project)).status,
      ProjectStatus.completed,
    );
  });

  test('unknown project status is rejected', () {
    final map = projectToMap(_project(ProjectStatus.inProgress))
      ..['status'] = 'unknown';
    expect(() => projectFromMap(map), throwsA(isA<ArgumentError>()));
  });
}
