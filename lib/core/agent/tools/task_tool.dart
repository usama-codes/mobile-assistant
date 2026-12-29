import 'package:googleai_dart/googleai_dart.dart';
import 'package:mobile_assistant/core/agent/agent_tool.dart';
import 'package:mobile_assistant/features/tasks/data/task_repository.dart';
import 'package:mobile_assistant/shared/models/priority.dart';
import 'package:mobile_assistant/shared/models/task_item.dart';
import 'package:mobile_assistant/core/agent/model_date.dart';

class TaskTool implements AgentTool {
  TaskTool(this._repo);
  final TaskRepository _repo;

  @override
  List<FunctionDeclaration> get declarations => [
    FunctionDeclaration(
      name: 'create_task',
      description: 'Create a new task for the user',
      parameters: Schema(
        type: SchemaType.object,
        properties: {
          'title': Schema(type: SchemaType.string, description: 'Task title'),
          'description': Schema(
            type: SchemaType.string,
            description: 'Optional details',
          ),
          'dueDate': Schema(
            type: SchemaType.string,
            description: 'ISO8601 datetime string',
          ),
          'priority': Schema(
            type: SchemaType.string,
            description: 'low, medium, high, or critical',
          ),
          'recurrenceRule': Schema(
            type: SchemaType.string,
            description:
                'RRULE string e.g. FREQ=DAILY, FREQ=WEEKLY, FREQ=MONTHLY',
          ),
        },
        required: ['title'],
      ),
    ),
    FunctionDeclaration(
      name: 'edit_task',
      description: 'Edit an existing task by id',
      parameters: Schema(
        type: SchemaType.object,
        properties: {
          'id': Schema(type: SchemaType.integer, description: 'Task id'),
          'title': Schema(type: SchemaType.string),
          'description': Schema(type: SchemaType.string),
          'dueDate': Schema(
            type: SchemaType.string,
            description: 'ISO8601 datetime string',
          ),
          'priority': Schema(
            type: SchemaType.string,
            description: 'low, medium, high, or critical',
          ),
        },
        required: ['id'],
      ),
    ),
    FunctionDeclaration(
      name: 'complete_task',
      description: 'Mark a task as completed',
      parameters: Schema(
        type: SchemaType.object,
        properties: {'id': Schema(type: SchemaType.integer)},
        required: ['id'],
      ),
    ),
    FunctionDeclaration(
      name: 'delete_task',
      description: 'Permanently delete a task',
      parameters: Schema(
        type: SchemaType.object,
        properties: {'id': Schema(type: SchemaType.integer)},
        required: ['id'],
      ),
    ),
    FunctionDeclaration(
      name: 'get_overdue_tasks',
      description: 'List all overdue incomplete tasks',
      parameters: Schema(type: SchemaType.object, properties: {}),
    ),
    FunctionDeclaration(
      name: 'get_workload',
      description: 'Get total number of pending tasks',
      parameters: Schema(type: SchemaType.object, properties: {}),
    ),
  ];

  @override
  bool canHandle(String functionName) {
    const handled = {
      'create_task',
      'edit_task',
      'complete_task',
      'delete_task',
      'get_overdue_tasks',
      'get_workload',
    };
    return handled.contains(functionName);
  }

  @override
  String get name => 'task_tool';

  @override
  String get description =>
      'Perform CRUD operations on tasks and query tasks (overdue, workload).';

  @override
  Future<String> execute(String action, Map<String, dynamic> parameters) async {
    switch (action) {
      case 'create_task':
        final title = parameters['title']?.toString().trim();
        if (title == null || title.isEmpty) {
          throw Exception('Task title is required.');
        }

        var dueDate = DateTime.now().add(const Duration(hours: 2));
        final dueDateStr = parameters['dueDate'];
        if (dueDateStr != null) {
          final parsed = parseModelDate(dueDateStr);
          if (parsed != null) dueDate = parsed;
        }

        final priority = _parsePriority(parameters['priority']);
        final newTask = TaskItem(
          title: title,
          description: parameters['description']?.toString() ?? '',
          dueDate: dueDate,
          completed: false,
          priority: priority,
          recurrenceRule: parameters['recurrenceRule']?.toString(),
        );
        await _repo.insertTask(newTask);
        return "Created task: '$title'";

      case 'edit_task':
        final id = parameters['id'];
        if (id == null) throw Exception('Task id is required.');
        final all = await _repo.getAllTasks();
        final existing = all.firstWhere(
          (t) => t.id == id,
          orElse: () => throw Exception('Task $id not found.'),
        );
        final updated = TaskItem(
          title: parameters['title']?.toString() ?? existing.title,
          description:
              parameters['description']?.toString() ?? existing.description,
          dueDate: parameters['dueDate'] != null
              ? (parseModelDate(parameters['dueDate']) ?? existing.dueDate)
              : existing.dueDate,
          completed: existing.completed,
          priority: parameters['priority'] != null
              ? _parsePriority(parameters['priority'])
              : existing.priority,
          recurrenceRule: existing.recurrenceRule,
        )..id = existing.id;
        await _repo.updateTask(updated);
        return "Updated task: '${updated.title}'";

      case 'complete_task':
        final id = parameters['id'];
        if (id == null) throw Exception('Task id is required.');
        final all = await _repo.getAllTasks();
        final existing = all.firstWhere(
          (t) => t.id == id,
          orElse: () => throw Exception('Task $id not found.'),
        );
        final completed = TaskItem(
          title: existing.title,
          description: existing.description,
          dueDate: existing.dueDate,
          completed: true,
          priority: existing.priority,
          recurrenceRule: existing.recurrenceRule,
        )..id = existing.id;
        await _repo.updateTask(completed);
        return "Marked task '${existing.title}' as complete.";

      case 'delete_task':
        final id = parameters['id'];
        if (id == null) throw Exception('Task id is required.');
        await _repo.deleteTask(id as int);
        return 'Task deleted.';

      case 'get_overdue_tasks':
        final tasks = await _repo.getAllTasks();
        final now = DateTime.now();
        final overdue = tasks
            .where((t) => !t.completed && t.dueDate.isBefore(now))
            .toList();
        if (overdue.isEmpty) return 'No overdue tasks.';
        return 'Overdue (${overdue.length}): ${overdue.map((t) => "'${t.title}' (id:${t.id})").join(', ')}';

      case 'get_workload':
        final tasks = await _repo.getAllTasks();
        final pending = tasks.where((t) => !t.completed).length;
        return pending == 0
            ? 'No pending tasks.'
            : 'You have $pending pending task(s).';

      default:
        throw Exception("Unknown action '$action' for TaskTool.");
    }
  }

  Priority _parsePriority(dynamic raw) {
    if (raw == null) return Priority.medium;
    switch (raw.toString().toLowerCase()) {
      case 'low':
        return Priority.low;
      case 'high':
        return Priority.high;
      case 'critical':
        return Priority.critical;
      default:
        return Priority.medium;
    }
  }
}
