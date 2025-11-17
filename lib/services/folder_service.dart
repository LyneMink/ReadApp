import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/folder.dart';

class FolderService {
  static const String _foldersKey = 'stored_folders';

  Future<Directory> getAppFoldersDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    final baseDir = Directory('${directory.path}/my_folders');
    if (!await baseDir.exists()) {
      await baseDir.create(recursive: true);
    }
    return baseDir;
  }

  Future<FolderModel?> createFolder(String folderName) async {
    try {
      final safeName = folderName.trim();
      if (safeName.isEmpty) return null;

      final baseDir = await getAppFoldersDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final dirPath = '${baseDir.path}/$timestamp\_$safeName';
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final folder = FolderModel(
        id: timestamp.toString(),
        name: safeName,
        path: dirPath,
        dateCreated: DateTime.now(),
      );

      await _saveFolderMetadata(folder);
      return folder;
    } catch (e) {
      print('Erreur création dossier: $e');
      return null;
    }
  }

  Future<void> _saveFolderMetadata(FolderModel folder) async {
    final prefs = await SharedPreferences.getInstance();
    final folders = await getAllFolders();
    folders.add(folder);
    final jsonList = folders.map((f) => f.toJson()).toList();
    await prefs.setString(_foldersKey, jsonEncode(jsonList));
  }

  Future<List<FolderModel>> getAllFolders() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_foldersKey);
    if (jsonString == null) return [];
    final jsonList = jsonDecode(jsonString) as List;
    return jsonList.map((e) => FolderModel.fromJson(e)).toList()
      ..sort((a, b) => b.dateCreated.compareTo(a.dateCreated));
  }
}
