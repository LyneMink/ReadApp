import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'mes_dossiers_page.dart';
import 'document_viewer_page.dart';
import '../services/document_service.dart';
import '../models/document.dart';

class HomePage3 extends StatefulWidget {
  const HomePage3({super.key});

  @override
  State<HomePage3> createState() => _HomePage3State();
}

class _HomePage3State extends State<HomePage3>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  int _selectedSegmentIndex = 0;
  int _selectedBottomNavIndex = 0;

  // NOUVEAU : Service de gestion des documents
  final DocumentService _documentService = DocumentService();
  List<DocumentModel> _documents = [];
  List<DocumentModel> _recentDocuments = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    Future.delayed(const Duration(milliseconds: 50), () {
      if (mounted) {
        _animationController.forward();
      }
    });

    // NOUVEAU : Charger les documents au démarrage
    _loadDocuments();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // NOUVEAU : Charger les documents depuis le stockage
  Future<void> _loadDocuments() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final allDocs = await _documentService.getAllDocuments();
      final recentDocs = await _documentService.getRecentDocuments();

      setState(() {
        _documents = allDocs;
        _recentDocuments = recentDocs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('Erreur lors du chargement des documents: $e');
    }
  }

  void _onSegmentChanged(int index) {
    setState(() {
      _selectedSegmentIndex = index;
    });
  }

  // MODIFIÉ : Nouvelle fonction pour ajouter et sauvegarder un document
  Future<void> _onAddPressed() async {
    print('🔵 [DEBUG] button + cliquer');
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
        allowMultiple: false,
        withData: false,
      );
      print('🔵 [DEBUG] FilePicker result: $result');

      if (!mounted) return;

      if (result == null) {
        print('⚠️[bebug] selection annulee');
        return;
      }

      final file = result.files.single;
      final fileName = file.name;
      final filePath = file.path;

      print('🔵 [DEBUG] Fichier: $fileName');
      print('🔵 [DEBUG] Chemin: $filePath');

      if (filePath == null) {
        print('❌ [DEBUG] Chemin de fichier null');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'accéder au fichier')),
        );
        return;
      }

      // Afficher un indicateur de chargement
      setState(() {
        _isLoading = true;
      });

      print('🔵[DEBUG] Début sauvegarde...');

      // Sauvegarder le document
      final document = await _documentService.saveDocument(
        File(filePath),
        fileName,
      );
      print('🔵 [DEBUG] Document sauvegardé: $document');

      setState(() {
        _isLoading = false;
      });

      if (document != null) {
        print('✅ [DEBUG] Document créé avec succès: ${document.path}');

        // Recharger la liste des documents
        await _loadDocuments();

        print('🔵 [DEBUG] Nombre de documents: ${_documents.length}');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Document ajouté: $fileName'),
              backgroundColor: const Color(0xFFE67E22),
            ),
          );
        }
      } else {
        print(' ❌[DEBUG] Échec de la sauvegarde');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erreur lors de l\'ajout du document'),
            ),
          );
        }
      }
    } catch (e, stackTrace) {
      print('❌ [DEBUG] ERREUR: $e');
      print('❌ [DEBUG] Stack: $stackTrace');

      setState(() {
        _isLoading = false;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de la sélection du fichier')),
      );
      print('Erreur FilePicker: $e');
    }
  }

  // NOUVEAU : Ouvrir un document pour lecture
  void _openDocument(DocumentModel document) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentViewerPage(document: document),
      ),
    );
  }

  // NOUVEAU : Supprimer un document
  Future<void> _deleteDocument(DocumentModel document) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Supprimer le document'),
            content: Text(
              'Voulez-vous vraiment supprimer "${document.name}" ?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annuler'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Supprimer'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      final success = await _documentService.deleteDocument(document);

      if (success) {
        await _loadDocuments();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Document supprimé'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _getEmptyStateText() {
    switch (_selectedSegmentIndex) {
      case 0:
        return 'Aucun document importé';
      case 1:
        return 'Aucun document récent';
      case 2:
        return 'Aucun dossier créé';
      default:
        return 'Aucun document importé';
    }
  }

  Widget _buildAppBar() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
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
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 10.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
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
                    IconButton(
                      icon: const Icon(
                        Icons.search,
                        color: Color(0xFF333333),
                        size: 28,
                      ),
                      onPressed: () {
                        print('Recherche cliquée');
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  right: 16.0,
                  bottom: 0.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSegmentItem(
                      label: 'Mes fichiers',
                      index: 0,
                      isSelected: _selectedSegmentIndex == 0,
                    ),
                    _buildSegmentItem(
                      label: 'Recent',
                      index: 1,
                      isSelected: _selectedSegmentIndex == 1,
                    ),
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
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color:
                  isSelected
                      ? const Color(0xFFE67E22)
                      : Colors.black.withOpacity(0.45),
            ),
          ),
          const SizedBox(height: 0),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: isSelected ? 60 : 0,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE67E22),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ],
      ),
    );
  }

  // NOUVEAU : Construire une carte de document
  Widget _buildDocumentCard(DocumentModel document) {
    return GestureDetector(
      onTap: () => _openDocument(document),
      onLongPress: () => _deleteDocument(document),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Thumbnail du document
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child:
                    document.type == 'pdf'
                        ? const Icon(
                          Icons.picture_as_pdf,
                          size: 60,
                          color: Color(0xFFE67E22),
                        )
                        : ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                          child: Image.file(
                            File(document.path),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.image,
                                size: 60,
                                color: Color(0xFFE67E22),
                              );
                            },
                          ),
                        ),
              ),
            ),
            // Informations du document
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${document.formattedSize} • ${DateFormat('dd/MM/yyyy').format(document.dateAdded)}',
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MODIFIÉ : Nouveau body avec grille de documents
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFE67E22)),
      );
    }

    // Déterminer quelle liste afficher
    List<DocumentModel> documentsToShow;
    if (_selectedSegmentIndex == 0) {
      documentsToShow = _documents;
    } else if (_selectedSegmentIndex == 1) {
      documentsToShow = _recentDocuments;
    } else {
      // Pour "Mes dossiers", afficher l'état vide pour l'instant
      documentsToShow = [];
    }

    // Si aucun document, afficher l'état vide
    if (documentsToShow.isEmpty) {
      return Container(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.85,
                      maxWidth: MediaQuery.of(context).size.width * 0.95,
                    ),
                    child: Image.asset(
                      'assets/document.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.description_outlined,
                          size: 120,
                          color: Color(0xFFCCCCCC),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _getEmptyStateText(),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.chelseaMarket(
                    fontSize: 20,
                    fontWeight: FontWeight.w400,
                    color: Colors.black.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Afficher la grille de documents
    return Container(
      color: const Color(0xFFFFFFFF),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.75,
          ),
          itemCount: documentsToShow.length,
          itemBuilder: (context, index) {
            return _buildDocumentCard(documentsToShow[index]);
          },
        ),
      ),
    );
  }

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
      child: SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Icon(icon, color: iconColor, size: 28),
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

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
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
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildBottomNavItem(
                  icon: Icons.description,
                  index: 0,
                  onPressed: () {
                    setState(() {
                      _selectedBottomNavIndex = 0;
                      _selectedSegmentIndex = 0;
                    });
                  },
                ),
                _buildBottomNavItem(
                  icon: Icons.folder,
                  index: 1,
                  onPressed: () {
                    setState(() {
                      _selectedBottomNavIndex = 1;
                      _selectedSegmentIndex = 2;
                    });
                    Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder:
                            (context, animation, secondaryAnimation) =>
                                const MesDossiersPage(),
                        transitionsBuilder: (
                          context,
                          animation,
                          secondaryAnimation,
                          child,
                        ) {
                          const begin = Offset(1.0, 0.0);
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
                  },
                ),
                const SizedBox(width: 60),
                const SizedBox(width: 36),
                _buildBottomNavItem(
                  icon: Icons.settings,
                  index: 2,
                  onPressed: () {
                    setState(() {
                      _selectedBottomNavIndex = 2;
                    });
                    print('Paramètres cliqué');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [_buildAppBar(), Expanded(child: _buildBody())],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
      floatingActionButton: Container(
        width: 65,
        height: 65,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFE67E22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.16),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: _onAddPressed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, size: 30, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
