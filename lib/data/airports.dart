/// Les aéroports où l'avion peut faire escale pour le kérosène et l'entretien.
///
/// Avant 1966, les villes portent leur nom colonial.
class Airport {
  const Airport(this.city, this.name, {this.oldCity, this.closedFrom, this.oldName, this.renamed});

  final String city;
  final String name;

  /// L'aéroport d'avant, remplacé l'année [renamed] (Simi-Simi avant Bangoka, en 1978).
  final String? oldName;
  final double? renamed;

  /// Le nom de la ville jusqu'en 1966.
  final String? oldCity;

  /// Fermé aux vols à partir de cette année (zones occupées).
  final double? closedFrom;

  String cityAt(double year) => year < 1966.4 && oldCity != null ? oldCity! : city;

  /// Le nom de l'aéroport cette année-là : celui de la ville quand il porte son nom (Luluabourg avant 1966,
  /// Kananga après), Simi-Simi à Stanleyville avant que Bangoka ouvre.
  String nameAt(double year) {
    if (name == city) return cityAt(year);
    if (oldName != null && year < renamed!) return oldName!;
    return name;
  }

  /// Ce qui a changé depuis 1960, dit une fois à l'atterrissage : « Autrefois Stanleyville ».
  String? changeAt(double year) {
    final parts = [
      if (oldName != null && year >= renamed!) '$name remplace $oldName depuis ${renamed!.floor()}',
      if (oldCity != null && year >= 1966.4) 'autrefois $oldCity',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Pour les panneaux : « Kinshasa · N'djili », ou seulement « Goma ».
  String titleAt(double year) => name == city ? cityAt(year) : '${cityAt(year)} · ${nameAt(year)}';

  bool openAt(double year) => closedFrom == null || year < closedFrom!;
}

const airports = <Airport>[
  Airport('Kinshasa', "N'djili", oldCity: 'Léopoldville'),
  Airport('Lubumbashi', 'Luano', oldCity: 'Élisabethville'),
  Airport('Kisangani', 'Bangoka', oldCity: 'Stanleyville', oldName: 'Simi-Simi', renamed: 1978.0),
  Airport('Mbuji-Mayi', 'Mbuji-Mayi', oldCity: 'Bakwanga'),
  Airport('Kananga', 'Kananga', oldCity: 'Luluabourg'),
  Airport('Mbandaka', 'Mbandaka', oldCity: 'Coquilhatville'),
  Airport('Kalemie', 'Kalemie', oldCity: 'Albertville'),
  Airport('Goma', 'Goma', closedFrom: 2025.08),
  Airport('Bukavu', 'Kavumu', closedFrom: 2025.08),
  Airport('Kindu', 'Kindu'),
  Airport('Kolwezi', 'Kolwezi'),
  Airport('Bunia', 'Bunia'),
  Airport('Gemena', 'Gemena'),
  Airport('Matadi', 'Tshimpi'),
  Airport('Kikwit', 'Kikwit'),
  Airport('Likasi', 'Likasi', oldCity: 'Jadotville'),
];
