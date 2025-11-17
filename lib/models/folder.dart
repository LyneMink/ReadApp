class FolderModel {
  final String id;
  final String name;
  final String path;
  final DateTime dateCreated;

  FolderModel({
    required this.id,
    required this.name,
    required this.path,
    required this.dateCreated,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'path': path,
      'dateCreated': dateCreated.toIso8601String(),
    };
  }

  factory FolderModel.fromJson(Map<String, dynamic> json) {
    return FolderModel(
      id: json['id'],
      name: json['name'],
      path: json['path'],
      dateCreated: DateTime.parse(json['dateCreated']),
    );
  }
}
