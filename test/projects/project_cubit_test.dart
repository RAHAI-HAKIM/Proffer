import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/projects/cubit/project_cubit.dart';

final _createdAt = DateTime(2026, 6, 24, 9);

Contact _contact(String id, String name) => Contact(
  id: id,
  type: ContactType.client,
  name: name,
  createdAt: _createdAt,
  updatedAt: _createdAt,
);

Project _project({
  required String id,
  required String contactId,
  required ProjectStatus status,
}) => Project(
  id: id,
  contactId: contactId,
  title: 'Project $id',
  agreedPriceCents: 125000,
  status: status,
  createdAt: _createdAt,
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('projects cubit loads active projects and contact names', () async {
    final contacts = InMemoryRepository<Contact>([_contact('c1', 'Ada')]);
    final projects = InMemoryRepository<Project>([
      _project(id: 'p1', contactId: 'c1', status: ProjectStatus.inProgress),
      _project(id: 'p2', contactId: 'c1', status: ProjectStatus.delivered),
      _project(id: 'p3', contactId: 'c1', status: ProjectStatus.cancelled),
    ]);
    final cubit = ProjectsCubit(projects: projects, contacts: contacts);
    addTearDown(cubit.close);

    await _settle();

    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.error, isNull);
    expect(cubit.state.projects.map((project) => project.id), ['p1', 'p2']);
    expect(cubit.state.contactsById['c1']?.name, 'Ada');
  });

  test('projects cubit reloads after repository changes', () async {
    final contacts = InMemoryRepository<Contact>([_contact('c1', 'Ada')]);
    final projects = InMemoryRepository<Project>();
    final cubit = ProjectsCubit(projects: projects, contacts: contacts);
    addTearDown(cubit.close);
    await _settle();

    final next = _project(
      id: 'p1',
      contactId: 'c1',
      status: ProjectStatus.inProgress,
    );
    await projects.save(next);
    await _settle();

    expect(cubit.state.projects.single.id, 'p1');
  });

  test('project detail updates status and persists it', () async {
    final contacts = InMemoryRepository<Contact>([_contact('c1', 'Ada')]);
    final projects = InMemoryRepository<Project>([
      _project(id: 'p1', contactId: 'c1', status: ProjectStatus.inProgress),
    ]);
    final cubit = ProjectDetailCubit(
      projectId: 'p1',
      projects: projects,
      contacts: contacts,
    );
    addTearDown(cubit.close);
    await _settle();

    expect(await cubit.updateStatus(ProjectStatus.delivered), isTrue);
    expect(cubit.state.project?.status, ProjectStatus.delivered);
    expect((await projects.getById('p1'))?.status, ProjectStatus.delivered);
    expect(await cubit.updateStatus(ProjectStatus.delivered), isFalse);
  });

  test('project detail reports missing projects without throwing', () async {
    final contacts = InMemoryRepository<Contact>();
    final projects = InMemoryRepository<Project>();
    final cubit = ProjectDetailCubit(
      projectId: 'missing',
      projects: projects,
      contacts: contacts,
    );
    addTearDown(cubit.close);

    await _settle();

    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.project, isNull);
    expect(cubit.state.error, isNull);
    expect(await cubit.updateStatus(ProjectStatus.completed), isFalse);
  });

  test('project detail reloads after a repository change', () async {
    final contacts = InMemoryRepository<Contact>([_contact('c1', 'Ada')]);
    final projects = InMemoryRepository<Project>([
      _project(id: 'p1', contactId: 'c1', status: ProjectStatus.inProgress),
    ]);
    final cubit = ProjectDetailCubit(
      projectId: 'p1',
      projects: projects,
      contacts: contacts,
    );
    addTearDown(cubit.close);
    await _settle();

    final changed = cubit.state.project!.copyWith(
      status: ProjectStatus.completed,
    );
    await projects.save(changed);
    await _settle();

    expect(cubit.state.project?.status, ProjectStatus.completed);
  });
}
