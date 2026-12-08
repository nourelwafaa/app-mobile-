import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lupus_plus/core/constants/app_strings.dart';
import 'package:lupus_plus/core/theme/app_colors.dart';
import 'package:lupus_plus/core/theme/form_style.dart';
import 'package:lupus_plus/models/document_medical.dart';
import 'package:lupus_plus/providers/auth_provider.dart';
import 'package:lupus_plus/services/dossier_service.dart';
import 'package:provider/provider.dart';

// Form to add a document (with its file) to a patient.
// Closes with true when saved.
class AddDocumentPage extends StatefulWidget {
  final int patientId;
  final TypeDocument typeInitial; // type preselected in the form

  const AddDocumentPage({
    super.key,
    required this.patientId,
    this.typeInitial = TypeDocument.ordonnance,
  });

  @override
  State<AddDocumentPage> createState() => _AddDocumentPageState();
}

class _AddDocumentPageState extends State<AddDocumentPage> {
  static const int _tailleMax = 10 * 1024 * 1024; // 10 MB
  static const List<String> _extensions = ['pdf', 'jpg', 'jpeg', 'png'];

  final _formKey = GlobalKey<FormState>();

  final _titreCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late TypeDocument _type;
  late DateTime _date;
  PlatformFile? _fichier; // the chosen file

  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _type = widget.typeInitial;
    final n = DateTime.now();
    _date = DateTime(n.year, n.month, n.day);
    _dateCtrl.text = _format(_date);
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _dateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _format(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  // "2.4 Mo" or "380 Ko"
  String _taille(int octets) {
    if (octets >= 1024 * 1024) {
      return '${(octets / (1024 * 1024)).toStringAsFixed(1)} Mo';
    }
    return '${(octets / 1024).ceil()} Ko';
  }

  void _afficherErreur(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texte), backgroundColor: AppColors.danger),
    );
  }

  Future<void> _choisirDate() async {
    final choix = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (choix == null) return;
    setState(() {
      _date = choix;
      _dateCtrl.text = _format(choix);
    });
  }

  // Opens the file picker and checks the format and the size.
  Future<void> _choisirFichier(FormFieldState<PlatformFile> champ) async {
    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _extensions,
        withData: true, // we need the bytes to send the file
      );
      if (r == null || r.files.isEmpty) return; // cancelled
      final f = r.files.first;

      if (!_extensions.contains((f.extension ?? '').toLowerCase())) {
        _afficherErreur(AppStrings.formatNonAccepte);
        return;
      }
      if (f.bytes == null) {
        _afficherErreur(AppStrings.lectureFichierErreur);
        return;
      }
      if (f.size > _tailleMax) {
        _afficherErreur(AppStrings.fichierTropVolumineux);
        return;
      }

      setState(() => _fichier = f);
      champ.didChange(f);
      champ.validate(); // clears the error message
    } catch (_) {
      if (mounted) _afficherErreur(AppStrings.lectureFichierErreur);
    }
  }

  String? _obligatoire(String? v) {
    if (v == null || v.trim().isEmpty) return AppStrings.champObligatoire;
    return null;
  }

  String? _validerNotes(String? v) {
    if ((v?.trim().length ?? 0) > 10000) return AppStrings.texteTropLong;
    return null;
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    final fichier = _fichier;
    if (fichier == null || fichier.bytes == null) return;

    setState(() => _enregistrement = true);

    try {
      // POST /api/medecin/patients/:patientId/documents (multipart)
      await DossierService(context.read<AuthProvider>().api).ajouterDocument(
        patientId: widget.patientId,
        titre: _titreCtrl.text.trim(),
        type: _type,
        date: _date,
        octets: fichier.bytes!,
        nomFichier: fichier.name,
        contenu: _notesCtrl.text,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _enregistrement = false);
      _afficherErreur(e.toString());
      return;
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Widget _espace(Widget champ) {
    return Padding(padding: const EdgeInsets.only(bottom: 22), child: champ);
  }

  // Icon square of the chosen file (PDF or image).
  IconData _iconeFichier(PlatformFile f) {
    return (f.extension ?? '').toLowerCase() == 'pdf'
        ? Icons.picture_as_pdf_outlined
        : Icons.image_outlined;
  }

  // Zone shown while no file is chosen.
  Widget _zoneVide() {
    return const Row(
      children: [
        Icon(Icons.upload_file, size: 30, color: AppColors.primary),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.choisirFichier,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                AppStrings.formatsAcceptes,
                style: TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Zone shown once a file is chosen: name, size, "Changer".
  Widget _zoneFichier(PlatformFile f) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.iconSquare,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_iconeFichier(f), size: 22, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                f.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                _taille(f.size),
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
        const Text(
          AppStrings.changerFichier,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: formAppBar(AppStrings.nouveauDocumentTitre),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              _espace(
                TextFormField(
                  controller: _titreCtrl,
                  validator: _obligatoire,
                  textInputAction: TextInputAction.next,
                  style: formTextStyle,
                  decoration: formDecoration(
                    AppStrings.titreDocument,
                    Icons.description_outlined,
                  ),
                ),
              ),
              _espace(
                DropdownButtonFormField<TypeDocument>(
                  initialValue: _type,
                  isExpanded: true,
                  style: formTextStyle,
                  decoration: formDecoration(
                    AppStrings.typeDocument,
                    Icons.folder_outlined,
                  ),
                  items: TypeDocument.values
                      .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                      .toList(),
                  onChanged: (v) => _type = v ?? TypeDocument.ordonnance,
                ),
              ),
              _espace(
                TextFormField(
                  controller: _dateCtrl,
                  readOnly: true,
                  onTap: _choisirDate,
                  style: formTextStyle,
                  decoration: formDecoration(
                    AppStrings.date,
                    Icons.calendar_today_outlined,
                  ),
                ),
              ),

              // The file (required).
              _espace(
                FormField<PlatformFile>(
                  validator: (_) =>
                      _fichier == null ? AppStrings.fichierObligatoire : null,
                  builder: (champ) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _choisirFichier(champ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: champ.hasError
                                  ? AppColors.danger
                                  : (_fichier == null
                                      ? AppColors.primary
                                      : AppColors.iconSquare),
                              width: _fichier == null ? 1.5 : 1,
                            ),
                          ),
                          child: _fichier == null
                              ? _zoneVide()
                              : _zoneFichier(_fichier!),
                        ),
                      ),
                      if (champ.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 12),
                          child: Text(
                            champ.errorText!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Notes (optional).
              _espace(
                TextFormField(
                  controller: _notesCtrl,
                  validator: _validerNotes,
                  minLines: 3,
                  maxLines: 8,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  style: formTextStyle.copyWith(fontWeight: FontWeight.w500),
                  decoration: formDecoration(
                    AppStrings.notesOptionnel,
                    Icons.notes,
                  ).copyWith(alignLabelWithHint: true),
                ),
              ),
              const SizedBox(height: 6),
              ElevatedButton(
                onPressed: _enregistrement ? null : _enregistrer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  elevation: 0,
                ),
                child: _enregistrement
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        AppStrings.ajouter,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}