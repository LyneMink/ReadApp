import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../services/document_service.dart';
import '../models/document.dart';
import 'document_viewer_page.dart';
import 'mes_dossiers_page.dart';
import '../services/folder_service.dart';
import '../models/folder.dart';
//import 'home_page2.dart';

class HomePage3 extends StatefulWidget {
  const HomePage3({super.key});

  @override
  State<HomePage3> createState() => _HomePage3State();
}

class _HomePage3State extends State<HomePage3>
    with SingleTickerProviderStateMixin {
  // Contrôleur d'animation pour l'AppBar
  late final AnimationController _appBarController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  // État de sélection
  int _selectedSegmentIndex = 0;
  int _selectedBottomNavIndex = 0;

  // Documents et service
  final DocumentService _documentService = DocumentService();
  List<DocumentModel> _documents = [];
  bool _isLoadingDocs = false;

  // Dossiers et service
  final FolderService _folderService = FolderService();
  List<FolderModel> _folders = [];
  bool _isLoadingFolders = false;

  @override
  void initState() {
    super.initState();

    // Animations d'entête
    _appBarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _appBarController, curve: Curves.easeOut),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _appBarController,
      curve: Curves.easeIn,
    );
    _appBarController.forward();

    // Charger les documents au démarrage
    _loadDocuments();
    _loadFolders();
  }

  @override
  void dispose() {
    _appBarController.dispose();
    super.dispose();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoadingDocs = true);
    final docs = await _documentService.getAllDocuments();
    if (!mounted) return;
    setState(() {
      _documents = docs..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
      _isLoadingDocs = false;
    });
  }

  Future<void> _loadFolders() async {
    setState(() => _isLoadingFolders = true);
    final items = await _folderService.getAllFolders();
    if (!mounted) return;
    setState(() {
      _folders = items;
      _isLoadingFolders = false;
    });
  }

  Future<void> _onAddPressed() async {
    // Sélection d'un fichier (image ou pdf)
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

  void _onSegmentChanged(int index) {
    setState(() {
      _selectedSegmentIndex = index;
    });
  }

  String _getEmptyStateText() {
    switch (_selectedSegmentIndex) {
      case 0:
        return "Aucun fichier pour l'instant. Ajoutez-en avec le +";
      case 1:
        return "Aucun élément récent.";
      case 2:
        return "Aucun dossier pour l'instant.";
      default:
        return "";
    }
  }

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
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DocumentViewerPage(document: doc),
              ),
            );
          },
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
                    child:
                        isPdf
                            ? Container(
                              color: const Color(0xFFF4F4F4),
                              child: const Center(
                                child: Icon(
                                  Icons.picture_as_pdf,
                                  color: Colors.red,
                                  size: 64,
                                ),
                              ),
                            )
                            : Image.file(
                              File(doc.path),
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) => Container(
                                    color: const Color(0xFFF4F4F4),
                                    child: const Center(
                                      child: Icon(
                                        Icons.broken_image,
                                        color: Colors.grey,
                                        size: 48,
                                      ),
                                    ),
                                  ),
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
                      Text(
                        doc.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doc.formattedSize,
                        style: TextStyle(
                          color: Colors.black.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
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

  Widget _buildFoldersList() {
    return ListView.separated(
      itemCount: _folders.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final folder = _folders[index];
        return ListTile(
          leading: const Icon(Icons.folder, color: Color(0xFFE67E22)),
          title: Text(
            folder.name,
            style: const TextStyle(color: Color(0xFF333333), fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            folder.dateCreated.toLocal().toString().split('.').first,
            style: const TextStyle(color: Color(0xFF999999), fontSize: 12),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        );
      },
    );
  }

  // ==================== CONSTRUCTION DE L'APPBAR ====================
  Widget _buildAppBar() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA), // Gris clair pour l'AppBar
            borderRadius: BorderRadius.circular(5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.26),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Première ligne : Logo et icône de recherche
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 10.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Logo à gauche avec Hero animation
                    Hero(
                      tag: 'logo_hero',
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 50,
                          maxHeight: 50,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/logo 2.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              // Fallback si l'image n'existe pas
                              return const Icon(
                                Icons.picture_in_picture,
                                size: 40,
                                color: Color(0xFFE67E22),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    // Icône de recherche à droite
                    // IconButton(
                    //   icon: const Icon(
                    //     Icons.search,
                    //     color: Color(0xFF333333),
                    //     size: 28,
                    //   ),
                    //   onPressed: () {
                    //     // Action de recherche à implémenter
                    //     print('Recherche cliquée');
                    //   },
                    // ),
                  ],
                ),
              ),

              // Deuxième ligne : Contrôle segmenté intégré dans l'AppBar
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  right: 16.0,
                  bottom: 0.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    // Segment 1 : Mes fichiers
                    _buildSegmentItem(
                      label: 'Mes fichiers',
                      index: 0,
                      isSelected: _selectedSegmentIndex == 0,
                    ),

                    // Segment 2 : Recent
                    _buildSegmentItem(
                      label: 'Recent',
                      index: 1,
                      isSelected: _selectedSegmentIndex == 1,
                    ),

                    // Segment 3 : Mes dossiers
                    _buildSegmentItem(
                      label: 'Mes dossiers',
                      index: 2,
                      isSelected: _selectedSegmentIndex == 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== CONSTRUCTION D'UN ITEM DU CONTRÔLE SEGMENTÉ ====================
  // Construction d'un item du contrôle segmenté
  Widget _buildSegmentItem({
    required String label,
    required int index,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _onSegmentChanged(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Label du segment
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color:
                  isSelected
                      ? const Color(0xFFE67E22) // Orange si sélectionné
                      : Colors.black.withOpacity(0.45), // Noir avec opacité 45%
            ),
          ),

          const SizedBox(height: 0), // Espace réduit entre le texte et la barre
          // Barre indicatrice sous le label
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: isSelected ? 60 : 0, // Largeur de la barre
            height: 4, // Hauteur de la barre
            decoration: BoxDecoration(
              color: const Color(0xFFE67E22), // Orange
              borderRadius: BorderRadius.circular(16), // Bords arrondis
            ),
          ),
        ],
      ),
    );
  }

  // ==================== CONSTRUCTION DU BODY ====================
  Widget _buildBody() {
    final isMesFichiers = _selectedSegmentIndex == 0;
    final isMesDossiers = _selectedSegmentIndex == 2;

    if (isMesFichiers) {
      if (_isLoadingDocs) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_documents.isNotEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: _buildFilesGrid(),
        );
      }
    }

    if (isMesDossiers) {
      if (_isLoadingFolders) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_folders.isNotEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
          child: _buildFoldersList(),
        );
      }
    }

    return Container(
      // Fond blanc pour le corps de la page
      color: const Color(0xFFFFFFFF),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Image illustrative - État vide (aucun document)
              // Pour changer l'image : remplacez 'assets/document.png' par le chemin de votre image
              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    // L'image s'adapte à la taille de l'écran
                    maxHeight:
                        MediaQuery.of(context).size.height *
                        0.85, // Max 25% de la hauteur
                    maxWidth:
                        MediaQuery.of(context).size.width *
                        0.95, // Max 50% de la largeur
                  ),
                  child: Image.asset(
                    'assets/document.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      // Fallback si l'image n'existe pas
                      return const Icon(
                        Icons.description_outlined,
                        size: 120,
                        color: Color(0xFFCCCCCC),
                      );
                    },
                  ),
                ),
              ),

              // Espacement entre l'image et le texte
              const SizedBox(height: 12),

              // Texte dynamique selon le segment sélectionné
              // Le texte change automatiquement quand on clique sur un segment
              Text(
                _getEmptyStateText(), // Texte dynamique selon le segment
                textAlign: TextAlign.center,
                style: GoogleFonts.chelseaMarket(
                  fontSize: 20,
                  fontWeight: FontWeight.w400, // Normal
                  color: Colors.black.withOpacity(0.5), // Noir avec opacité 50%
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Construction d'un item de la bottom nav bar (style contrôle segmenté)
  Widget _buildBottomNavItem({
    required IconData icon,
    required int index,
    required VoidCallback onPressed,
    String? badge,
  }) {
    final bool isSelected = _selectedBottomNavIndex == index;
    final Color iconColor =
        isSelected ? const Color(0xFFE67E22) : const Color(0xFF999999);
    final Color badgeColor =
        isSelected ? const Color(0xFFE67E22) : const Color(0xFF666666);

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      //taille des box pour les boutons
      child: SizedBox(
        width: 52, // Largeur fixe pour uniformiser
        height: 52, // Hauteur fixe pour uniformiser
        //  child: Stack(
        //   clipBehavior: Clip.none,
        //   alignment: Alignment.center,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Icône
            Icon(
              icon,
              color: iconColor,
              size: 28, // Taille uniforme pour toutes les icônes
            ),

            // Badge "NEW" en haut à droite
            if (badge != null)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 7,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==================== CONSTRUCTION DE LA BOTTOMNAVIGATIONBAR ====================
  Widget _buildBottomNavigationBar() {
    return Container(
      // padding: EdgeInsets.only(
      //   bottom: MediaQuery.of(context).padding.bottom, // Ajoute un padding pour éviter le chevauchement
      // ),
      decoration: BoxDecoration(
        //color: const Color(0xFFFFFFFF),
        //height = 300,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        child: BottomAppBar(
          color: const Color.fromARGB(255, 255, 255, 255),
          elevation: 0,
          shape: const CircularNotchedRectangle(),
          notchMargin: 5.0,
          child: Container(
            height: 65,
            //crossAxisAlignment: CrossAxisAlignment.center,
            //mainAxisAlignment: MainAxisAlignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.center, // Centre verticalement
              children: [
                // Icône 1 - Document → Mes fichiers
                _buildBottomNavItem(
                  icon: Icons.description,
                  index: 0,
                  onPressed: () {
                    setState(() {
                      _selectedBottomNavIndex = 0;
                      _selectedSegmentIndex = 0; // Renvoi vers "Mes fichiers"
                    });
                    print('Documents cliqué - Renvoi vers Mes fichiers');
                  },
                ),

                // Icône 2 - Nouveau dossier avec badge "NEW"
                _buildBottomNavItem(
                  icon: Icons.folder,
                  index: 1,
                  //badge: 'NEW',
                  onPressed: () async {
                    setState(() {
                      _selectedBottomNavIndex = 1;
                      _selectedSegmentIndex = 2;
                    });
                    // Navigation vers la page "Mes Dossiers" avec animation slide
                    final created = await Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            const MesDossiersPage(),
                        transitionsBuilder: (
                          context,
                          animation,
                          secondaryAnimation,
                          child,
                        ) {
                          const begin = Offset(1.0, 0.0); // Slide depuis la droite
                          const end = Offset.zero;
                          const curve = Curves.easeInOut;

                          var tween = Tween(
                            begin: begin,
                            end: end,
                          ).chain(CurveTween(curve: curve));
                          var offsetAnimation = animation.drive(tween);

                          return SlideTransition(
                            position: offsetAnimation,
                            child: child,
                          );
                        },
                        transitionDuration: const Duration(milliseconds: 400),
                      ),
                    );
                    if (created == true && mounted) {
                      setState(() {
                        _selectedSegmentIndex = 2;
                        _selectedBottomNavIndex = 1;
                      });
                      await _loadFolders();
                    }
                  },
                ),

                // Espace vide au centre pour le FAB
                const SizedBox(width: 60),

                // Icône 3 - Espace vide (pour symétrie)
                const SizedBox(width: 36),

                // Icône 4 - Paramètres
                // _buildBottomNavItem(
                //   icon: Icons.settings,
                //   index: 2,
                //   onPressed: () {
                //     setState(() {
                //       _selectedBottomNavIndex = 2;
                //     });
                //     print('Paramètres cliqué');
                //   },
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== BUILD PRINCIPAL ====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Fond blanc pur pour toute la page
      backgroundColor: const Color(0xFFFFFFFF),

      // Évite que le clavier ne redimensionne la page
      resizeToAvoidBottomInset: false,

      // Corps de la page avec SafeArea (seulement en haut, pas en bas)
      body: SafeArea(
        bottom: false, // Ne pas appliquer SafeArea en bas
        child: Column(
          children: [
            // ========== HEADER : AppBar personnalisée avec contrôle segmenté intégré ==========
            _buildAppBar(),

            // ========== BODY : Contenu principal de la page ==========
            Expanded(child: _buildBody()),
          ],
        ),
      ),

      // ========== FOOTER : BottomNavigationBar ==========
      bottomNavigationBar: _buildBottomNavigationBar(),

      // ========== FLOATING ACTION BUTTON : Bouton central orange ==========
      floatingActionButton: Container(
        //creation du bouton orange
        width: 65,
        height: 65,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFE67E22), // Orange uni
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.16), // Noir avec opacité 16%
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        // ===================================================
        child: FloatingActionButton(
          onPressed: _onAddPressed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(
            Icons.add,
            size: 30,
            color: Colors.white, // Icône blanche
          ),
        ),
      ),

      // Position du FAB au centre de la BottomNavigationBar
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
