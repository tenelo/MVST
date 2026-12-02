// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/screens/choixPlace.dart';
import 'package:socket_io_client_new/socket_io_client_new.dart' as io;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mvst/bloc/bloc.dart';
import 'package:mvst/bloc/event.dart';
import 'package:mvst/bloc/state.dart';
import 'package:mvst/config/config.dart';
import 'package:mvst/mes_services/auth_service.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/screens/listeTicketAvantpaiement.dart';
import 'package:mvst/models/models.dart';
import 'package:mvst/services/api_client.dart';
import 'package:mvst/services/compte_a_rebours.dart';
import 'package:mvst/services/token_storage.dart';

/// Agrandissement des fauteuils VIP (1.0 = taille d'origine).
const double _agrandissementVip = 1.10;

// Couleurs VIP : bleu nuit et or champagne.
Color get _vipOr => Nuit.jaune;
const Color _vipNuit = Color(0xFF0F1E3A);
const Color _vipChampagne = Color(0xFFF3DCA0);
// Thème clair : libre bleu nuit, ma place ivoire à liseré or (inverse en sombre).
Color get _vipSiege =>
    Nuit.sombre ? const Color(0xFF1C2B47) : const Color(0xFF203A66);
Color get _vipMaPlace => Nuit.sombre ? const Color(0xFFE9C46A) : Colors.white;
Color get _vipSiegePris =>
    Nuit.sombre ? const Color(0xFF2A2F3A) : const Color(0xFFE7E1D3);
Color get _vipNumeroPris =>
    Nuit.sombre ? const Color(0xFF6E7684) : const Color(0xFF9C937F);
Color get _vipCoussinPris =>
    Nuit.sombre ? const Color(0xFF3A404B) : const Color(0xFFEFEAE0);
Color get _vipSiegeReserve =>
    Nuit.sombre ? const Color(0xFF3C424C) : const Color(0xFFC9CDD3);
Color get _vipCoussinReserve =>
    Nuit.sombre ? const Color(0xFF4A515C) : const Color(0xFFDDE0E4);
Color get _vipAccoudoir => const Color(0xFFD4B160);
Color get _vipChauffeur => const Color(0xFF3B4A63);
Color get _vipFondCar =>
    Nuit.sombre ? Nuit.voile(0.05) : const Color(0xFFFBF7EE);

class ChoixPlacesVip extends StatefulWidget {
  const ChoixPlacesVip({
    super.key,
    required this.idDate,
    required this.id,
    required this.depart,
    required this.destination,
    required this.nom,
    required this.contact,
    required this.date,
    required this.mois,
    required this.moisAnnee,
    required this.annee,
    required this.heure,
    required this.prixDuBillet,
    required this.typeVoyage,
    this.documentId,
  });

  final String idDate;
  final String id;
  final String nom;
  final String contact;
  final String date;
  final String mois;
  final String moisAnnee;
  final String annee;
  final String heure;
  final String depart;
  final String destination;
  final int prixDuBillet;
  final String typeVoyage;
  final String? documentId;
  @override
  State<ChoixPlacesVip> createState() => _ChoixPlacesVipState();
}

class _ChoixPlacesVipState extends State<ChoixPlacesVip> {
  // documentId resolu (recu de commande.dart) ou reconstruit en repli.
  String get _documentId =>
      (widget.documentId != null && widget.documentId!.isNotEmpty)
      ? widget.documentId!
      : '${widget.depart}-${widget.destination}_${widget.idDate}_${widget.heure}_h';

  // Durée du compte à rebours partagé (choix des places -> Tickets -> récap).
  static const Duration _dureeSelection = Duration(seconds: 150);
  bool _isLoading = true;
  late io.Socket socket;

  // ── État centralisé ───────────────────────────────────────────────────────
  final Set<int> _selectedSeats = {}; // confirmées par le serveur
  final Set<int> _loadingSeats = {}; // en attente de réponse serveur
  Set<int> _occupiedSeats = {}; // occupées par d'autres voyageurs
  Set<int> _mesPlacesAchetees = {}; // mes places déjà achetées (Tickets à moi)

