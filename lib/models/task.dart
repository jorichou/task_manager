// lib/models/task.dart

enum TaskType {
  period('period'),
  deadline('deadline');

  final String value;
  const TaskType(this.value);

  static TaskType fromString(String s) =>
      TaskType.values.firstWhere((e) => e.value == s);
}

enum TaskStatus {
  todo('todo'),
  done('done');

  final String value;
  const TaskStatus(this.value);

  static TaskStatus fromString(String s) =>
      TaskStatus.values.firstWhere((e) => e.value == s);
}

enum Priority {
  high('high', 0),
  medium('medium', 1),
  low('low', 2);

  final String value;
  final int order;
  const Priority(this.value, this.order);

  static Priority fromString(String s) =>
      Priority.values.firstWhere((e) => e.value == s);

  String get label {
    switch (this) {
      case Priority.high:
        return '高';
      case Priority.medium:
        return '中';
      case Priority.low:
        return '低';
    }
  }
}

class Task {
  final int? id;
  final int goalId;
  final String title;
  final TaskType taskType;
  final String? startDate;
  final String? endDate;
  final String? deadlineDate;
  final TaskStatus status;
  final Priority priority;
  final String? memo;
  final String? gcalEventId;
  final String createdAt;
  final String updatedAt;

  const Task({
    this.id,
    required this.goalId,
    required this.title,
    required this.taskType,
    this.startDate,
    this.endDate,
    this.deadlineDate,
    this.status = TaskStatus.todo,
    this.priority = Priority.medium,
    this.memo,
    this.gcalEventId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as int?,
      goalId: map['goal_id'] as int,
      title: map['title'] as String,
      taskType: TaskType.fromString(map['task_type'] as String),
      startDate: map['start_date'] as String?,
      endDate: map['end_date'] as String?,
      deadlineDate: map['deadline_date'] as String?,
      status: TaskStatus.fromString(map['status'] as String? ?? 'todo'),
      priority: Priority.fromString(map['priority'] as String? ?? 'medium'),
      memo: map['memo'] as String?,
      gcalEventId: map['gcal_event_id'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'goal_id': goalId,
      'title': title,
      'task_type': taskType.value,
      'start_date': startDate,
      'end_date': endDate,
      'deadline_date': deadlineDate,
      'status': status.value,
      'priority': priority.value,
      'memo': memo,
      'gcal_event_id': gcalEventId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  Task copyWith({
    int? id,
    int? goalId,
    String? title,
    TaskType? taskType,
    String? startDate,
    String? endDate,
    String? deadlineDate,
    TaskStatus? status,
    Priority? priority,
    String? memo,
    String? gcalEventId,
    String? createdAt,
    String? updatedAt,
    bool clearGcalEventId = false,
  }) {
    return Task(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      title: title ?? this.title,
      taskType: taskType ?? this.taskType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      deadlineDate: deadlineDate ?? this.deadlineDate,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      memo: memo ?? this.memo,
      gcalEventId: clearGcalEventId ? null : (gcalEventId ?? this.gcalEventId),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// 表示用の日付文字列
  String get dateLabel {
    if (taskType == TaskType.period) {
      return '$startDate 〜 $endDate';
    } else {
      return '締切: $deadlineDate';
    }
  }

  /// 並び替え用の基準日（期間: startDate, 締切: deadlineDate）
  String? get sortDate =>
      taskType == TaskType.period ? startDate : deadlineDate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Task && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
