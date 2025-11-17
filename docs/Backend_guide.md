# Guide du backend (explications étape par étape)

Ce document explique clairement, étape par étape, comment votre "backend local" (logique côté app) fonctionne dans ce projet Flutter. Chaque section référence les fichiers et fonctions exacts de votre code.

---

## 1) Bibliothèques utilisées et rôle de chacune

- file_picker
  - Emplacement: pubspec.yaml → dependencies → file_picker
  - Rôle: Ouvrir la galerie/fichiers du téléphone pour choisir des images (jpg/png) et des PDF.
  - Utilisation dans le code: `HomePage3._onAddPressed()`

- path_provider
  - Emplacement: pubspec.yaml → dependencies → path_provider
  - Rôle: Obtenir le répertoire de l’application (sandbox) pour y créer des dossiers/fichiers persistants.
  - Utilisation dans le code: `DocumentService.getAppDocumentsDirectory()` et `FolderService.getAppFoldersDirectory()`

- shared_preferences
  - Emplacement: pubspec.yaml → dependencies → shared_preferences
  - Rôle: Sauvegarder les métadonnées (liste de documents/dossiers) sous forme JSON pour les recharger à chaque lancement.
  - Utilisation dans le code: `DocumentService._saveDocumentMetadata()` / `getAllDocuments()`, `FolderService._saveFolderMetadata()` / `getAllFolders()`

- pdfx / flutter_pdfview (présents dans pubspec.yaml)
  - Rôle: Visionner des PDFs si besoin (ici on affiche une icône PDF dans les cartes, et une page viewer existe pour consultation).
  - Utilisation: Voir `HOME_PAGE/document_viewer_page.dart` si vous l’utilisez pour l’ouverture des PDFs.

---

## 2) Flux: Choisir un fichier (image ou PDF) depuis la galerie

- Fichier: `lib/HOME_PAGE/home_page3.dart`
- Fonction: `Future<void> _onAddPressed()`

Étapes en arrière-plan:
1. Ouvre le sélecteur de fichier (galerie/gestionnaire) via `FilePicker.platform.pickFiles()`.
2. L’utilisateur choisit un fichier (extension autorisée: jpg, jpeg, png, pdf).
3. Si un fichier est choisi, on récupère son chemin (`picked.path`).
4. On passe ce fichier au service `DocumentService.saveDocument(...)` pour le copier dans l’espace de l’application + enregistrer les métadonnées.
5. On recharge la liste des documents avec `_loadDocuments()`.

Points de code touchés:
- `_onAddPressed()` dans `home_page3.dart`
- `DocumentService.saveDocument()` dans `lib/services/document_service.dart`

---

## 3) Stockage d’un fichier dans l’application (copie + métadonnées)

- Fichier: `lib/services/document_service.dart`
- Classe: `DocumentService`

Fonctions clés:
- `getAppDocumentsDirectory()`
  - Obtient un dossier persistant de l’app: `[app-documents]/my_documents`
  - Crée le dossier s’il n’existe pas.

- `Future<DocumentModel?> saveDocument(File sourceFile, String fileName)`
  - Génère un nom unique (timestamp + nom original).
  - Copie physiquement le fichier choisi vers le dossier de l’app.
  - Calcule la taille du fichier et infère le type (`pdf` ou `image`).
  - Crée un `DocumentModel` (métadonnées: id, name, path, type, date, size).
  - Appelle `_saveDocumentMetadata(document)` pour persister la liste complète dans `SharedPreferences` (clé: `stored_documents`).

- `Future<void> _saveDocumentMetadata(DocumentModel document)`
  - Récupère la liste existante depuis `SharedPreferences`.
  - Ajoute le nouveau document, re-sérialise en JSON et sauvegarde.

- `Future<List<DocumentModel>> getAllDocuments()`
  - Relit la liste depuis `SharedPreferences` et reconstitue des `DocumentModel`.

Modèle:
- Fichier: `lib/models/document.dart` (classe `DocumentModel`)

---

## 4) Affichage dans l’onglet "Mes fichiers"

