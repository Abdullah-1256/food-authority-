import 'package:uuid/uuid.dart';
import 'sync_status.dart';

class FormDataModel {
  final String id;
  final String title;
  final String description;
  final String? filePath;
  final SyncStatus syncStatus;
  final int createdAt;

  FormDataModel({
    String? id,
    required this.title,
    required this.description,
    this.filePath,
    this.syncStatus = SyncStatus.pending,
    int? createdAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  FormDataModel copyWith({
    String? id,
    String? title,
    String? description,
    String? filePath,
    SyncStatus? syncStatus,
    int? createdAt,
  }) {
    return FormDataModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      filePath: filePath ?? this.filePath,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'file_path': filePath,
      'sync_status': syncStatus.name,
      'created_at': createdAt,
    };
  }

  factory FormDataModel.fromMap(Map<String, dynamic> map) {
    return FormDataModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      filePath: map['file_path'] as String?,
      syncStatus: SyncStatusX.fromString(map['sync_status'] as String),
      createdAt: map['created_at'] as int,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory FormDataModel.fromJson(Map<String, dynamic> json) =>
      FormDataModel.fromMap(json);
}
