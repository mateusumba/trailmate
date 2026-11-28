import 'package:flutter/foundation.dart';

/// Secções da navegação inferior (a ordem define a posição na barra).
enum AppTab { inicio, explorar, agenda, favoritos, perfil }

/// CONTROLLER: secção atualmente selecionada. Vive enquanto há sessão iniciada,
/// por isso ao terminar sessão e voltar a entrar a app recomeça no Início.
/// Guarda também as secções já visitadas para só construir cada uma quando
/// é aberta pela primeira vez (e manter o seu estado depois).
class NavigationController extends ChangeNotifier {
  AppTab _atual = AppTab.inicio;
  final Set<AppTab> _visitadas = {AppTab.inicio};

  AppTab get atual => _atual;
  bool foiVisitada(AppTab tab) => _visitadas.contains(tab);

  void select(AppTab tab) {
    if (tab == _atual) return;
    _atual = tab;
    _visitadas.add(tab);
    notifyListeners();
  }
}
