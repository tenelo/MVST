import 'package:bloc/bloc.dart';
import 'package:mvst/bloc/event.dart';
import 'package:mvst/bloc/state.dart';

// Compteur de tickets du panier.
class BlocCompteur extends Bloc<EventCompteur, CompteurState> {
  BlocCompteur() : super(InitialisationCompteurState(0)) {
    on<EventIcrement>((event, emit) {
      emit(UpdatedCompteurState(state.tickets + 1));
    });

    on<EventDecrement>((event, emit) {
      if (state.tickets > 0) emit(UpdatedCompteurState(state.tickets - 1));
    });

    on<EventInitialise>((event, emit) {
      emit(InitialisationCompteurState(0));
    });
    // Ajout de la gestion de l'événement EventListeNumero
  }
}
