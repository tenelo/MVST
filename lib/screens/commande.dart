// ignore_for_file: use_build_context_synchronously

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mvst/bloc/bloc.dart';
import 'package:mvst/bloc/event.dart';
import 'package:mvst/authentification/pin_unlock.dart';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/screens/choixPlace.dart';
import 'package:mvst/screens/choixPlaceVip.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/services/api_client.dart';

String? dateFormatee, idMois, idMoisAnnee, idAnnee;

// Texte foncé sur bouton jaune MVST.
const Color _texteSurJaune = Color(0xFF13120A);

class Commande extends StatefulWidget {
  const Commande({
    super.key,
    required this.idUtilisateur,
    required this.nom,
    required this.prenoms,
    required this.telephone,
    required this.prixDuBillet,
    required this.depart,
    required this.destination,
    this.typeVoyage = 'standard',
    this.ongletOrigine = 0,
  });

  final String? idUtilisateur;
  final String? nom;
  final String? prenoms;
  final String? telephone;
  final String depart;
  final String destination;
  final int prixDuBillet;
  final String typeVoyage;
  final int ongletOrigine;

  @override
  _CommandeState createState() => _CommandeState();
}

class _CommandeState extends State<Commande> {
  final TextEditingController nomController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  DateTime? dateChoisie;
  late DateTime premiereDate;
  late DateTime deuxiemeDate;
  String? heureDeDepart;
  List<String> listeHeures = [];
  bool _isLoading = false;
  final formKey = GlobalKey<FormState>();

  bool get _isVip => widget.typeVoyage == 'vip';