- Fichier: `lib/HOME_PAGE/home_page3.dart`
- Fonctions/sections:
  - `_loadDocuments()` charge la liste des docs depuis `DocumentService`.
  - `_buildBody()` décide quel onglet afficher (Mes fichiers, Recent, Mes dossiers).
  - `_buildFilesGrid()` construit la grille de cartes pour chaque document.

Cartes document:
- Dans `_buildFilesGrid()`:
  - Si `doc.type == 'pdf'`: on affiche une icône PDF (grand pictogramme rouge sur fond gris).
  - Sinon: on affiche l’image avec `Image.file(File(doc.path))`.
  - Sous l’aperçu, une zone blanche affiche:
    - `doc.name` (nom du fichier)
    - `doc.formattedSize` (taille formatée)

Navigation vers le lecteur:
- Au tap sur une carte (`InkWell`), on pousse `DocumentViewerPage` (fichier: `lib/HOME_PAGE/document_viewer_page.dart`) pour consulter le document.

---

## 5) Gestion des onglets (Mes fichiers / Recent / Mes dossiers)

- Fichier: `lib/HOME_PAGE/home_page3.dart`
- Variables d’état: `_selectedSegmentIndex` (0,1,2)
- UI de l’en-tête: `_buildAppBar()` construit les 3 segments.
- Logique de rendu: `_buildBody()`
  - Si 0 → Mes fichiers: affiche la grille des documents.
  - Si 2 → Mes dossiers: affiche la liste des dossiers.
  - Sinon: affiche un écran vide avec texte contextuel.

---

## 6) Création et affichage des dossiers

Pages/Services/Modèles:
- Page: `lib/HOME_PAGE/mes_dossiers_page.dart` (Formulaire + bouton créer)
- Service: `lib/services/folder_service.dart` (création + persistance)
- Modèle: `lib/models/folder.dart` (`FolderModel`)

Flux côté UI:
1. Depuis `HomePage3` (icône dossier en bas), on navigue vers `MesDossiersPage`.
   - Code: `_buildBottomNavItem` avec `icon: Icons.folder` → `Navigator.push(...)`.
2. Dans `MesDossiersPage`, l’utilisateur saisit un nom et clique sur "Créer le dossier".
   - Code: méthode `_createFolder()`
3. Si la création réussit, `MesDossiersPage` revient en appelant `Navigator.pop(context, true)`.
4. De retour dans `HomePage3`, on vérifie le résultat du `push`: si `true`, on:
   - Bascule l’onglet actif sur "Mes dossiers" (`_selectedSegmentIndex = 2`).
   - Recharge la liste des dossiers: `_loadFolders()`.

Actions en arrière-plan lors de la création:
- Fichier: `lib/services/folder_service.dart`
  - `getAppFoldersDirectory()`
    - Prépare le dossier persistant: `[app-documents]/my_folders`.
  - `createFolder(String folderName)`
    - Nettoie le nom, crée un sous-dossier unique (timestamp_nom) dans `my_folders`.
    - Crée un `FolderModel` avec `id`, `name`, `path`, `dateCreated`.
    - Persiste la liste des dossiers via `_saveFolderMetadata()` dans `SharedPreferences` (clé: `stored_folders`).
  - `getAllFolders()`
    - Relit la liste des dossiers persistant et la trie par date de création (desc).

Rendu de la liste côté Home:
- Fichier: `lib/HOME_PAGE/home_page3.dart`
  - `_loadFolders()`: charge la liste via `FolderService`.
  - `_buildFoldersList()`: ListView avec `ListTile` (icône dossier orange, nom, date).
  - Rendu déclenché dans `_buildBody()` quand l’onglet 2 (Mes dossiers) est actif.

Rendu de la page MesDossiersPage:
- Fichier: `lib/HOME_PAGE/mes_dossiers_page.dart`
  - `_buildCreationCard()`: UI du formulaire (TextField + bouton "Créer le dossier").
  - `_createFolder()`: appelle `FolderService.createFolder`, puis `Navigator.pop(context, true)` en cas de succès.
  - `_loadFolders()` et `_buildFoldersList()` existent aussi sur cette page si vous souhaitez lister localement (actuel: retour à Home pour afficher la liste).

