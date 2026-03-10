import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../models/task_model.dart';
import '../services/database_service.dart';

class TaskState {
  final List<TaskModel> tasks;
  final bool isLoading;
  final String? error;

  const TaskState({this.tasks = const [], this.isLoading = false, this.error});

  List<TaskModel> get pendingTasks =>
      tasks.where((task) => !task.isCompleted).toList();

  List<TaskModel> get completedTasks =>
      tasks.where((task) => task.isCompleted).toList();

  TaskState copyWith({
    List<TaskModel>? tasks,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

@injectable
class TaskCubit extends Cubit<TaskState> {
  final DatabaseService _databaseService;

  TaskCubit(this._databaseService) : super(const TaskState());

  Future<void> fetchTasks(String token, String userId) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final tasks = await _databaseService.fetchTasks(token, userId);
      tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      emit(state.copyWith(tasks: tasks, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> addTask(String token, String userId, TaskModel task) async {
    try {
      final id = await _databaseService.addTask(token, userId, task);
      task.id = id;
      final updatedTasks = [task, ...state.tasks];
      emit(state.copyWith(tasks: updatedTasks));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
      rethrow;
    }
  }

  Future<void> updateTask(String token, String userId, TaskModel task) async {
    final index = state.tasks.indexWhere((t) => t.id == task.id);
    if (index >= 0) {
      try {
        await _databaseService.updateTask(token, userId, task.id!, task);
        final updatedTasks = List<TaskModel>.from(state.tasks);
        updatedTasks[index] = task;
        emit(state.copyWith(tasks: updatedTasks));
      } catch (e) {
        emit(state.copyWith(error: e.toString()));
        rethrow;
      }
    }
  }

  Future<void> toggleTaskStatus(
    String token,
    String userId,
    TaskModel task,
  ) async {
    task.isCompleted = !task.isCompleted;
    await updateTask(token, userId, task);
  }

  Future<void> deleteTask(String token, String userId, String taskId) async {
    final index = state.tasks.indexWhere((t) => t.id == taskId);
    if (index >= 0) {
      final existingTask = state.tasks[index];
      final updatedTasks = List<TaskModel>.from(state.tasks);
      updatedTasks.removeAt(index);
      emit(state.copyWith(tasks: updatedTasks));
      try {
        await _databaseService.deleteTask(token, userId, taskId);
      } catch (e) {
        final rollbackTasks = List<TaskModel>.from(state.tasks);
        rollbackTasks.insert(index, existingTask);
        emit(state.copyWith(tasks: rollbackTasks, error: e.toString()));
        rethrow;
      }
    }
  }

  void clearTasks() {
    emit(const TaskState());
  }
}
