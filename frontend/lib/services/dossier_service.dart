import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/document_medical.dart';

/// Appels au backend pour le dossier médical (séance 5).
/// Le médecin ajoute les documents (avec un fichier) ; le patient les consulte.
/// Utilise l'ApiClient de AuthProvider (il contient déjà le token).
class DossierService {
  final ApiClient api;
  DossierService(this.api);

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static List<DocumentMedical> _documents(Map<String, dynamic> data) =>
      ((data['documents'] as List?) ?? [])
          .map((d) => DocumentMedical.fromJson(d as Map<String, dynamic>))
          .toList();

  // Adresse complète d'un lien temporaire ("/fichiers/<jeton>" + adresse de l'API)
  static String _urlComplete(Map<String, dynamic> data) =>
      '${ApiClient.baseUrl}${data['chemin']}';

  // ---------- Patient ----------

  /// GET /api/patients/me/documents (du plus récent au plus ancien)
  Future<List<DocumentMedical>> getMesDocuments() async =>
      _documents(await api.get('/patients/me/documents'));

  /// GET /api/patients/me/partages (section « Partagé avec »)
  Future<List<PartageDossier>> getMesPartages() async {
    final data = await api.get('/patients/me/partages');
    return ((data['partages'] as List?) ?? [])
        .map((p) => PartageDossier.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  /// GET /api/patients/me/documents/:id/lien (lien valable 5 minutes)
  Future<String> lienFichierPatient(int documentId) async =>
      _urlComplete(await api.get('/patients/me/documents/$documentId/lien'));

  // ---------- Médecin ----------

  /// GET /api/medecin/patients/:patientId/documents
  Future<List<DocumentMedical>> getDocumentsPatient(int patientId) async =>
      _documents(await api.get('/medecin/patients/$patientId/documents'));

  /// GET /api/medecin/documents/:id/lien (lien valable 5 minutes)
  Future<String> lienFichierMedecin(int documentId) async =>
      _urlComplete(await api.get('/medecin/documents/$documentId/lien'));

  /// POST /api/medecin/patients/:patientId/documents (multipart, avec le fichier)
  Future<void> ajouterDocument({
    required int patientId,
    required String titre,
    required TypeDocument type,
    required DateTime date,
    required Uint8List octets,
    required String nomFichier,
    String? contenu,
  }) async {
    final notes = contenu?.trim() ?? '';
    await api.postMultipart(
      '/medecin/patients/$patientId/documents',
      fields: {
        'titre': titre,
        'type_document': typeVersApi(type),
        'date_document': _date(date),
        if (notes.isNotEmpty) 'contenu': notes,
      },
      fileField: 'fichier',
      bytes: octets,
      filename: nomFichier,
    );
  }
}