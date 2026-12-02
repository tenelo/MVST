import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/screens/reservation.dart';
import 'package:mvst/services/compte_a_rebours.dart';
import 'package:ticket_material/ticket_material.dart';

class Tickets extends StatefulWidget {
  const Tickets({
    super.key,
    required this.idDate,
    required this.nombreDeTicket,
    required this.place,
    required this.id,
    required this.nom,
    required this.contact,
    required this.date,
    required this.mois,
    required this.heure,
    required this.destination,
    required this.depart,
    required this.prixDuTicket,
    required this.moisAnnee,
    required this.annee,
    this.typeVoyage = 'standard',
    this.documentId,
  });
  final String idDate;
  final String id;
  final int nombreDeTicket;
  final List<int> place;
  final String nom;
  final String contact;
  final String date;
  final String mois;
  final String moisAnnee;
  final String annee;
  final String heure;
  final String destination;
  final String depart;
  final int prixDuTicket;
  final String typeVoyage;
  final String? documentId;

  @override
  State<Tickets> createState() => _TicketsState();
}

class _TicketsState extends State<Tickets> {
  bool _isLoading = false;
  bool _isNavigating = false;

  bool get _isVip => widget.typeVoyage == 'vip';
  Color get _accent => _isVip ? Nuit.jaune : Nuit.bleuClair;

  @override
  void dispose() {
    // Ne pas nettoyer si l'utilisateur navigue vers une autre page
    if (!_isNavigating) {
      _netoyageEnCasDeFermeture();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop && !_isNavigating) await _netoyageEnCasDeFermeture();
      },
      child: Scaffold(
        backgroundColor: Nuit.fond,
        appBar: Nuit.barre(
          couleurIcones: _isVip ? Nuit.jaune : Nuit.bleuClair,
          hauteur: 48,
          titre: const Text('Ticket(s) commandé(s)'),
          actions: [
            // Compte à rebours partagé, démarré sur le choix des places.
            TempsRestant(
              couleur: _isVip ? Nuit.jaune : Nuit.bleuClair,
              taillePolice: 16,
              margeDroite: 14,
            ),
          ],
        ),
        body: Stack(
          children: [
            const LueurNuit(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildEntete(),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 110),
                        itemCount: widget.nombreDeTicket,
                        itemBuilder: (BuildContext context, int index) {
                          int numDePlace = widget.place[index];
                          listeDeVerification.add(
                            numDePlace,
                          ); // Ajoute les places à vérifier
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: TicketMaterial(
                              height: 108,
                              colorBackground: Nuit.sombre
                                  ? const Color(0xFF10223A)
                                  : Nuit.surface,
                              colorShadow: _accent.withValues(alpha: 0.35),
                              shadowSize: 1,
                              radiusBorder: 14,
                              leftChild: _buildLeft(
                                widget.id,
                                widget.nom,
                                widget.contact,
                                widget.date,
                                widget.heure,
                                numDePlace,
                              ),
                              rightChild: _buildRight(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: Container(
          margin: const EdgeInsets.only(bottom: 20.0),
          width: MediaQuery.of(context).size.width * 0.7,
          height: 52,
          child: ElevatedButton(
            onPressed: () async {
              DateFormat formatInitiale = DateFormat(
                'EEEE d MMMM yyyy',
                'fr_FR',
              );
              DateTime dateCalcule = formatInitiale.parse(widget.date);
              String dateformatee = DateFormat(
                'yyyy-MM-dd HH:mm:ss',
              ).format(dateCalcule);
              DateTime dateFormatee = DateTime.parse(dateformatee).toUtc();

              if (mounted) {
                setState(() {
                  _isLoading = true;
                  _isNavigating = true;
                });
              }

              if (widget.nombreDeTicket == 0) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                    _isNavigating = false;
                  });
                }
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      backgroundColor: Nuit.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(color: Nuit.bordure),
                      ),
                      content: Text(
                        'Aucun ticket en cours',
                        style: Nuit.corps(15, poids: FontWeight.w500),
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Nuit.jaune,
                          ),
                          child: const Text('OK'),
                        ),
                      ],
                    );
                  },
                );
              } else {
                await Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => Reservation(
                      idDate: widget.idDate,
                      nombreDeTicket: widget.nombreDeTicket,
                      prixUnitaire: widget.prixDuTicket,
                      id: widget.id,
                      place: widget.place,
                      nom: widget.nom,
                      contact: widget.contact,
                      date: widget.date,
                      heure: widget.heure,
                      destination: widget.destination,
                      depart: widget.depart,
                      mois: widget.mois,
                      moisAnnee: widget.moisAnnee,
                      annee: widget.annee,
                      datePourCalcule: dateFormatee,
                      typeVoyage: widget.typeVoyage,
                      documentId: widget.documentId,
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Nuit.jaune,
              foregroundColor: const Color(0xFF13120A),
              elevation: 6,
              shadowColor: Nuit.jaune.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30.0),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF13120A),
                      ),
                    ),
                  )
                : Text(
                    "Réserver maintenant",
                    style: Nuit.corps(
                      16,
                      poids: FontWeight.w700,
                      couleur: const Color(0xFF13120A),
                    ),
                  ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      ),
    );
  }

  // Résumé du trajet et du nombre de tickets.
  Widget _buildEntete() {
    final nb = widget.nombreDeTicket;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Nuit.carte,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Nuit.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('VOTRE TRAJET', style: Nuit.mono(11, Nuit.etiquette)),
              const Spacer(),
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
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Text(widget.depart, style: Nuit.titre(20)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: _accent,
                    size: 20,
                  ),
                ),
                Text(widget.destination, style: Nuit.titre(20)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$nb ticket${nb > 1 ? 's' : ''} · ${widget.prixDuTicket} FCFA l\'unité',
            style: Nuit.corps(
              13,
              poids: FontWeight.w500,
              couleur: Nuit.texteDoux,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeft(
    String id,
    String nom,
    String contact,
    String date,
    String heure,
    int? numeroDePlace,
  ) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, top: 10, right: 4, bottom: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ligne('DÉPART', date, 13),
            const SizedBox(height: 4),
            _ligne('HEURE', formaterHeure(heure), 18),
            const SizedBox(height: 4),
            _ligne('SIÈGE', "N° $numeroDePlace", 18, couleur: _accent),
          ],
        ),
      ),
    );
  }

  Widget _ligne(String label, String valeur, double taille, {Color? couleur}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 62,
          child: Text(label, style: Nuit.mono(10, Nuit.etiquette)),
        ),
        Text(
          valeur,
          style: Nuit.corps(
            taille,
            poids: FontWeight.w700,
            couleur: couleur ?? Nuit.texte,
          ),
        ),
      ],
    );
  }

  Widget _buildRight() {
    return Center(
      child: Text(
        "MVST",
        style: TextStyle(
          color: Nuit.jaune,
          fontFamily: 'Lobster',
          fontSize: 18,
        ),
      ),
    );
  }

  // Vide seulement la liste locale, ChoixPlaces libère les places.
  Future<bool> _netoyageEnCasDeFermeture() async {
    listeDeVerification.clear();
    return true;
  }
}
