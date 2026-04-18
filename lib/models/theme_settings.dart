import 'package:isar_community/isar.dart';

part 'theme_settings.g.dart';

@collection
class ThemeSettings {
  Id id = Isar.autoIncrement;

  // The 7 indices for the days of the week
  List<int> themeIndices = [0, 0, 0, 0, 0, 0, 0];

  // The overall index that was last chosen by the dice
  int? globalThemeIndex;
}
