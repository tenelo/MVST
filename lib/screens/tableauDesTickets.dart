import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mvst/mes_services/mesFonctions.dart';
import 'package:mvst/screens/design_nuit.dart';
import 'package:mvst/screens/detailsTickets.dart';
import 'package:mvst/services/api_client.dart';

class TableauDeTickets extends StatefulWidget {
  const TableauDeTickets({super.key, required this.idUtilisateur});
  final String idUtilisateur;

  @override
  State<TableauDeTickets> createState() => _TableauDeTicketsState();
}

class _TableauDeTicketsState extends State<TableauDeTickets> {
  int _rowsPerPage = 20;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  List<Map<String, dynamic>> donnees = [];
  List<Map<String, dynamic>> _filtre = [];
  int _total = 0;
  bool _toutCharge = false;
  final TextEditingController _rechercheParDate = TextEditingController();
  final TextEditingController _rechercheParDestination =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _chargerPremierePage();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _rechercheParDate.dispose();
    _rechercheParDestination.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _chargerPremierePage() async {
    if (mounted) setState(() => _isLoading = true);
    await _chargerPage(0);
  }

  Future<void> _chargerPage(int offset) async {
    try {
      final response = await ApiClient.instance.post(
        'recuperation_mes_tickets_tableau.php',
        body: {
          "idUtilisateur": widget.idUtilisateur,
          "offset": offset,
          "limit": 150,
        },
        timeout: const Duration(seconds: 10),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          final nouveaux = List<Map<String, dynamic>>.from(data['tickets']);
          if (mounted) {
            setState(() {
              if (offset == 0) {
                donnees = nouveaux;
              } else {
                donnees.addAll(nouveaux);
              }
              _total = data['total'] ?? donnees.length;
              _toutCharge = donnees.length >= _total;
              _filtre = donnees;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) afficherErreur(context, e);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _onScroll() {
    if (_isLoadingMore || _toutCharge) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      setState(() => _isLoadingMore = true);
      _chargerPage(donnees.length);
    }
  }

  void _filtrer() {
    final date = _rechercheParDate.text.toLowerCase();
    final dest = _rechercheParDestination.text.toLowerCase();
    setState(() {
      donnees = _filtre
          .where(
            (t) =>
                t['date'].toString().toLowerCase().contains(date) &&
                t['destination'].toString().toLowerCase().contains(dest),
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.of(context).size.width;
    final double basListe = Nuit.margeBas(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: _buildSearchField(
                    controller: _rechercheParDate,
                    hint: 'Recherche par date',
                    icon: Icons.calendar_today_outlined,
                    w: w,
                  ),
                ),
                Expanded(
                  child: _buildSearchField(
                    controller: _rechercheParDestination,
                    hint: 'Par destination',
                    icon: Icons.location_on_outlined,
                    w: w,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: Nuit.jaune))
                : donnees.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: basListe),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Nuit.jaune.withValues(alpha: 0.08),
                              border: Border.all(
                                color: Nuit.jaune.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Icon(
                              Icons.history_rounded,
                              color: Nuit.jaune,
                              size: 40,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text('Aucun ticket', style: Nuit.titre(20)),
                          const SizedBox(height: 6),
                          Text(
                            'HISTORIQUE VIDE',
                            style: Nuit.mono(11, Nuit.etiquette),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(12, 4, 12, basListe),
                    child: SizedBox(
                      width: double.infinity,
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          cardColor: Colors.transparent,
                          canvasColor: Nuit.surface,
                          dividerColor: Nuit.bordure,
                          iconTheme: IconThemeData(color: Nuit.jaune),
                          colorScheme: Theme.of(context).colorScheme.copyWith(
                            primary: Nuit.jaune,
                            surface: Nuit.surface,
                            onSurface: Nuit.texteDoux,
                            onSurfaceVariant: Nuit.jaune,
                          ),
                          textTheme: Theme.of(context).textTheme.copyWith(
                            bodySmall: Nuit.corps(
                              12,
                              poids: FontWeight.w500,
                              couleur: Nuit.texteDoux,
                            ),
                            titleLarge: Nuit.titre(16),
                          ),
                          cardTheme: CardThemeData(
                            color: Nuit.carte,
                            elevation: 0,
                            margin: EdgeInsets.zero,
                            surfaceTintColor: Colors.transparent,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                              side: BorderSide(color: Nuit.bordure),
                            ),
                          ),
                          dataTableTheme: DataTableThemeData(
                            headingRowColor: WidgetStatePropertyAll(
                              Nuit.sombre
                                  ? Nuit.voile(0.04)
                                  : const Color(0xFFEAF2FD),
                            ),
                            headingTextStyle: Nuit.mono(
                              10.5,
                              Nuit.sombre ? Nuit.etiquette : Nuit.bleuMvst,
                            ),
                            dataTextStyle: Nuit.corps(
                              w * 0.033,
                              poids: FontWeight.w500,
                            ),
                            dividerThickness: 0.6,
                          ),
                        ),
                        child: PaginatedDataTable(
                          header: Text(
                            textAlign: TextAlign.center,
                            'Nombre total de tickets : $_total',
                            style: Nuit.titre(
                              w * 0.038,
                              couleur: Nuit.sombre
                                  ? Nuit.jauneTexte
                                  : Nuit.bleuMvst,
                            ),
                          ),
                          horizontalMargin: 10,
                          columnSpacing: 16,
                          showFirstLastButtons: true,
                          arrowHeadColor: Nuit.jaune,
                          columns: [
                            for (final titre in const [
                              'DATE',
                              'HEURE',
                              'DÉPART',
                              'DESTINATION',
                              'PLACE',
                              'TARIF',
                            ])
                              DataColumn(
                                label: Text(
                                  titre,
                                  style: Nuit.mono(10.5, Nuit.etiquette),
                                ),
                              ),
                          ],
                          rowsPerPage: _rowsPerPage,
                          availableRowsPerPage: const [5, 10, 20, 50, 100],
                          onRowsPerPageChanged: (int? value) {
                            if (value != null) {
                              setState(() => _rowsPerPage = value);
                            }
                          },
                          source: TicketDataSource(donnees, context),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required double w,
  }) {
    final bordure = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Nuit.bordure),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      child: TextField(
        controller: controller,
        onChanged: (_) => _filtrer(),
        cursorColor: Nuit.jaune,
        style: Nuit.corps(w * 0.031),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: Nuit.corps(
            w * 0.031,
            poids: FontWeight.w500,
            couleur: Nuit.etiquette.withValues(alpha: 0.7),
          ),
          prefixIcon: Icon(icon, color: Nuit.jaune, size: 16),
          filled: true,
          fillColor: Nuit.carte,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 2,
          ),
          border: bordure,
          enabledBorder: bordure,
          focusedBorder: bordure.copyWith(
            borderSide: BorderSide(color: Nuit.jaune.withValues(alpha: 0.7)),
          ),
        ),
      ),
    );
  }
}

class TicketDataSource extends DataTableSource {
  final List<Map<String, dynamic>> tickets;
  final BuildContext context;

  TicketDataSource(this.tickets, this.context);

  DateTime parseDate(String dateStr) {
    return DateFormat('EEEE d MMMM yyyy', 'fr_FR').parse(dateStr);
  }

  @override
  DataRow? getRow(int index) {
    if (index >= tickets.length) return null;
    final ticket = tickets[index];
    final String id = ticket['documentId'];
    final String typeVoyage = ticket['typeVoyage']?.toString() ?? 'standard';
    final bool isVip = typeVoyage == 'vip';

    DateTime date = parseDate(ticket['date'].toString());
    String formattedDate = DateFormat('dd MMM yyyy', 'fr_FR').format(date);

    // Texte blanc partout ; le VIP est signalé par une petite icône.
    final TextStyle style = Nuit.corps(13, poids: FontWeight.w500);

    return DataRow.byIndex(
      index: index,
      color: WidgetStateProperty.resolveWith<Color?>((states) {
        return index.isEven ? Colors.transparent : Nuit.voile(0.03);
      }),
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isVip) ...[
                Icon(
                  Icons.workspace_premium_outlined,
                  size: 14,
                  color: Nuit.jaune,
                ),
                const SizedBox(width: 4),
              ],
              Text(formattedDate, style: style),
            ],
          ),
          onTap: () => _onTapRow(ticket, id, typeVoyage),
        ),
        DataCell(
          Text('${formaterHeure(ticket['heure'])} h', style: style),
          onTap: () => _onTapRow(ticket, id, typeVoyage),
        ),
        DataCell(
          Text(ticket['depart'], style: style),
          onTap: () => _onTapRow(ticket, id, typeVoyage),
        ),
        DataCell(
          Text(ticket['destination'], style: style),
          onTap: () => _onTapRow(ticket, id, typeVoyage),
        ),
        DataCell(
          Text(ticket['place'].toString(), style: style),
          onTap: () => _onTapRow(ticket, id, typeVoyage),
        ),
        DataCell(
          Text('${ticket['prixDuTicket']} f', style: style),
          onTap: () => _onTapRow(ticket, id, typeVoyage),
        ),
      ],
    );
  }

  void _onTapRow(Map<String, dynamic> ticket, String id, String typeVoyage) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailsTickets(
          idTicket: id,
          idUtilisateur: ticket['idUtilisateur'].toString(),
          nom: ticket['nom'].toString(),
          contact: ticket['telephone'].toString(),
          date: ConvertirHeure.formatDate(ticket['date'].toString()),
          heure: ticket['heure'].toString(),
          depart: ticket['depart'].toString(),
          destination: ticket['destination'].toString(),
          place: ticket['place'],
          etatScann: ticket['etatScanne'].toString(),
          statut: ticket['statut'].toString(),
          prixTicket: ticket['prixDuTicket'].toString(),
          typeVoyage: typeVoyage,
          datePourCalcule: ticket['datePourCalcule'] != null
              ? DateTime.parse(ticket['datePourCalcule'])
              : DateTime.now(),
        ),
      ),
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => tickets.length;

  @override
  int get selectedRowCount => 0;
}