---

## 7) Où sont stockées les données ?

- Fichiers copiés (physiques):
  - Documents: `[app-documents]/my_documents/` (images ou pdfs copié depuis le chemin choisi)
  - Dossiers: `[app-documents]/my_folders/` (un dossier par création)

- Métadonnées (liste des documents et des dossiers):
  - `SharedPreferences` (clé JSON `stored_documents` et `stored_folders`)
  - Chargées au lancement via `_loadDocuments()` et `_loadFolders()`.

---

## 8) Points importants / bonnes pratiques

- Une création de document/dossier implique 2 choses:
  1) Créer/dupliquer la ressource physiquement dans le répertoire de l’app (via `path_provider` + `dart:io`).
  2) Mettre à jour la liste en mémoire (SharedPreferences) pour qu’elle soit persistée et réaffichée.

- Les noms de fichiers/dossiers sont "sécurisés" avec un timestamp pour éviter les collisions.

- En cas d’erreur (ex. permissions, espace disque), `saveDocument`/`createFolder` renvoient `null` et un SnackBar d’erreur est affiché côté UI.

---

## 9) Références rapides (fichiers/fonctions)

- Sélection fichier: `lib/HOME_PAGE/home_page3.dart` → `_onAddPressed()`
- Service documents: `lib/services/document_service.dart` → `saveDocument`, `getAllDocuments`
- Modèle document: `lib/models/document.dart` → `DocumentModel`
- Affichage documents: `lib/HOME_PAGE/home_page3.dart` → `_buildFilesGrid()`, navigation `DocumentViewerPage`
- Gestion des onglets: `lib/HOME_PAGE/home_page3.dart` → `_buildAppBar()`, `_buildBody()`
- Service dossiers: `lib/services/folder_service.dart` → `createFolder`, `getAllFolders`
- Modèle dossier: `lib/models/folder.dart` → `FolderModel`
- Création dossier (UI): `lib/HOME_PAGE/mes_dossiers_page.dart` → `_createFolder()`
- Retour à l’onglet Mes dossiers: `lib/HOME_PAGE/home_page3.dart` → BottomNav dossier (await result + `_loadFolders()` + sélection onglet 2)

---

## 10) Dépannage rapide

- Rien ne s’affiche dans "Mes fichiers" ou "Mes dossiers":
  - Vérifiez que `_loadDocuments()` / `_loadFolders()` sont bien appelées dans `initState()`.
  - Vérifiez que `SharedPreferences` contient bien les clés `stored_documents` / `stored_folders`.

- Erreur lors de la création: 
  - Inspectez les logs: les services impriment les actions et erreurs.
  - Assurez-vous que l’app a les permissions de stockage (Android: gérées via le modèle de sandbox; iOS idem dans le sandbox de l’app).

- PDF ne s’ouvre pas: 
  - Vérifiez `document_viewer_page.dart` et la lib de viewer choisie (`pdfx` ou `flutter_pdfview`).

---

Ce guide est pensé pour répondre aux questions d’un professionnel en expliquant clairement les actions en arrière-plan, les bibliothèques utilisées et les parties du code concernées.

---

# Annexes: Extraits de code essentiels

## A. Sélection et import d’un fichier (`home_page3.dart` → `_onAddPressed`)

```dart
Future<void> _onAddPressed() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
  );
  if (result == null || result.files.isEmpty) return;

  final picked = result.files.first;
  final path = picked.path;
  if (path == null) return;

  final saved = await _documentService.saveDocument(File(path), picked.name);
  if (saved != null) {
    await _loadDocuments();
  }
}
```

## B. Sauvegarde locale d’un document (`services/document_service.dart`)