  // Accent du parcours : jaune pour VIP, bleu clair pour standard.
  Color get _accent => _isVip ? Nuit.jaune : Nuit.bleuClair;
  Color get _fondBouton => _isVip ? Nuit.jaune : Nuit.bleuMvst;
  Color get _texteBouton => _isVip ? _texteSurJaune : Colors.white;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _afficherConfirmation();
    });
    _initialiserForm();
    _recupHeuresDeDeparts();
  }

  @override
  void dispose() {
    nomController.dispose();
    contactController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _appliquerNbJours(int nbJours) {
    final now = DateTime.now();
    if (mounted) {
      setState(() {
        deuxiemeDate = DateTime.utc(now.year, now.month, now.day + nbJours);
      });
    }
  }

  Future<void> _chargerNbJours() async {
    try {
      final response = await ApiClient.instance.post(
        'datesDisponibles.php',
        body: {'action': 'lire'},
        timeout: const Duration(seconds: 8),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _appliquerNbJours((data['nbJours'] as num?)?.toInt() ?? 6);
        }
      }
    } catch (_) {
      // Fallback déjà initialisé à +6 dans _initialiserForm
    }
  }

  void _initialiserForm() {
    final now = DateTime.now();
    premiereDate = DateTime.utc(now.year, now.month, now.day + 1);
    deuxiemeDate = DateTime.utc(now.year, now.month, now.day + 6); // fallback
    nomController.text = "${widget.nom!} ${widget.prenoms!}";
    contactController.text = widget.telephone!;
    listeDeVerification.clear();
    listeDesPlacesOccupees.clear();
    _chargerNbJours(); // mise à jour asynchrone depuis le serveur
  }

  // Dialog de confirmation du trajet.
  void _afficherConfirmation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            decoration: BoxDecoration(
              color: Nuit.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Nuit.bordure),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _accent.withValues(alpha: 0.12),
                    border: Border.all(color: _accent.withValues(alpha: 0.45)),
                  ),
                  child: Icon(
                    _isVip
                        ? Icons.workspace_premium_outlined
                        : Icons.directions_bus_outlined,
                    color: _accent,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Confirmez votre trajet', style: Nuit.titre(19)),
                const SizedBox(height: 20),
                _buildInfoRow(Icons.my_location, 'Départ', widget.depart),
                const SizedBox(height: 10),
                _buildInfoRow(
                  Icons.location_on_outlined,
                  'Destination',
                  widget.destination,
                ),
                const SizedBox(height: 10),
                _buildInfoRow(
                  Icons.confirmation_number_outlined,
                  'Tarif',
                  '${widget.prixDuBillet} FCFA',
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Nuit.texteDoux,
                          side: BorderSide(color: Nuit.voile(0.25)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'Annuler',
                          style: Nuit.corps(15, couleur: Nuit.texteDoux),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _fondBouton,
                          foregroundColor: _texteBouton,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          'Confirmer',
                          style: Nuit.corps(
                            15,
                            poids: FontWeight.w700,
                            couleur: _texteBouton,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Nuit.carte,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Nuit.bordure),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 18),
          const SizedBox(width: 10),
          Text(label.toUpperCase(), style: Nuit.mono(10.5, Nuit.etiquette)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: Nuit.corps(14, poids: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _selectionDate(BuildContext context) async {
    try {
      DateTime? choixDeDate = await showDatePicker(
        context: context,
        firstDate: premiereDate,
        lastDate: deuxiemeDate,
        builder: (context, child) {
          return Theme(
            data: (Nuit.sombre ? ThemeData.dark() : ThemeData.light()).copyWith(
              colorScheme:
                  (Nuit.sombre
                          ? const ColorScheme.dark()
                          : const ColorScheme.light())
                      .copyWith(
                        primary: _fondBouton,
                        onPrimary: _texteBouton,
                        surface: Nuit.surface,
                        onSurface: Nuit.texte,
                      ),
              datePickerTheme: DatePickerThemeData(
                backgroundColor: Nuit.surface,
                headerBackgroundColor: Nuit.surface,
                headerForegroundColor: Nuit.texte,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return _texteBouton;
                  }
                  if (states.contains(WidgetState.disabled)) {
                    return Nuit.voile(0.25);
                  }
                  return Nuit.texte;
                }),
                dayStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                // Couleur du cercle de sélection
                dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return _fondBouton;
                  }
                  return null;
                }),
                // Cercle avec bordure colorée pour les dates actives
                dayShape: WidgetStateProperty.resolveWith((states) {
                  if (!states.contains(WidgetState.disabled) &&
                      !states.contains(WidgetState.selected)) {
                    return CircleBorder(
                      side: BorderSide(color: _accent, width: 1.8),
                    );
                  }
                  return const CircleBorder();
                }),
                cancelButtonStyle: TextButton.styleFrom(
                  foregroundColor: Nuit.texteDoux,
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                ),
                confirmButtonStyle: TextButton.styleFrom(
                  foregroundColor: _accent,
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              dialogTheme: DialogThemeData(backgroundColor: Nuit.surface),
            ),
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(0.80)),
              child: child!,
            ),
          );
        },
      );
      if (choixDeDate != null) {
        setState(() {
          _dateController.text = DateFormat(
            'EEEE d MMMM y',
            'fr_FR',
          ).format(choixDeDate);
          dateFormatee = DateFormat(
            'EEEE_d_MMMM_y',
            'fr_FR',
          ).format(choixDeDate);
          idMois = DateFormat('MMMM', 'fr_FR').format(choixDeDate);
          idMoisAnnee = DateFormat('MMMM_y', 'fr_FR').format(choixDeDate);
          idAnnee = DateFormat('y', 'fr_FR').format(choixDeDate);
        });
      }
    } catch (error) {}
  }

  /// documentId du premier car non plein, ou null en cas d'échec.
  Future<String?> _resoudreCar({
    required String depart,
    required String destination,
    required String dateResolue,
    required String heureResolue,
    required String type,
  }) async {
    try {
      final response = await ApiClient.instance.post(
        'resoudreCar.php',
        body: {
          'depart': depart,
          'destination': destination,
          'date': dateResolue,
          'heure': heureResolue,
          'type': type,
        },
        timeout: const Duration(seconds: 8),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true && data['documentId'] != null) {
        return data['documentId'].toString();
      }
    } catch (_) {
      // repli silencieux : car 1
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final counterBloc = BlocProvider.of<BlocCompteur>(context);
    final double screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            FocusScope.of(context).unfocus();
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: Nuit.fond,
          // Le trajet et le prix sont dans la carte ci-dessous.
          appBar: Nuit.barre(
            couleurIcones: _accent,
            titre: Text(
              'MVST',
              style: GoogleFonts.sora(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
                color: _accent,
              ),
            ),
          ),
          body: Stack(
            children: [
              const LueurNuit(),
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCarteTrajet(screenWidth),
                      const SizedBox(height: 22),
                      Text(
                        'INFORMATIONS DU PASSAGER',
                        style: Nuit.mono(11, Nuit.etiquette),
                      ),
                      const SizedBox(height: 12),
                      _buildChamp(
                        controller: nomController,
                        label: 'Nom et Prénoms',
                        icone: Icons.person_outline,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer votre nom';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildChamp(
                        controller: contactController,
                        label: 'Contact',
                        icone: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer votre contact';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'VOTRE DÉPART',
                        style: Nuit.mono(11, Nuit.etiquette),
                      ),
                      const SizedBox(height: 12),
                      _buildChampDate(),
                      const SizedBox(height: 12),
                      _buildDropdownHeure(),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) {
                                    return;
                                  }

                                  // Code secret requis avant le choix de place
                                  final sessionOk = await sessionValide();
                                  if (!sessionOk && mounted) {
                                    bool pinSuccess = false;
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PinUnlock(
                                          apresAuthentification: () =>
                                              pinSuccess = true,
                                        ),
                                      ),
                                    );
                                    if (!pinSuccess || !mounted) return;
                                  }

                                  setState(() => _isLoading = true);
                                  counterBloc.add(EventInitialise());
                                  final String? docResolu = await _resoudreCar(
                                    depart: widget.depart,
                                    destination: widget.destination,
                                    dateResolue: dateFormatee!,
                                    heureResolue: heureDeDepart!,
                                    type: widget.typeVoyage,
                                  );
                                  if (!mounted) return;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => _isVip
                                          ? ChoixPlacesVip(
                                              idDate: dateFormatee!,
                                              id: widget.idUtilisateur!,
                                              depart: widget.depart,
                                              destination: widget.destination,
                                              nom: nomController.text,
                                              contact: contactController.text,
                                              date: _dateController.text,
                                              heure: heureDeDepart!,
                                              prixDuBillet: widget.prixDuBillet,
                                              mois: idMois!,
                                              moisAnnee: idMoisAnnee!,
                                              annee: idAnnee!,
                                              typeVoyage: widget.typeVoyage,
                                              documentId: docResolu,
                                            )
                                          : ChoixPlaces(
                                              idDate: dateFormatee!,
                                              id: widget.idUtilisateur!,
                                              depart: widget.depart,
                                              destination: widget.destination,
                                              nom: nomController.text,
                                              contact: contactController.text,
                                              date: _dateController.text,
                                              heure: heureDeDepart!,
                                              prixDuBillet: widget.prixDuBillet,
                                              mois: idMois!,
                                              moisAnnee: idMoisAnnee!,
                                              annee: idAnnee!,
                                              typeVoyage: widget.typeVoyage,
                                              documentId: docResolu,
                                            ),
                                    ),
                                  ).then(
                                    (_) => setState(() => _isLoading = false),
                                  );
                                },
                          icon: _isLoading
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: _texteBouton,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  Icons.event_seat_outlined,
                                  color: _texteBouton,
                                  size: 20,
                                ),
                          label: Text(
                            _isLoading ? 'Chargement...' : 'Choisir une place',
                            style: Nuit.corps(
                              16,
                              poids: FontWeight.w700,
                              couleur: _texteBouton,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _fondBouton,
                            foregroundColor: _texteBouton,
                            disabledBackgroundColor: _fondBouton.withValues(
                              alpha: 0.75,
                            ),
                            disabledForegroundColor: _texteBouton,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badgePrix(String texte) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _accent.withValues(alpha: 0.45)),
      ),
      child: Text(texte, style: Nuit.mono(12, _accent, espacement: 0.5)),
    );
  }

  Widget _buildCarteTrajet(double screenWidth) {
    Widget ville(String nom, String etiquette, CrossAxisAlignment align) {
      return Expanded(
        child: Column(
          crossAxisAlignment: align,
          children: [
            Text(etiquette, style: Nuit.mono(10, Nuit.etiquette)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(nom, style: Nuit.titre(screenWidth * 0.05)),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Nuit.carte,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Nuit.bordure),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _accent.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isVip
                          ? Icons.workspace_premium_outlined
                          : Icons.directions_bus_outlined,
                      size: 14,
                      color: _accent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isVip ? 'VIP' : 'STANDARD',
                      style: Nuit.mono(10, _accent, espacement: 1.2),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _badgePrix('${widget.prixDuBillet} FCFA'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ville(widget.depart, 'DÉPART', CrossAxisAlignment.start),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: _accent,
                  size: 22,
                ),
              ),
              ville(widget.destination, 'DESTINATION', CrossAxisAlignment.end),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icone) {
    OutlineInputBorder bord(Color couleur, [double largeur = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: couleur, width: largeur),
        );
    return InputDecoration(
      labelText: label,
      labelStyle: Nuit.corps(
        14,
        poids: FontWeight.w500,
        couleur: Nuit.texteDoux,
      ),
      floatingLabelStyle: Nuit.corps(13, couleur: _accent),
      prefixIcon: Icon(icone, color: _accent, size: 19),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      filled: true,
      fillColor: Nuit.voile(0.04),
      border: bord(Nuit.bordure),
      enabledBorder: bord(Nuit.bordure),
      focusedBorder: bord(_accent, 1.5),
      errorBorder: bord(const Color(0xFFFF8A80)),
      focusedErrorBorder: bord(const Color(0xFFFF8A80), 1.5),
      errorStyle: Nuit.corps(
        12,
        poids: FontWeight.w500,
        couleur: const Color(0xFFFF8A80),
      ),
    );
  }

  Widget _buildChamp({
    required TextEditingController controller,
    required String label,
    required IconData icone,
    TextInputType keyboardType = TextInputType.text,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      cursorColor: _accent,
      style: Nuit.corps(15, poids: FontWeight.w500),
      decoration: _decoration(label, icone),
      validator: validator,
    );
  }

  Widget _buildChampDate() {
    return TextFormField(
      controller: _dateController,
      readOnly: true,
      cursorColor: _accent,
      style: Nuit.corps(15, poids: FontWeight.w500),
      onTap: () => _selectionDate(context),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Veuillez choisir une date';
        return null;
      },
      decoration: _decoration('Date de départ', Icons.calendar_month_outlined),
    );
  }

  Widget _buildDropdownHeure() {
    return DropdownButtonFormField<String>(
      initialValue: heureDeDepart,
      dropdownColor: Nuit.surface,
      borderRadius: BorderRadius.circular(16),
      iconEnabledColor: _accent,
      style: Nuit.corps(15, poids: FontWeight.w500),
      onChanged: (value) => setState(() => heureDeDepart = value),
      validator: (value) {
        if (value == null) return 'Veuillez choisir une heure de départ';
        return null;
      },
      decoration: _decoration('Heure de départ', Icons.access_time_outlined),
      items: listeHeures.map((String h) {
        return DropdownMenuItem<String>(
          value: h,
          child: Text(h, style: Nuit.corps(15)),
        );
      }).toList(),
    );
  }

  Future<void> _recupHeuresDeDeparts() async {
    try {
      final response = await ApiClient.instance.post(
        'recuperationHeure.php',
        body: {'type': widget.typeVoyage},
        timeout: const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['heures'] != null) {
          // Récupérer les heures
          List<String> heures = List<String>.from(
            data['heures'].map(
              (heure) => formaterHeure(heure['heure'] as String),
            ),
          );

          // TRI CHRONOLOGIQUE DES HEURES
          heures.sort((a, b) {
            // Convertir "08:00" ou "8:00" en minutes pour comparer
            int minutesA = _heureEnMinutes(a);
            int minutesB = _heureEnMinutes(b);
            return minutesA.compareTo(minutesB);
          });

          if (mounted) {
            setState(() => listeHeures = heures);
          }
        }
      }
    } catch (e) {
      afficherErreur(context, e);
    }
  }

  // Fonction helper pour convertir une heure en minutes
  int _heureEnMinutes(String heure) {
    final parts = heure.split(':');
    int h = int.tryParse(parts[0]) ?? 0;
    int m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }
}
