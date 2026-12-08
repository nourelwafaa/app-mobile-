import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lupus_plus/core/constants/app_strings.dart';
import 'package:lupus_plus/core/theme/app_colors.dart';
import 'package:lupus_plus/core/theme/form_style.dart';
import 'package:lupus_plus/models/document_medical.dart';

// Shows one document with its text (used by the doctor and the patient).
class DocumentDetailPage extends StatelessWidget {
  final DocumentMedical document;

  const DocumentDetailPage({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM yyyy', 'fr_FR').format(document.date);
    final texte = (document.contenu ?? '').trim();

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
                    document.titre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.nameText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // "Compte rendu · 7 déc. 2026"
                  Text(
                    '${document.type.label} · $date',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppColors.iconSquare),
                  const SizedBox(height: 14),
                  // The text (selectable so it can be copied), or a message.
                  if (texte.isEmpty)
                    const Text(
                      AppStrings.aucunContenu,
                      style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                    )
                  else
                    SelectableText(
                      texte,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textDark,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}