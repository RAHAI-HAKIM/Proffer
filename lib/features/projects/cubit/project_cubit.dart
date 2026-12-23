import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/models.dart';
import '../../../domain/repository.dart';

class ProjectsState {
  const ProjectsState({
    this.projects = const [],
    this.contactsById = const {},
    this.isLoading = true,
    this.error,
  });

  final List<Project> projects;
  final Map<String, Contact> contactsById;
  final bool isLoading;
  final Object? error;

  ProjectsState copyWith({
    List<Project>? projects,
    Map<String, Contact>? contactsById,
    bool? isLoading,
    Object? error,
  }) => ProjectsState(
    projects: projects ?? this.projects,
    contactsById: contactsById ?? this.contactsById,
    isLoading: isLoading ?? this.isLoading,
    error: error,
  );
}

class ProjectsCubit extends Cubit<ProjectsState> {
  ProjectsCubit({
    required Repository<Project> projects,
    required this._contacts,
  }) : _projects = projects,
       super(const ProjectsState()) {
    _subscription = projects.changes.listen((_) => load());
    load();
  }

  final Repository<Project> _projects;
  final Repository<Contact> _contacts;
  late final StreamSubscription<void> _subscription;

  Future<void> load() async {
    try {
      final results = await Future.wait([
        _projects.getAll(),
        _contacts.getAll(),
      ]);
      if (isClosed) return;
      final projects = results[0] as List<Project>;
      final contacts = results[1] as List<Contact>;
      emit(
        ProjectsState(
          projects: [
            for (final project in projects)
              if (project.status != ProjectStatus.cancelled) project,
          ],
          contactsById: {for (final contact in contacts) contact.id: contact},
          isLoading: false,
        ),
      );
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          ProjectsState(
            projects: state.projects,
            contactsById: state.contactsById,
            isLoading: false,
            error: error,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}

class ProjectDetailState {
  const ProjectDetailState({
    this.project,
    this.contact,
    this.isLoading = true,
    this.isUpdating = false,
    this.error,
  });

  final Project? project;
  final Contact? contact;
  final bool isLoading;
  final bool isUpdating;
  final Object? error;

  ProjectDetailState copyWith({
    Project? project,
    Contact? contact,
    bool? isLoading,
    bool? isUpdating,
    Object? error,
  }) => ProjectDetailState(
    project: project ?? this.project,
    contact: contact ?? this.contact,
    isLoading: isLoading ?? this.isLoading,
    isUpdating: isUpdating ?? this.isUpdating,
    error: error,
  );
}

class ProjectDetailCubit extends Cubit<ProjectDetailState> {
  ProjectDetailCubit({
    required this._projectId,
    required Repository<Project> projects,
    required this._contacts,
  }) : _projects = projects,
       super(const ProjectDetailState()) {
    _subscriptions = [
      projects.changes.listen((_) => load()),
      _contacts.changes.listen((_) => load()),
    ];
    load();
  }

  final String _projectId;
  final Repository<Project> _projects;
  final Repository<Contact> _contacts;
  late final List<StreamSubscription<void>> _subscriptions;

  Future<void> load() async {
    try {
      final project = await _projects.getById(_projectId);
      final contact = project == null
          ? null
          : await _contacts.getById(project.contactId);
      if (isClosed) return;
      emit(
        ProjectDetailState(
          project: project,
          contact: contact,
          isLoading: false,
        ),
      );
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          ProjectDetailState(
            project: state.project,
            contact: state.contact,
            isLoading: false,
            error: error,
          ),
        );
      }
    }
  }

  Future<bool> updateStatus(ProjectStatus status) async {
    final project = state.project;
    if (project == null || project.status == status) return false;
    emit(
      ProjectDetailState(
        project: project,
        contact: state.contact,
        isLoading: false,
        isUpdating: true,
      ),
    );
    try {
      final updated = project.copyWith(status: status);
      await _projects.save(updated);
      if (isClosed) return false;
      emit(
        ProjectDetailState(
          project: updated,
          contact: state.contact,
          isLoading: false,
        ),
      );
      return true;
    } on Object catch (error) {
      if (!isClosed) {
        emit(
          ProjectDetailState(
            project: project,
            contact: state.contact,
            isLoading: false,
            error: error,
          ),
        );
      }
      return false;
    }
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