  @override
  void initState() {
    super.initState();
    _chargerPlacesEtConnecterSocket();
    CompteARebours.instance.demarrer(
      duree: _dureeSelection,
      proprietaire: this,
      surExpiration: _surExpiration,
    );
  }

  @override
  void dispose() {
    if (_selectedSeats.isNotEmpty && socket.connected) {
      socket.emit('liberer_places', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'numerosDePlace': _selectedSeats.toList(),
      });
    }
    // Socket déjà déconnecté : le serveur a libéré les places.
    socket.off('places_chargees');
    socket.off('place_prise');
    socket.off('place_liberee');
    socket.off('place_confirmee');
    socket.off('place_echec');
    socket.off('liberation_echec');
    socket.off('connect');
    socket.offAny();
    socket.disconnect();
    socket.dispose();
    CompteARebours.instance.arreter(proprietaire: this);
    super.dispose();
  }

  // Appelé quand le compte à rebours partagé atteint zéro.
  void _surExpiration() {
    if (!mounted) return;
    if (_selectedSeats.isNotEmpty && socket.connected) {
      socket.emit('liberer_places', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'numerosDePlace': _selectedSeats.toList(),
      });
    }
    // Places déjà libérées : dispose() ne doit pas les libérer une 2e fois.
    _selectedSeats.clear();
    _loadingSeats.clear();
    socket.off('places_chargees');
    socket.off('place_prise');
    socket.off('place_liberee');
    socket.off('place_confirmee');
    socket.off('place_echec');
    socket.off('liberation_echec');
    socket.offAny();
    socket.disconnect();

    // Revient à l'écran d'avant le choix des places.
    final navigator = Navigator.of(context);
    final maRoute = ModalRoute.of(context);
    if (maRoute != null && maRoute.isActive) {
      navigator.popUntil((route) => route == maRoute);
      navigator.pop();
    }
    afficherDialogueTempsEcoule(navigator.context);
  }

  Future<void> _chargerPlacesEtConnecterSocket() async {
    await _chargerPlacesViaHttp();
    if (mounted) await _connecterSocket();
  }

  Future<void> _chargerPlacesViaHttp() async {
    try {
      final response = await ApiClient.instance.post(
        'placesAssises.php',
        body: {
          'documentId': _documentId,
          'idUtilisateur': AuthService.getUid(),
        },
        timeout: const Duration(seconds: 10),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> placesData = data['places'] ?? [];
        if (mounted) {
          setState(() {
            _mesPlacesAchetees = Set<int>.from(
              placesData
                  .where((p) => p['estAMoi'] == true)
                  .map((p) => p['place'] as int),
            );
            _occupiedSeats =
                Set<int>.from(placesData.map((p) => p['place'] as int))
                  ..removeAll(_selectedSeats)
                  ..removeAll(_mesPlacesAchetees);
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _connecterSocket() async {
    final token = await TokenStorage.getToken();
    if (!mounted) return;
    socket = io.io(
      kBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setQuery({'token': token ?? ''})
          .disableAutoConnect()
          .build(),
    );

    void rejoindreLaRoom() {
      if (!mounted) return;
      socket.emit('rejoindre_room', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'mois': widget.mois,
        'moisAnnee': widget.moisAnnee,
        'annee': widget.annee,
      });
    }

    socket.onConnect((_) => rejoindreLaRoom());

    // ── Mises à jour temps réel des autres voyageurs ──────────────────────────
    socket.on('place_prise', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
      if (_selectedSeats.contains(place) || _loadingSeats.contains(place)) {
        return;
      }
      setState(() => _occupiedSeats.add(place));
    });

    socket.on('place_liberee', (data) {
      if (!mounted) return;
      final List<dynamic> places = data['numerosDePlace'];
      setState(() {
        for (final p in places) {
          _occupiedSeats.remove(p as int);
        }
      });
    });

    // ── Réponses aux demandes de sélection de CE voyageur ────────────────────
    socket.on('place_confirmee', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
      if (!_loadingSeats.contains(place)) return;
      setState(() {
        _loadingSeats.remove(place);
        _selectedSeats.add(place);
      });
      BlocProvider.of<BlocCompteur>(context).add(EventIcrement());
    });

    socket.on('place_echec', (data) {
      if (!mounted) return;
      final int place = data['numeroDePlace'];
      setState(() {
        _loadingSeats.remove(place);
        _occupiedSeats.add(place);
      });
      showAlertDialog(context);
    });

    socket.on('liberation_echec', (data) {
      if (!mounted) return;
      final places = Set<int>.from(
        (data['numerosDePlace'] ?? []).map((p) => p as int),
      );
      setState(() {
        _selectedSeats.addAll(places);
        _occupiedSeats.removeAll(places);
        _loadingSeats.removeAll(places);
      });
      showAlertDialogLiberationEchec(context);
    });

    socket.onConnectError((err) {});
    socket.onError((err) {});

    socket.onReconnect((_) {
      if (!mounted) return;
      socket.emit('rejoindre_room', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'mois': widget.mois,
        'moisAnnee': widget.moisAnnee,
        'annee': widget.annee,
      });
      // Recharge les places, elles ont pu changer pendant la coupure.
      _chargerPlacesViaHttp();
    });

    socket.onDisconnect((_) {});

    socket.connect();
    // Déjà connecté : onConnect ne se relance pas, on rejoint la room ici.
    if (socket.connected) {
      rejoindreLaRoom();
    }
  }

  // ── Logique de sélection centralisée ─────────────────────────────────────────
  void _onSeatTap(int numero) {
    if (_occupiedSeats.contains(numero) || _loadingSeats.contains(numero)) {
      return;
    }

    if (_selectedSeats.contains(numero)) {
      setState(() => _selectedSeats.remove(numero));
      socket.emit('liberer_places', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'numerosDePlace': [numero],
      });
      BlocProvider.of<BlocCompteur>(context).add(EventDecrement());
    } else {
      setState(() => _loadingSeats.add(numero));
      socket.emit('choisir_place', {
        'depart': widget.depart,
        'destination': widget.destination,
        'date': widget.idDate,
        'heure': widget.heure,
        'documentId': _documentId,
        'mois': widget.mois,
        'moisAnnee': widget.moisAnnee,
        'annee': widget.annee,
        'numeroDePlace': numero,
        'typeVoyage': widget.typeVoyage,
      });
      // Sans réponse du serveur, on débloque le siège après 15 s.
      Future.delayed(const Duration(seconds: 15), () {
        if (!mounted) return;
        if (_loadingSeats.contains(numero)) {
          setState(() => _loadingSeats.remove(numero));
        }
      });
    }
  }

  void _naviguerVersTickets(BuildContext context, CompteurState state) {
    if (_selectedSeats.isNotEmpty) {
      // Laisse au moins 60 s pour Tickets et le récapitulatif.
      CompteARebours.instance.garantirAuMoins(const Duration(seconds: 60));
      // Le socket reste connecté pendant la navigation
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Tickets(
            idDate: widget.idDate,
            nombreDeTicket: state.tickets,
            place: _selectedSeats.toList(),
            id: widget.id,
            nom: widget.nom,
            contact: widget.contact,
            date: widget.date,
            mois: widget.mois,
            moisAnnee: widget.moisAnnee,
            annee: widget.annee,
            heure: widget.heure,
            depart: widget.depart,
            destination: widget.destination,
            prixDuTicket: widget.prixDuBillet,
            typeVoyage: widget.typeVoyage,
            documentId: _documentId,
          ),
        ),
      );
    } else {
      afficherDialogueNuit(
        context,
        titre: 'Aucune place',
        message: 'Vous n\'avez choisi aucune place.',
      );
    }
  }

  Widget _rangee2(List<int> numeros) {
    return Row(
      children: numeros
          .map(
            (n) => PlacesVip(
              key: ValueKey(n),
              numero: n,
              isSelected:
                  _selectedSeats.contains(n) || _mesPlacesAchetees.contains(n),
              isLoading: _loadingSeats.contains(n),
              isOccupied: _occupiedSeats.contains(n),
              onTap: () => _onSeatTap(n),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Nuit.fond,
      appBar: Nuit.barre(
        hauteur: 52,
        titre: EnTeteTrajet(
          trajet: '${widget.depart} → ${widget.destination}',
          detail: '${formaterHeure(widget.heure)} h · VIP',
        ),
        actions: const [PiluleTemps()],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _vipOr))
          : Container(
              color: Nuit.fond,
              child: Center(
                child: Column(
                  children: [
                    LegendePlaces(
                      libre: _vipSiege,
                      maPlace: _vipMaPlace,
                      prise: _vipSiegePris,
                      reservee: _vipSiegeReserve,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: petitEcran
                                ? screenWidth * 0.72
                                : screenWidth * 0.76,
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: _vipAccoudoir.withValues(alpha: 0.6),
                                  ),
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(50),
                                  ),
                                  color: _vipFondCar,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Column(
                                    children: [
                                      // ── CORPS DU BUS 2+2 ─────────────────────────
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // ── RANGÉE GAUCHE ─────────────────────────
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Dernière rangée, alignée sur les autres.
                                              _rangee2([50, 49]),
                                              _rangee2([41, 42]),
                                              _rangee2([37, 38]),
                                              _rangee2([33, 34]),
                                              _rangee2([29, 30]),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 8.0,
                                                  bottom: 8.0,
                                                  left: 8.0,
                                                ),
                                                child: porte(),
                                              ),
                                              _rangee2([25, 26]),
                                              _rangee2([21, 22]),
                                              _rangee2([17, 18]),
                                              _rangee2([13, 14]),
                                              _rangee2([9, 10]),
                                              _rangee2([5, 6]),
                                              Row(
                                                children: [
                                                  PlacesVipReservees(numero: 1),
                                                  PlacesVipReservees(numero: 2),
                                                ],
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 10,
                                                  top: 10.0,
                                                ),
                                                child: porte(),
                                              ),
                                            ],
                                          ),

                                          // ── COULOIR ───────────────────────────────
                                          SizedBox(width: screenWidth * 0.09),

                                          // ── RANGÉE DROITE ─────────────────────────
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              // Dernière rangée.
                                              _rangee2([48, 47]),
                                              _rangee2([45, 46]),
                                              _rangee2([43, 44]),
                                              _rangee2([39, 40]),
                                              _rangee2([35, 36]),
                                              _rangee2([31, 32]),
                                              const SizedBox(height: 4),
                                              _rangee2([27, 28]),
                                              _rangee2([23, 24]),
                                              _rangee2([19, 20]),
                                              _rangee2([15, 16]),
                                              _rangee2([11, 12]),
                                              _rangee2([7, 8]),
                                              Row(
                                                children: [
                                                  PlacesVipReservees(numero: 3),
                                                  PlacesVipReservees(numero: 4),
                                                ],
                                              ),
                                              Row(
                                                children: [
                                                  const SizedBox(width: 10),
                                                  PlacesVipChauffeur(),
                                                ],
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 4.0,
                                                ),
                                                child: Container(
                                                  height: screenWidth * 0.10,
                                                  width: screenWidth * 0.13,
                                                  decoration: const BoxDecoration(
                                                    image: DecorationImage(
                                                      image: AssetImage(
                                                        'assets/images/volant4_sf.png',
                                                      ),
                                                      fit: BoxFit.contain,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: BlocBuilder<BlocCompteur, CompteurState>(
        builder: (context, state) => RecapSelection(
          places: (_selectedSeats.toList()..sort()),
          prixUnitaire: widget.prixDuBillet,
          vip: true,
          onValider: () => _naviguerVersTickets(context, state),
        ),
      ),
    );
  }
}

// ── Place VIP cliquable (stateless : tout l'état vient du parent) ─────────────
class PlacesVip extends StatelessWidget {
  const PlacesVip({
    super.key,
    required this.numero,
    required this.isSelected,
    required this.isLoading,
    required this.isOccupied,
    required this.onTap,
  });
  final int numero;
  final bool isSelected;
  final bool isLoading;
  final bool isOccupied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double siegeSize = petitEcran
        ? screenWidth * 0.090 * _agrandissementVip
        : screenWidth * 0.093 * _agrandissementVip;

    final Color couleur = isSelected
        ? _vipMaPlace
        : isOccupied
        ? _vipSiegePris
        : _vipSiege;

    final Color textColor = isSelected
        ? _vipNuit
        : isOccupied
        ? _vipNumeroPris
        : _vipChampagne;
    final Color couleurCoussin = isSelected
        ? (Nuit.sombre ? _vipNuit : _vipAccoudoir)
        : isOccupied
        ? _vipCoussinPris
        : (Nuit.sombre ? _vipAccoudoir : const Color(0xFFE9C46A));
    // Liseré or : sur ma place en clair, sur les places libres en sombre.
    final bool avecLisere = Nuit.sombre
        ? !isSelected && !isOccupied
        : isSelected;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.all(screenWidth * 0.003),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isLoading)
              SizedBox(
                height: siegeSize,
                width: siegeSize,
                child: CircularProgressIndicator(color: _vipOr, strokeWidth: 2),
              )
            else
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                color: couleur,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: avecLisere
                        ? _vipAccoudoir.withValues(alpha: 0.55)
                        : Colors.transparent,
                    width: 0.8,
                  ),
                ),
                child: SizedBox(
                  height: siegeSize,
                  width: siegeSize,
                  child: Center(
                    child: Text(
                      numero.toString(),
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: screenWidth * 0.030 * _agrandissementVip,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: -screenWidth * 0.005 * _agrandissementVip,
              child: Card(
                color: couleurCoussin,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  height: siegeSize * 0.5,
                  width: screenWidth * 0.015 * _agrandissementVip,
                ),
              ),
            ),
            Positioned(
              right: -screenWidth * 0.005 * _agrandissementVip,
              child: Card(
                color: couleurCoussin,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  height: siegeSize * 0.5,
                  width: screenWidth * 0.015 * _agrandissementVip,
                ),
              ),
            ),
            Positioned(
              top: -screenWidth * 0.008 * _agrandissementVip,
              child: Card(
                color: couleurCoussin,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  height: screenWidth * 0.015 * _agrandissementVip,
                  width: siegeSize * 0.65,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Place VIP occupée ──────────────────────────────────────────────────────────
class PlacesVipReservees extends StatelessWidget {
  const PlacesVipReservees({super.key, required this.numero});
  final int numero;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double siegeSize = petitEcran
        ? screenWidth * 0.085 * _agrandissementVip
        : screenWidth * 0.095 * _agrandissementVip;

    return Container(
      margin: EdgeInsets.all(screenWidth * 0.003),
      padding: EdgeInsets.all(screenWidth * 0.002),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Card(
            color: _vipSiegeReserve,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox(
              height: siegeSize,
              width: siegeSize,
              child: Center(
                child: Text(
                  numero.toString(),
                  style: TextStyle(
                    color: Nuit.texteDoux,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipCoussinReserve,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            right: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipCoussinReserve,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            top: -screenWidth * 0.008 * _agrandissementVip,
            child: Card(
              color: _vipCoussinReserve,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: screenWidth * 0.015 * _agrandissementVip,
                width: siegeSize * 0.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Place chauffeur VIP ────────────────────────────────────────────────────────
class PlacesVipChauffeur extends StatelessWidget {
  const PlacesVipChauffeur({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double siegeSize = petitEcran
        ? screenWidth * 0.085 * _agrandissementVip
        : screenWidth * 0.090 * _agrandissementVip;

    return Container(
      margin: EdgeInsets.all(screenWidth * 0.003),
      padding: EdgeInsets.all(screenWidth * 0.002),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Card(
            color: _vipChauffeur,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox(height: siegeSize, width: siegeSize),
          ),
          Positioned(
            left: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            right: -screenWidth * 0.005 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: siegeSize * 0.5,
                width: screenWidth * 0.015 * _agrandissementVip,
              ),
            ),
          ),
          Positioned(
            top: -screenWidth * 0.008 * _agrandissementVip,
            child: Card(
              color: _vipAccoudoir,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                height: screenWidth * 0.015 * _agrandissementVip,
                width: siegeSize * 0.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
