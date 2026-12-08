import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lupus_plus/core/api_client.dart';
import 'package:lupus_plus/core/constants/app_strings.dart';
import 'package:lupus_plus/core/theme/app_colors.dart';
import 'package:lupus_plus/core/theme/form_style.dart';
import 'package:lupus_plus/models/document_medical.dart';
import 'package:url_launcher/url_launcher.dart';

// Shows one document: title, file (preview for images + "Ouvrir le fichier") and notes.
// Used by the doctor and the patient: the caller gives the function that asks
// the server for a fresh temporary link (it is valid only 5 minutes).
class DocumentDetailPage extends StatefulWidget {
  final DocumentMedical document;
  final Future<String> Function() obtenirLien;

  const DocumentDetailPage({
    super.key,
    required this.document,
    required this.obtenirLien,
  });

  @override
  State<DocumentDetailPage> createState() => _DocumentDetailPageState();
}

class _DocumentDetailPageState extends State<DocumentDetailPage> {
  String? _urlApercu; // temporary link used for the inline image preview
  bool _ouverture = false; // true while the link is being requested

  DocumentMedical get _d => widget.document;

  @override
  void initState() {
    super.initState();
    if (_d.aFichier && _d.estImage) _chargerApercu();
  }

  // Asks for a link and shows the image inline (no message if it fails).
  Future<void> _chargerApercu() async {
    try {
      final url = await widget.obtenirLien();
      if (!mounted) return;
      setState(() => _urlApercu = url);
    } catch (_) {
      // The "Ouvrir le fichier" button still works.
    }
  }

  void _afficherErreur(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texte), backgroundColor: AppColors.danger),
    );
  }

  // Asks for a fresh link and opens it in the browser or the PDF app.
  Future<void> _ouvrir() async {
    setState(() => _ouverture = true);
    try {
      final url = await widget.obtenirLien();
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) _afficherErreur(AppStrings.ouvertureErreur);
    } catch (e) {
      if (mounted) {
        _afficherErreur(e is ApiException ? e.message : AppStrings.ouvertureErreur);
      }
    } finally {
      if (mounted) setState(() => _ouverture = false);
    }
  }

  // Small grey section title.
  Widget _titreSection(String texte) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        texte,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  // File card + image preview + "Ouvrir le fichier" button.
  Widget _blocFichier() {
    final nom = (_d.fichierNom ?? '').isEmpty ? AppStrings.fichierJoint : _d.fichierNom!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.iconSquare),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.iconSquare,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _d.estPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      _d.estPdf ? 'PDF' : 'Image',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Inline preview for images.
        if (_urlApercu != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              _urlApercu!,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progression) {
                if (progression == null) return child;
                return const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, erreur, trace) => const SizedBox.shrink(),
            ),
          ),
        ],

        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _ouverture ? null : _ouvrir,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
              side: const BorderSide(color: AppColors.primary),
            ),
            icon: _ouverture
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.open_in_new, size: 18),
            label: const Text(
              AppStrings.ouvrirFichier,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy', 'fr_FR').format(_d.date);
    final notes = (_d.contenu ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: formAppBar(AppStrings.detailDocument),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.iconSquare),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title.
                  Text(
                    _d.titre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.nameText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // "Compte rendu · 7 déc. 2026"
                  Text(
                    '${_d.type.label} · $date',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppColors.iconSquare),
                  const SizedBox(height: 14),

                  // The file, or a message for the oldest (text-only) documents.
                  _titreSection(AppStrings.fichierJoint),
                  if (_d.aFichier)
                    _blocFichier()
                  else
                    const Text(
                      AppStrings.aucunFichier,
                      style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                    ),

                  // The notes, if any (selectable so they can be copied).
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: AppColors.iconSquare),
                    const SizedBox(height: 14),
                    _titreSection(AppStrings.notes),
                    SelectableText(
                      notes,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}