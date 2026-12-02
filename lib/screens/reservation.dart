import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mvst/bloc/bloc.dart';
import 'package:mvst/bloc/event.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/services/api_client.dart';
import 'package:mvst/services/compte_a_rebours.dart';

// Texte foncé sur bouton jaune MVST.
const Color _texteSurJaune = Color(0xFF13120A);

class Reservation extends StatefulWidget {
  const Reservation({
    super.key,
    required this.idDate,
    required this.nombreDeTicket,
    required this.prixUnitaire,
    required this.id,
    required this.place,
    required this.nom,
    required this.contact,
    required this.date,
    required this.datePourCalcule,
    required this.mois,
    required this.moisAnnee,
    required this.annee,
    required this.heure,
    required this.destination,
    required this.depart,
    // Par défaut, le type de voyage est 'standard'. Si c'est une réservation VIP, il faut passer 'vip' lors de la création de l'instance.
    this.typeVoyage = 'standard',
    this.documentId,
  });

  final String idDate;
  final int nombreDeTicket;
  final int prixUnitaire;
  final String id;
  final List<int> place;
  final String nom;
  final String contact;
  final String date;
  final DateTime datePourCalcule;
  final String heure;
  final String destination;
  final String depart;
  final String mois;
  final String moisAnnee;
  final String annee;
  final String typeVoyage;
  final String? documentId;

  @override
  State<Reservation> createState() => _ReservationState();
}

class _ReservationState extends State<Reservation> {
  bool _isLoading = false;
  bool _isNavigating = false;

  bool get _isVip => widget.typeVoyage == 'vip';

  @override
  void dispose() {
    if (!_isNavigating) _nettoyer();
    super.dispose();
  }
  // Payload : documentId unique, typeVoyage, statut 'valide' et etatScanne 'nonScanné'.

  // Accent du parcours : jaune pour VIP, bleu clair pour standard.
  Color get _accent => _isVip ? Nuit.jaune : Nuit.bleuClair;
  Color get _fondBouton => _isVip ? Nuit.jaune : Nuit.bleuMvst;
  Color get _texteBouton => _isVip ? _texteSurJaune : Colors.white;

  Future<bool> _afficherConfirmation() async {
    final bool vip = _isVip;
    final int total = widget.prixUnitaire * widget.nombreDeTicket;
    final String totalFmt = total.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );

