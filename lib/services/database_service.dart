import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import '../models/task_model.dart';

@lazySingleton
class DatabaseService {
  static const String _baseUrl =
      'https://todo-ebc43-default-rtdb.firebaseio.com/';

  Future<List<TaskModel>> fetchTasks(String token, String userId) async {
    final url = '$_baseUrl/tasks/$userId.json?auth=$token';
    final response = await http.get(Uri.parse(url));
    final responseData = json.decode(response.body);
    final List<TaskModel> tasks = [];
    if (responseData != null && responseData is Map) {
      responseData.forEach((key, value) {
        tasks.add(TaskModel.fromJson(value, key));
      });
    }
    return tasks;
  }

  Future<String> addTask(String token, String userId, TaskModel task) async {
    final url = '$_baseUrl/tasks/$userId.json?auth=$token';
    final response = await http.post(
      Uri.parse(url),
      body: json.encode(task.toJson()),
    );
    final responseData = json.decode(response.body);
    return responseData['name'];
  }

  Future<void> updateTask(
    String token,
    String userId,
    String taskId,
    TaskModel task,
  ) async {
    final url = '$_baseUrl/tasks/$userId/$taskId.json?auth=$token';
    await http.patch(Uri.parse(url), body: json.encode(task.toJson()));
  }

  Future<void> deleteTask(String token, String userId, String taskId) async {
    final url = '$_baseUrl/tasks/$userId/$taskId.json?auth=$token';
    await http.delete(Uri.parse(url));
  }
}
