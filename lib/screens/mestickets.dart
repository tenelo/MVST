import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mvst/main.dart';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/screens/detailsTickets.dart';
import 'package:mvst/services/api_client.dart';
import 'package:ticket_material/ticket_material.dart';

// Fond de la liste : gris bleuté en clair pour détacher les tickets.
Color get _fondListe =>
    Nuit.sombre ? Colors.transparent : const Color(0xFFD6DDE7);

class MesTickets extends StatefulWidget {
  const MesTickets({super.key, required this.idUtilisateur});
  final String idUtilisateur;

  @override
  State<MesTickets> createState() => _MesTicketsState();
}

class _MesTicketsState extends State<MesTickets> with RouteAware {
  static const int _pas = 20;

  List<Map<String, dynamic>> _tickets = [];
  bool _chargement = false;
  bool _chargementPlus = false;
  bool _erreurReseau = false;
  int _total = 0;
  bool _toutCharge = false;

  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initDates();
    _chargerPremierePage();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {}

  void _initDates() {}

  Future<void> _chargerPremierePage() async {
    if (!mounted) return;
    setState(() {
      _chargement = true;
      _erreurReseau = false;
      _tickets.clear();
      _total = 0;
      _toutCharge = false;
    });

    await _chargerPage(0);
  }

  Future<void> _chargerPage(int offset) async {
    try {
      final response = await ApiClient.instance.post(
        'recuperation_mes_tickets.php',
        body: {
          'idUtilisateur': widget.idUtilisateur,
          'offset': offset,
          'limit': _pas,
        },
        timeout: const Duration(seconds: 10),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final nouveaux = List<Map<String, dynamic>>.from(data['tickets']);
          if (mounted) {
            setState(() {
              if (offset == 0) {
                _tickets = nouveaux;
              } else {
                _tickets.addAll(nouveaux);
              }
              _total = data['total'] ?? _tickets.length;
              _toutCharge = _tickets.length >= _total;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _erreurReseau = true);
        afficherErreur(context, e);
      }
    } finally {
      if (mounted) {
        setState(() {
          _chargement = false;
          _chargementPlus = false;
        });
      }
    }
  }

  void _onScroll() {
    if (_chargementPlus || _toutCharge) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 150) {
      setState(() => _chargementPlus = true);
      _chargerPage(_tickets.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final basListe = Nuit.margeBas(context);

    if (_chargement && _tickets.isEmpty) {
      return Scaffold(
        backgroundColor: _fondListe,
        body: Center(child: CircularProgressIndicator(color: Nuit.jaune)),
      );
    }

    if (_erreurReseau && _tickets.isEmpty) {
      return Scaffold(
        backgroundColor: _fondListe,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off_outlined, color: Nuit.bleuClair, size: 48),
              const SizedBox(height: 12),
              Text('Vérifiez la connexion', style: Nuit.corps(15)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _chargerPremierePage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Nuit.jaune,
                  foregroundColor: Nuit.fond,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Réessayer',
                  style: Nuit.corps(
                    14,
                    poids: FontWeight.w700,
                    couleur: Nuit.fond,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_tickets.isEmpty) {
      return Scaffold(
        backgroundColor: _fondListe,
        body: RefreshIndicator(
          color: Nuit.jaune,
          backgroundColor: Nuit.surface,
          onRefresh: _chargerPremierePage,
          child: ListView(
            physics: AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: basListe),
            children: [
              SizedBox(height: MediaQuery.of(context).size.height * 0.25),
              Column(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    color: Nuit.bleuClair.withValues(alpha: 0.6),
                    size: 64,
                  ),
                  SizedBox(height: 16),
                  Text("Vous n'avez aucun ticket", style: Nuit.titre(18)),
                  SizedBox(height: 8),
                  Text(
                    'Réservez votre premier voyage',
                    style: Nuit.corps(
                      13,
                      poids: FontWeight.w500,
                      couleur: Nuit.texteDoux,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _fondListe,
      body: RefreshIndicator(
        color: Nuit.jaune,
        backgroundColor: Nuit.surface,
        onRefresh: _chargerPremierePage,
        child: ListView.builder(
          controller: _scrollController,
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(sw * 0.04, 12, sw * 0.04, basListe),
          itemCount: _tickets.length + (_toutCharge ? 0 : 1),
          itemBuilder: (context, index) {
            if (index == _tickets.length) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: _chargementPlus
                      ? CircularProgressIndicator(color: Nuit.jaune)
                      : Text(
                          '${_total - _tickets.length} ticket(s) de plus...',
                          style: Nuit.mono(11, Nuit.etiquette, espacement: 1),
                        ),
                ),
              );
            }

            final ticket = _tickets[index];
            final typeVoyage = ticket['typeVoyage'] ?? 'standard';
            final isVip = typeVoyage == 'vip';
            final isActif = !_isTicketDatePassed(ticket['date']);

            return Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _buildTicketCard(
                context,
                ticket: ticket,
                isVip: isVip,
                isActif: isActif,
                typeVoyage: typeVoyage,
                screenWidth: sw,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTicketCard(
    BuildContext context, {
    required Map<String, dynamic> ticket,
    required bool isVip,
    required bool isActif,
    required String typeVoyage,
    required double screenWidth,
  }) {
    final bool isDatePassed = _isTicketDatePassed(ticket['date']);
    // Liseré sous le ticket VIP : jaune doux (plus pâle une fois la date passée).
    final Color liserVip = isDatePassed ? Color(0xFFF3E3A6) : Color(0xFFF2CF63);

    // Opaque : TicketMaterial peint son ombre pleine sous le fond.
    // Ticket dépassé : fond grisé, un peu plus sombre.
    final Color cardBg = isDatePassed
        ? (Nuit.sombre ? const Color(0xFF070D17) : const Color(0xFFF1F3F6))
        : Color.alphaBlend(
            // Sombre : teinte bleu clair (standard) ou jaune (VIP).
            Nuit.sombre
                ? (isVip
                      ? Nuit.jaune.withValues(alpha: 0.10)
                      : Nuit.bleuClair.withValues(alpha: 0.14))
                : Nuit.surface,
            Nuit.fond,
          );
    final Color accentColor = isVip ? Nuit.jaune : Nuit.bleuClair;
    final Color accentTexte = isVip ? Nuit.jauneTexte : Nuit.bleuTexte;
    final Color textColor = Nuit.texte;
    final Color subTextColor = Nuit.texteDoux;

    void ouvrirDetails() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailsTickets(
          idTicket: ticket['documentId'],
          idUtilisateur: ticket['idUtilisateur'],
          nom: ticket['nom'],
          contact: ticket['telephone'],
          date: ticket['date'],
          heure: ticket['heure'],
          depart: ticket['depart'],
          destination: ticket['destination'],
          place: ticket['place'],
          etatScann: ticket['etatScanne'],
          statut: ticket['statut'],
          prixTicket: ticket['prixDuTicket'].toString(),
          datePourCalcule: ticket['datePourCalcule'] != null
              ? DateTime.parse(ticket['datePourCalcule'])
              : DateTime.now(),
          typeVoyage: typeVoyage,
        ),
      ),
    );

    final carte = TicketMaterial(
      height: screenWidth * 0.28,
      colorBackground: cardBg,
      radiusBorder: 18,
      flexLefSize: 72,
      flexMaskSize: 6,
      flexRightSize: 22,
      colorShadow: isVip ? liserVip : accentColor.withValues(alpha: 0.7),
      shadowSize: 3,
      tapHandler: ouvrirDetails,
      leftChild: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.036,
          vertical: screenWidth * 0.026,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Trajet complet : rétrécit si la place manque, jamais coupé par « … ».
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ticket['depart'],
                    style: Nuit.corps(
                      screenWidth * 0.038,
                      poids: FontWeight.w700,
                      couleur: textColor,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: accentColor,
                      size: 14,
                    ),
                  ),
                  Text(
                    ticket['destination'],
                    style: Nuit.corps(
                      screenWidth * 0.038,
                      poids: FontWeight.w700,
                      couleur: textColor,
                    ),
                  ),
                  if (isVip) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Nuit.jaune.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Nuit.jaune.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.workspace_premium_outlined,
                            size: 11,
                            color: Nuit.jauneTexte,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'VIP',
                            style: Nuit.mono(9, Nuit.jauneTexte, espacement: 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  color: accentColor.withValues(alpha: 0.8),
                  size: 12,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    ticket['date'],
                    style: Nuit.corps(
                      screenWidth * 0.029,
                      poids: FontWeight.w500,
                      couleur: subTextColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.access_time_outlined,
                  color: accentColor.withValues(alpha: 0.8),
                  size: 12,
                ),
                const SizedBox(width: 5),
                Text(
                  '${formaterHeure(ticket['heure'])} h',
                  style: Nuit.corps(
                    screenWidth * 0.030,
                    poids: FontWeight.w700,
                    couleur: textColor,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.event_seat_outlined,
                  color: accentColor.withValues(alpha: 0.8),
                  size: 12,
                ),
                const SizedBox(width: 5),
                Text(
                  'Siège ${ticket['place']}',
                  style: Nuit.corps(
                    screenWidth * 0.030,
                    poids: FontWeight.w700,
                    couleur: textColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      rightChild: GestureDetector(
        onTap: ouvrirDetails,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'MVST',
              style: TextStyle(
                color: accentColor,
                fontFamily: 'Lobster',
                fontSize: screenWidth * 0.048,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.45),
                  width: 0.8,
                ),
              ),
              child: Text(
                'DÉTAILS',
                style: Nuit.mono(8.5, accentTexte, espacement: 1),
              ),
            ),
          ],
        ),
      ),
    );

    return isActif ? carte : Opacity(opacity: Nuit.sombre ? 0.5 : 0.65, child: carte);
  }
}

bool _isTicketDatePassed(String dateString) {
  try {
    final date = DateFormat('EEEE d MMMM y', 'fr_FR').parse(dateString);
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    return date.isBefore(today);
  } catch (_) {
    return false;
  }
}
