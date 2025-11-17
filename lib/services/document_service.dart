import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document.dart';

class DocumentService {
  static const String _documentsKey = 'stored_documents';

  // Obtenir le répertoire de stockage de l'application
  Future<Directory> getAppDocumentsDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    final appDocsDir = Directory('${directory.path}/my_documents');

    if (!await appDocsDir.exists()) {
      await appDocsDir.create(recursive: true);
    }

    return appDocsDir;
  }

  // Sauvegarder un fichier dans le stockage local
  Future<DocumentModel?> saveDocument(File sourceFile, String fileName) async {
    print('🟢 [SERVICE] Début saveDocument');
    print(' 🟢[SERVICE] Fichier source: ${sourceFile.path}');

    try {
      final appDir = await getAppDocumentsDirectory();
      print(' 🟢[SERVICE] Dossier app: ${appDir.path}');

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = fileName.split('.').last.toLowerCase();
      final newFileName = '${timestamp}_$fileName';
      final destinationPath = '${appDir.path}/$newFileName';

      print(' 🟢[SERVICE] Destination: $destinationPath');

      // Copier le fichier
      final newFile = await sourceFile.copy(destinationPath);
      print(' 🟢[SERVICE] Fichier copié avec succès');

      // Obtenir la taille du fichier
      final fileSize = await newFile.length();
      print('🟢 [SERVICE] Taille: $fileSize bytes');

      // Déterminer le type
      String type = 'image';
      if (extension == 'pdf') {
        type = 'pdf';
      }

      // Créer le modèle
      final document = DocumentModel(
        id: timestamp.toString(),
        name: fileName,
        path: destinationPath,
        type: type,
        dateAdded: DateTime.now(),
        size: fileSize,
      );

      print(' 🟢[SERVICE] DocumentModel créé: ${document.id}');

      // Sauvegarder les métadonnées
      await _saveDocumentMetadata(document);
      print('✅ [SERVICE] Métadonnées sauvegardées');

      return document;
    } catch (e, stackTrace) {
      print('❌ [server] Erreur lors de la sauvegarde du document: $e');
      print(' ❌[SERVICE] Stack: $stackTrace');
      return null;
    }
  }

  // Sauvegarder les métadonnées dans SharedPreferences
  Future<void> _saveDocumentMetadata(DocumentModel document) async {
    final prefs = await SharedPreferences.getInstance();
    final documents = await getAllDocuments();
    documents.add(document);

    final jsonList = documents.map((doc) => doc.toJson()).toList();
    await prefs.setString(_documentsKey, jsonEncode(jsonList));
  }

  // Récupérer tous les documents
  Future<List<DocumentModel>> getAllDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_documentsKey);

    if (jsonString == null) return [];

    final jsonList = jsonDecode(jsonString) as List;
    return jsonList.map((json) => DocumentModel.fromJson(json)).toList();
  }

  // Récupérer les documents récents (7 derniers jours)
  Future<List<DocumentModel>> getRecentDocuments() async {
    final allDocs = await getAllDocuments();
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));

    return allDocs.where((doc) => doc.dateAdded.isAfter(sevenDaysAgo)).toList()
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
  }

  // Supprimer un document
  Future<bool> deleteDocument(DocumentModel document) async {
    try {
      // Supprimer le fichier physique
      final file = File(document.path);
      if (await file.exists()) {
        await file.delete();
      }

      // Supprimer des métadonnées
      final prefs = await SharedPreferences.getInstance();
      final documents = await getAllDocuments();
      documents.removeWhere((doc) => doc.id == document.id);

      final jsonList = documents.map((doc) => doc.toJson()).toList();
      await prefs.setString(_documentsKey, jsonEncode(jsonList));

      return true;
    } catch (e) {
      print('Erreur lors de la suppression: $e');
      return false;
    }
  }
}
