import 'package:flutter/foundation.dart';
import '../models/models.dart'; // AppUser (the logged-in account)

// Les vraies données du médecin viennent du backend : espace_medecin_service.dart,
// agenda_service.dart, messages_service.dart…
// Ce fichier garde seulement ce qui est partagé entre les écrans médecin :
//   - les ValueNotifier qui font recharger les écrans après un changement ;
//   - la demande « ouvrir l'Agenda sur tel jour » ;
//   - la photo de profil (locale, gardée en mémoire pendant la session).

// A request to show a given day in the Agenda (a new object each time,
// so listeners are notified even when the day is the same as before).
class DemandeJour {
  final DateTime jour;

  DemandeJour(this.jour);
}

class MedecinService {
  // Incremented each time an appointment changes, so the Agenda reloads
  // even when the change was made from another screen.
  static final ValueNotifier<int> rdvChanged = ValueNotifier<int>(0);
  // Incremented each time a message is sent or read, so the lists reload.
  static final ValueNotifier<int> messagesChanged = ValueNotifier<int>(0);
  // Incremented each time a patient is added, so the lists and counters reload.
  static final ValueNotifier<int> patientsChanged = ValueNotifier<int>(0);
  // Incremented each time an alert is handled, so the lists and counters reload.
  static final ValueNotifier<int> alertesChanged = ValueNotifier<int>(0);
  // Incremented each time a notification is read.
  static final ValueNotifier<int> notificationsChanged = ValueNotifier<int>(0);

  // Set by the Accueil/Notifications to open the Agenda on a given day.
  static final ValueNotifier<DemandeJour?> agendaJour =
      ValueNotifier<DemandeJour?>(null);

  // ---------- Profile photo (kept in memory for the session) ----------

  static Uint8List? _photo;
  static String? _photoEmail; // account the photo belongs to

  // The photo of this account, or null.
  Uint8List? getPhoto(AppUser user) => _photoEmail == user.email ? _photo : null;

  // Saves the photo (null removes it).
  void setPhoto(AppUser user, Uint8List? octets) {
    _photo = octets;
    _photoEmail = octets == null ? null : user.email;
  }
}
