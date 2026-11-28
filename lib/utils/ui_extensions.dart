import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/enums.dart';

/// Ícones e cores associados aos enums (ficam aqui para os models não dependerem do Flutter UI).
extension TrailTypeUi on TrailType {
  IconData get icon => switch (this) {
        TrailType.caminhada => Icons.hiking,
        TrailType.bicicleta => Icons.directions_bike,
        TrailType.trail => Icons.directions_run,
        TrailType.passeio => Icons.park_outlined,
      };
}

extension DifficultyUi on Difficulty {
  Color get color => switch (this) {
        Difficulty.facil => AppColors.easy,
        Difficulty.moderada => AppColors.moderate,
        Difficulty.dificil => AppColors.hard,
      };
}

extension AdventureStatusUi on AdventureStatus {
  Color get color => switch (this) {
        AdventureStatus.planeada => AppColors.forest,
        AdventureStatus.concluida => AppColors.leaf,
        AdventureStatus.cancelada => AppColors.hard,
      };
}