    final resultat = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) {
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
                _badgeType(),
                const SizedBox(height: 14),
                // Trajet complet : rétrécit si la place manque, jamais coupé par « … ».
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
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
                  '${widget.date} · ${formaterHeure(widget.heure)} h',
                  textAlign: TextAlign.center,
                  style: Nuit.corps(
                    12.5,
                    poids: FontWeight.w500,
                    couleur: Nuit.texteDoux,
                  ),
                ),
                const SizedBox(height: 20),
                //_ligneRecap(Icons.person_outline_rounded, 'Passager', widget.nom),
                _ligneRecap(
                  Icons.confirmation_number_outlined,
                  'Tickets',
                  '${widget.nombreDeTicket}',
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _accent.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    children: [
                      Text('TOTAL', style: Nuit.mono(10.5, Nuit.etiquette)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            '$totalFmt FCFA',
                            style: Nuit.titre(22, couleur: _accent),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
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
                        onPressed: () => Navigator.pop(ctx, true),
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
                          'Valider',
                          style: Nuit.corps(
                            15,
                            poids: FontWeight.w700,
                            couleur: vip ? _texteSurJaune : Colors.white,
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
    return resultat == true;
  }

  Widget _ligneRecap(IconData icon, String label, String valeur) {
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
              valeur,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: Nuit.corps(14, poids: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeType() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
    );
  }

  Future<void> _confirmerReservation() async {
    if (_isLoading) return;
    // Temps écoulé : on n'envoie rien et on déclenche l'expiration.
    final compteARebours = CompteARebours.instance;
    if (compteARebours.estEcoule) {
      compteARebours.expirer();
      return;
    }
    setState(() => _isLoading = true);

    try {
      final payload = {
        'documentId':
            (widget.documentId != null && widget.documentId!.isNotEmpty)
            ? widget.documentId!
            : '${widget.depart}-${widget.destination}_${widget.idDate}_${widget.heure}_h',
        'idUtilisateur': widget.id,
        'nom': widget.nom,
        'telephone': widget.contact,
        'date': widget.date,
        'heure': widget.heure,
        'depart': widget.depart,
        'destination': widget.destination,
        'prixDuTicket': widget.prixUnitaire,
        'places': widget.place,
        'statut': 'valide',
        'etatScanne': 'nonScanné',
        'datePourCalcule': widget.datePourCalcule.toIso8601String(),
        'typeVoyage': widget.typeVoyage,
      };

      final response = await ApiClient.instance.post(
        'ajouterTickets.php',
        body: payload,
        timeout: const Duration(seconds: 10),
      );

      // Le corps est lu même hors 200 : le backend peut y mettre data['code'].
      Map<String, dynamic>? data;
      try {
        final decode = json.decode(response.body);
        if (decode is Map<String, dynamic>) data = decode;
      } catch (_) {}

      if (response.statusCode == 200 && data?['success'] == true) {
        // Réservation faite : le compte à rebours ne doit plus expirer.
        compteARebours.arreter();
        listeDeVerification.clear();

        if (mounted) {
          final bloc = BlocProvider.of<BlocCompteur>(context);
          bloc.add(EventInitialise());
          setState(() => _isNavigating = true);
          _afficherSucces();
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      } else {
        final code = data?['code'];
        if (code == 'places_expirees' && compteARebours.actif) {
          // Même traitement qu'à zéro : libère, referme, prévient.
          compteARebours.expirer();
        } else if (code == 'places_vendues') {
          if (mounted) {
            _afficherErreur(
              message:
                  'Une ou plusieurs places viennent d\'être vendues. Merci de choisir d\'autres places.',
            );
          }
        } else {
          if (mounted) _afficherErreur();
        }
      }
    } catch (_) {
      if (mounted) _afficherErreur();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // SnackBar nuit : fond surface, bordure de la couleur d'état.
  SnackBar _snackNuit({
    required String message,
    required IconData icone,
    required Color couleur,
    Duration duration = const Duration(seconds: 4),
  }) {
    return SnackBar(
      duration: duration,
      backgroundColor: Nuit.surface,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: couleur.withValues(alpha: 0.7)),
      ),
      content: Row(
        children: [
          Icon(icone, color: couleur, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: Nuit.corps(13.5, couleur: Nuit.texte)),
          ),
        ],
      ),
    );
  }

  void _afficherSucces() {
    ScaffoldMessenger.of(context).showSnackBar(
      _snackNuit(
        message: 'Réservation confirmée avec succès !',
        icone: Icons.check_circle_outline,
        couleur: const Color(0xFF4ADE80),
      ),
    );
  }

  void _afficherErreur({
    String message = 'La réservation a échoué. Réessayez.',
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      _snackNuit(
        message: message,
        icone: Icons.error_outline_rounded,
        couleur: const Color(0xFFFF8A80),
      ),
    );
  }

  // Ne libère pas les places côté serveur, ChoixPlaces s'en charge.
  Future<void> _nettoyer() async {
    listeDeVerification.clear();
  }

  @override
  Widget build(BuildContext context) {
    final double screenW = MediaQuery.of(context).size.width;
    final int total = widget.prixUnitaire * widget.nombreDeTicket;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop && !_isNavigating) await _nettoyer();
      },
      child: Scaffold(
        backgroundColor: Nuit.fond,
        body: Stack(
          children: [
            const LueurNuit(),
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Nuit.fond,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  centerTitle: true,
                  iconTheme: IconThemeData(
                    color: _isVip ? Nuit.jaune : Nuit.bleuClair,
                  ),
                  title: Text('Récapitulatif', style: Nuit.corps(16)),
                  actions: [
                    // Compte à rebours partagé, démarré sur le choix des places.
                    TempsRestant(
                      couleur: _isVip ? Nuit.jaune : Nuit.bleuClair,
                      taillePolice: 16,
                      margeDroite: 14,
                    ),
                  ],
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: Container(height: 1, color: Nuit.voile(0.08)),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _carteTrajet(screenW),
                        const SizedBox(height: 22),
                        Text(
                          'RÉCAPITULATIF',
                          style: Nuit.mono(11, Nuit.etiquette),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Nuit.carte,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Nuit.bordure),
                          ),
                          child: Column(
                            children: [
                              _recapLigne(
                                Icons.person_outline,
                                'Passager',
                                widget.nom,
                              ),
                              _divider(),
                              _recapLigne(
                                Icons.phone_outlined,
                                'Contact',
                                widget.contact,
                              ),
                              _divider(),
                              _recapLigne(
                                Icons.confirmation_number_outlined,
                                'Ticket(s)',
                                '${widget.nombreDeTicket} ticket${widget.nombreDeTicket > 1 ? 's' : ''}',
                              ),
                              _divider(),
                              _recapLigne(
                                _isVip
                                    ? Icons.workspace_premium_outlined
                                    : Icons
                                          .airline_seat_recline_normal_outlined,
                                'Classe',
                                _isVip ? 'VIP' : 'Standard',
                                valueColor: _isVip ? _accent : null,
                              ),
                              // Total mis en valeur dans la couleur d'accent.
                              Container(
                                margin: const EdgeInsets.fromLTRB(
                                  10,
                                  6,
                                  10,
                                  10,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: _accent.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _accent.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.receipt_outlined,
                                      color: _accent,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'TOTAL',
                                      style: Nuit.mono(11, Nuit.etiquette),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          '${_formatPrix(total)} FCFA',
                                          style: Nuit.titre(
                                            22,
                                            couleur: _accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          width: screenW,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : () async {
                    final ok = await _afficherConfirmation();
                    if (ok) await _confirmerReservation();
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
                    Icons.check_circle_outline_rounded,
                    color: _texteBouton,
                    size: 20,
                  ),
            label: Text(
              _isLoading
                  ? 'Confirmation en cours...'
                  : 'Confirmer la réservation',
              style: Nuit.corps(
                16,
                poids: FontWeight.w700,
                couleur: _texteBouton,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _fondBouton,
              foregroundColor: _texteBouton,
              disabledBackgroundColor: _fondBouton.withValues(alpha: 0.75),
              disabledForegroundColor: _texteBouton,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _carteTrajet(double screenW) {
    Widget ville(String nom, String etiquette, CrossAxisAlignment align) {
      return Expanded(
        child: Column(
          crossAxisAlignment: align,
          children: [
            Text(etiquette, style: Nuit.mono(10, Nuit.etiquette)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(nom, style: Nuit.titre(screenW * 0.05)),
            ),
          ],
        ),
      );
    }

    Widget info(IconData icone, String texte) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, color: _accent, size: 14),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texte,
            overflow: TextOverflow.ellipsis,
            style: Nuit.corps(
              12.5,
              poids: FontWeight.w500,
              couleur: Nuit.texteDoux,
            ),
          ),
        ),
      ],
    );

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
          Row(children: [_badgeType(), const Spacer()]),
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
          const SizedBox(height: 14),
          Container(height: 1, color: Nuit.voile(0.08)),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(child: info(Icons.calendar_today_outlined, widget.date)),
              const SizedBox(width: 14),
              info(
                Icons.access_time_outlined,
                '${formaterHeure(widget.heure)} h',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recapLigne(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _accent, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: Nuit.mono(10, Nuit.etiquette)),
                const SizedBox(height: 4),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: Nuit.corps(
                    14.5,
                    poids: FontWeight.w700,
                    couleur: valueColor ?? Nuit.texte,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    thickness: 0.6,
    indent: 66,
    endIndent: 16,
    color: Nuit.voile(0.08),
  );

  String _formatPrix(int prix) {
    final f = prix.toString();
    if (f.length <= 3) return f;
    final buf = StringBuffer();
    final mod = f.length % 3;
    if (mod != 0) buf.write(f.substring(0, mod));
    for (int i = mod; i < f.length; i += 3) {
      if (buf.isNotEmpty) buf.write(' ');
      buf.write(f.substring(i, i + 3));
    }
    return buf.toString();
  }
}
