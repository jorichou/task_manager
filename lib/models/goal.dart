// lib/models/goal.dart

class Goal {
  final int? id;
  final String name;
  final String? deadline;
  final String? category;
  final String? memo;
  final String colorLabel;
  final String createdAt;
  final String updatedAt;

  const Goal({
    this.id,
    required this.name,
    this.deadline,
    this.category,
    this.memo,
    this.colorLabel = '#1A56A0',
    required this.createdAt,
    required this.updatedAt,
  });

  factory Goal.fromMap(Map<String, dynamic> map) {
    return Goal(
      id: map['id'] as int?,
      name: map['name'] as String,
      deadline: map['deadline'] as String?,
      category: map['category'] as String?,
      memo: map['memo'] as String?,
      colorLabel: map['color_label'] as String? ?? '#1A56A0',
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'deadline': deadline,
      'category': category,
      'memo': memo,
      'color_label': colorLabel,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  Goal copyWith({
    int? id,
    String? name,
    String? deadline,
    String? category,
    String? memo,
    String? colorLabel,
    String? createdAt,
    String? updatedAt,
  }) {
    return Goal(
      id: id ?? this.id,
      name: name ?? this.name,
      deadline: deadline ?? this.deadline,
      category: category ?? this.category,
      memo: memo ?? this.memo,
      colorLabel: colorLabel ?? this.colorLabel,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Goal && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
