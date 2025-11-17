import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:photo_view/photo_view.dart';
import 'dart:io';
import '../models/document.dart';

class DocumentViewerPage extends StatefulWidget {
  final DocumentModel document;

  const DocumentViewerPage({super.key, required this.document});

  @override
  State<DocumentViewerPage> createState() => _DocumentViewerPageState();
}

class _DocumentViewerPageState extends State<DocumentViewerPage> {
  int _currentPage = 0;
  int _totalPages = 0;

  late final PdfControllerPinch _pdfController;

  @override
  void initState() {
    super.initState();
    _pdfController = PdfControllerPinch(
      document: PdfDocument.openFile(widget.document.path),
    );
  }

  @override
  void dispose() {
    _pdfController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          widget.document.name,
          style: const TextStyle(fontSize: 16, color: Colors.black),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          if (widget.document.type == 'pdf')
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                '$_currentPage / $_totalPages',
                style: const TextStyle(fontSize: 14, color: Colors.black),
              ),
            ),
        ],
      ),
      body:
          widget.document.type == 'pdf'
              ? _buildPdfViewer()
              : _buildImageViewer(),
    );
  }

  Widget _buildPdfViewer() {
    return PdfViewPinch(
      controller: _pdfController,
      onDocumentLoaded: (doc) {
        setState(() {
          _totalPages = doc.pagesCount;
          _currentPage = 1;
        });
      },
      onPageChanged: (page) {
        setState(() {
          _currentPage = page;
        });
      },
      onDocumentError: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de lecture: $error')),
        );
      },
      backgroundDecoration: const BoxDecoration(color: Colors.white),
    );
  }

  Widget _buildImageViewer() {
    return Center(
      child: PhotoView(
        imageProvider: FileImage(File(widget.document.path)),
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 2,
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        loadingBuilder:
            (context, event) =>
                const Center(child: CircularProgressIndicator()),
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Icon(Icons.error_outline, color: Colors.red, size: 60),
          );
        },
      ),
    );
  }
}
