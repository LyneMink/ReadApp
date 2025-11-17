class DocumentModel {
  final String id;
  final String name;
  final String path;
  final String type; // 'pdf' ou 'image'
  final DateTime dateAdded;
  final int size; // en bytes

  DocumentModel({
    required this.id,
    required this.name,
    required this.path,
    required this.type,
    required this.dateAdded,
    required this.size,
  });

  // Convertir en Map pour la sauvegarde
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'path': path,
      'type': type,
      'dateAdded': dateAdded.toIso8601String(),
      'size': size,
    };
  }

  // Créer depuis Map
  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id'],
      name: json['name'],
      path: json['path'],
      type: json['type'],
      dateAdded: DateTime.parse(json['dateAdded']),
      size: json['size'],
    );
  }

  // Formater la taille du fichier
  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}