```dart
Future<Directory> getAppDocumentsDirectory() async {
  final directory = await getApplicationDocumentsDirectory();
  final appDocsDir = Directory('${directory.path}/my_documents');
  if (!await appDocsDir.exists()) {
    await appDocsDir.create(recursive: true);
  }
  return appDocsDir;
}

Future<DocumentModel?> saveDocument(File sourceFile, String fileName) async {
  final appDir = await getAppDocumentsDirectory();
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final extension = fileName.split('.').last.toLowerCase();
  final newFileName = '${timestamp}_$fileName';
  final destinationPath = '${appDir.path}/$newFileName';

  final newFile = await sourceFile.copy(destinationPath);
  final fileSize = await newFile.length();

  String type = extension == 'pdf' ? 'pdf' : 'image';

  final document = DocumentModel(
    id: timestamp.toString(),
    name: fileName,
    path: destinationPath,
    type: type,
    dateAdded: DateTime.now(),
    size: fileSize,
  );

  await _saveDocumentMetadata(document);
  return document;
}
```

## C. Grille d’affichage des fichiers (`home_page3.dart` → `_buildFilesGrid`)

```dart
Widget _buildFilesGrid() {
  return GridView.builder(
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.82,
    ),
    itemCount: _documents.length,
    itemBuilder: (context, index) {
      final doc = _documents[index];
      final isPdf = doc.type == 'pdf';
      return InkWell(
        onTap: () { /* navigation vers DocumentViewerPage */ },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  child: isPdf
                      ? Container(
                          color: const Color(0xFFF4F4F4),
                          child: const Center(
                            child: Icon(Icons.picture_as_pdf, color: Colors.red, size: 64),
                          ),
                        )
                      : Image.file(
                          File(doc.path),
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(doc.formattedSize,
                        style: TextStyle(color: Colors.black.withOpacity(0.5), fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
```

## D. Gestion onglets + liste des dossiers (`home_page3.dart`)

```dart
// Sélection de l’onglet
void _onSegmentChanged(int index) {
  setState(() { _selectedSegmentIndex = index; });
}

// Corps: affiche dossiers si onglet 2
Widget _buildBody() {
  final isMesDossiers = _selectedSegmentIndex == 2;
  if (isMesDossiers) {
    if (_isLoadingFolders) return const Center(child: CircularProgressIndicator());
    if (_folders.isNotEmpty) return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      child: _buildFoldersList(),
    );
  }
  // ... autres cas
}

// Liste des dossiers
Widget _buildFoldersList() {
  return ListView.separated(
    itemCount: _folders.length,
    separatorBuilder: (_, __) => const Divider(height: 1),
    itemBuilder: (context, index) {
      final folder = _folders[index];
      return ListTile(
        leading: const Icon(Icons.folder, color: Color(0xFFE67E22)),
        title: Text(folder.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(folder.dateCreated.toLocal().toString().split('.').first,
            style: const TextStyle(color: Color(0xFF999999), fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
      );
    },
  );
}
```

## E. Création d’un dossier côté service (`services/folder_service.dart`)

```dart
Future<Directory> getAppFoldersDirectory() async {
  final directory = await getApplicationDocumentsDirectory();
  final baseDir = Directory('${directory.path}/my_folders');
  if (!await baseDir.exists()) {
    await baseDir.create(recursive: true);
  }
  return baseDir;
}

Future<FolderModel?> createFolder(String folderName) async {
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
}
```

## F. Création d’un dossier côté UI (`mes_dossiers_page.dart` → `_createFolder`)

```dart
Future<void> _createFolder() async {
  final nomDossier = _nomDossierController.text.trim();
  if (nomDossier.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Veuillez entrer un nom de dossier'), backgroundColor: Colors.red),
    );
    return;
  }

  final created = await _folderService.createFolder(nomDossier);
  if (created != null) {
    _nomDossierController.clear();
    if (!mounted) return;
    Navigator.pop(context, true); // Signale au parent la création
  } else {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Erreur lors de la création du dossier'), backgroundColor: Colors.red),
    );
  }
}
```

## G. Retour automatique sur l’onglet "Mes dossiers" (`home_page3.dart` → BottomNav dossier)

```dart
_buildBottomNavItem(
  icon: Icons.folder,
  index: 1,
  onPressed: () async {
    setState(() { _selectedBottomNavIndex = 1; _selectedSegmentIndex = 2; });
    final created = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const MesDossiersPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
    if (created == true && mounted) {
      setState(() { _selectedSegmentIndex = 2; _selectedBottomNavIndex = 1; });
      await _loadFolders();
    }
  },
)
```
