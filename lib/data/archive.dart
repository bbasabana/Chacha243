/// Les photos d'archives : petites vignettes dans les fiches d'histoire.
///
/// Une photo ne s'affiche dans l'application publiée que si ses droits sont réglés
/// ([cleared]) ; en développement, toutes s'affichent pour juger de la mise en page.
class ArchivePhoto {
  const ArchivePhoto(
    this.file,
    this.caption, {
    this.credit = 'Source à confirmer',
    this.cleared = false,
    this.wide = false,
  });

  final String file;
  final String caption;
  final String credit;
  final bool cleared;

  /// Un bâtiment ou un logo : il se montre en rectangle, pas dans un rond de visage.
  final bool wide;

  String get asset => file.contains('/') ? 'assets/$file' : 'assets/photos/$file';

  /// Les photos et les billets sont gardés en local par l'auteur : quand un fichier manque,
  /// rien ne s'affiche à sa place.
  bool get visible => true;

  /// Un billet se montre en rectangle ; un visage, dans un rond.
  bool get isNote => file.startsWith('notes/');

  /// Un portrait de personne, qu'on peut mettre dans un médaillon.
  bool get isPortrait => !isNote && !wide && !file.startsWith('logo');
}

const archivePhotos = <String, ArchivePhoto>{
  // Les moments ajoutés dans la version 1.1.
  // 1969 : le Batteur de tam-tam de la FIKIN ; 1970 : la tour de l'Échangeur.
  'tamtam': ArchivePhoto('batteur-tam-tam-fikin.jpg', 'Le Batteur de tam-tam d\'André Lufwa Mawidi, à l\'entrée de la FIKIN', credit: 'Photo : page Strong', wide: true),
  'tamtambatteur': ArchivePhoto(
    'batteur-tam-tam-illustration.jpg',
    'Un batteur de tam-tam, comme celui qui inspira la statue',
    credit: 'Illustration recréée, page Strong (ce n\'est pas une photo d\'époque)',
    wide: true,
  ),
  'echangeur': ArchivePhoto(
    'echangeur-chantier-illustration.jpg',
    'Le chantier de la tour de l\'Échangeur, années 1970',
    credit: 'Illustration recréée, page Strong (ce n\'est pas une photo d\'époque)',
    wide: true,
  ),
  'echangeur2022': ArchivePhoto('echangeur-tour-2022.jpg', 'La tour de l\'Échangeur aujourd\'hui, à Limete', credit: 'Ilumbu, Wikimedia Commons, CC BY-SA 4.0', wide: true),
  'echangeurcolonnes': ArchivePhoto(
    'echangeur-colonnes-illustration.jpg',
    'Les colonnes de la tour de l\'Échangeur',
    credit: 'Illustration recréée, page Strong',
    wide: true,
  ),
  'lovanium': ArchivePhoto('lovanium-1969.jpg', 'Des étudiants de Lovanium, 1969', credit: 'Archives', wide: true),
  'zaiko': ArchivePhoto(
    'zaiko-langa-langa.jpg',
    'Nyoka Longo, pilier de Zaïko Langa Langa',
    credit: 'Zaïko Langa Langa',
  ),
  'tabuley': ArchivePhoto('tabu-ley-olympia.jpg', 'Tabu Ley Rochereau sur scène', credit: 'Archives'),
  'inga1': ArchivePhoto('inga-1.jpg', 'Le barrage d\'Inga sur le fleuve Congo', credit: 'Radio Okapi', wide: true),
  'zairianisation': ArchivePhoto(
    'zairianisation-1973.jpg',
    'Mobutu à la tribune',
    credit: 'AP / picture-alliance',
    wide: true,
  ),
  'vita73': ArchivePhoto(
    'vita-club-1973.jpg',
    'Mobutu remet la coupe d\'Afrique à l\'AS Vita Club',
    credit: 'Archives',
    wide: true,
  ),
  'inga2': ArchivePhoto('inga-2.jpg', 'Inga II, sur les rapides du fleuve', credit: 'Archives', wide: true),
  'telecel': ArchivePhoto(
    'telecel-miko-rwayitare.jpg',
    'Miko Rwayitare, fondateur de Telecel',
    credit: 'Archives',
    wide: true,
  ),
  'typek': ArchivePhoto('type-k-1996.jpg', 'Le marché Type K, 8 janvier 1996', credit: 'Archives', wide: true),
  'lemera': ArchivePhoto(
    'afdl-lemera-1996.jpg',
    'Laurent-Désiré Kabila et les combattants de l\'AFDL',
    credit: 'Archives',
    wide: true,
  ),
  'examen': ArchivePhoto(
    'exam-etat-sms.jpg',
    'Des finalistes fêtent leur réussite',
    credit: 'Radio Okapi / John Bompengo',
    wide: true,
  ),
  'birere': ArchivePhoto(
    'hewa-bora-goma-2008.jpg',
    'Le DC-9 de Hewa Bora à Birere, Goma',
    credit: 'Archives',
    wide: true,
  ),
  'chebeya': ArchivePhoto('floribert-chebeya.jpg', 'Floribert Chebeya Bahizire', credit: 'Voix des Sans Voix'),
  'mazembe2010': ArchivePhoto(
    'mazembe-inter-2010.jpg',
    'Le TP Mazembe face à l\'Inter Milan, Abou Dhabi',
    credit: 'Archives',
    wide: true,
  ),
  'francophonie2012': ArchivePhoto(
    'sommet-francophonie-2012.jpg',
    'Le sommet de la Francophonie, Kinshasa 2012',
    credit: 'OIF',
    wide: true,
  ),
  'm23fin': ArchivePhoto('fin-m23-2013.jpg', 'Des soldats au Nord-Kivu, 2013', credit: 'Archives', wide: true),
  'can2015': ArchivePhoto('leopards-can-2015.jpg', 'Les Léopards en action', credit: 'FECOFA'),
  'jeux2023': ArchivePhoto(
    'jeux-francophonie-2023.jpg',
    'Les IXes Jeux de la Francophonie, Kinshasa 2023',
    credit: 'CNJF',
    wide: true,
  ),
  'coup2024': ArchivePhoto('coup-19-mai-2024.jpg', 'Les assaillants du 19 mai 2024', credit: 'Archives', wide: true),
  'werrason2000': ArchivePhoto(
    'werrason-bercy-2000.jpg',
    'Werrason et Wenge Musica Maison Mère, Bercy 2000',
    credit: 'Pochette de l\'album',
  ),
  'moloto': ArchivePhoto('alain-moloto.jpg', 'Alain Moloto', credit: 'Archives'),
  'eurobond2026': ArchivePhoto(
    'eurobond-2026.jpg',
    'Le point de presse sur les Eurobonds, Kinshasa, avril 2026',
    credit: 'Ministère des Finances',
    wide: true,
  ),
  'mpiana2026': ArchivePhoto('jb-mpiana-accor-2026.jpg', 'JB Mpiana, le « Souverain »', credit: 'Archives'),
  'kolwezi2025': ArchivePhoto(
    'aeroport-kolwezi-2025.jpg',
    'La nouvelle aérogare de l\'aéroport international de Kolwezi',
    credit: 'Gouvernorat du Lualaba',
    wide: true,
  ),
  'passerelle2026': ArchivePhoto(
    'passerelle-kolwezi-2026.jpg',
    'La première passerelle d\'embarquement du pays, à Kolwezi',
    credit: 'Gouvernorat du Lualaba',
    wide: true,
  ),
  'kananga2026': ArchivePhoto(
    'universite-kananga-2026.jpg',
    'L\'entrée du nouveau campus de l\'Université de Kananga',
    credit: 'Archives',
    wide: true,
  ),
  'dreamliner2026': ArchivePhoto(
    'air-congo-dreamliner-2026.jpg',
    'Le Boeing 787 d\'Air Congo à N\'djili',
    credit: 'Archives',
    wide: true,
  ),
  'phnompenh2026': ArchivePhoto(
    'francophonie-phnom-penh-2026.jpg',
    'Le sommet de la Francophonie à Phnom Penh, novembre 2026',
    credit: 'OIF',
    wide: true,
  ),
  'francois2025': ArchivePhoto('pape-francois-2025.jpg', 'Le pape François (1936 – 2025)', credit: 'Archives'),
  'ua2021': ArchivePhoto(
    'tshisekedi-union-africaine-2021.jpg',
    'Félix Tshisekedi, président de l\'Union africaine, à Addis-Abeba',
    credit: 'Archives',
    wide: true,
  ),
  'eac2022': ArchivePhoto(
    'communaute-afrique-est-2022.jpg',
    'La Communauté d\'Afrique de l\'Est, avec la RDC',
    credit: 'Archives',
    wide: true,
  ),
  'kinshasa2022': ArchivePhoto(
    'inondations-kinshasa-2022.jpg',
    'Une rue de Kinshasa sous les eaux',
    credit: 'Archives',
    wide: true,
  ),
  'kalehe2023': ArchivePhoto(
    'inondations-kalehe-2023.jpg',
    'Le village de Nyamukubi, à Kalehe, après les coulées de boue',
    credit: 'Archives',
    wide: true,
  ),
  'mpox2024': ArchivePhoto(
    'mpox-2024.jpg',
    'Un malade du mpox soigné en RDC',
    credit: 'Ministère de la Santé',
    wide: true,
  ),
  'kabila2025': ArchivePhoto('kabila-condamne-2025.jpg', 'Joseph Kabila', credit: 'Archives'),
  'cirgl2025': ArchivePhoto(
    'cirgl-kinshasa-2025.jpg',
    'João Lourenço passe le marteau de la CIRGL à Félix Tshisekedi',
    credit: 'Archives',
    wide: true,
  ),
  'qualif2026': ArchivePhoto(
    'leopards-qualifies-2026.jpg',
    'La joie des Léopards, qualifiés pour le Mondial',
    credit: 'Archives',
    wide: true,
  ),
  'ebola2026': ArchivePhoto(
    'ebola-ituri-2026.jpg',
    'La prise de température contre Ebola',
    credit: 'Archives',
    wide: true,
  ),
  'covid2020': ArchivePhoto(
    'covid-lavage-mains-2020.jpg',
    'Se laver les mains contre le Covid-19',
    credit: 'UNICEF',
    wide: true,
  ),
  'elections2023': ArchivePhoto(
    'elections-2023.jpg',
    'Un bulletin dans l\'urne, devant le drapeau',
    credit: 'Archives',
    wide: true,
  ),
  'can2024': ArchivePhoto(
    'can-demi-finale-2024.jpg',
    'La demi-finale de la CAN : Côte d\'Ivoire – RDC',
    credit: 'Archives',
    wide: true,
  ),
  'aircongo2026': ArchivePhoto(
    'air-congo-equipage-2026.jpg',
    'L\'équipage d\'Air Congo devant son avion',
    credit: 'Air Congo',
    wide: true,
  ),
  'gomabukavu2025': ArchivePhoto(
    'goma-bukavu-2025.jpg',
    'Corneille Nangaa et l\'AFC/M23 dans l\'Est',
    credit: 'Archives',
    wide: true,
  ),
  'aircongo2024': ArchivePhoto('air-congo-737-2024.jpg', 'Un Boeing 737 d\'Air Congo', credit: 'Air Congo', wide: true),
  'tshombe': ArchivePhoto('moise-tshombe.jpg', 'Moïse Tshombe'),
  'mobutu': ArchivePhoto('mobutu-au-pouvoir.jpg', 'Mobutu Sese Seko'),
  'afdl': ArchivePhoto('kabila-afdl-troupes.jpg', 'Laurent-Désiré Kabila passe ses troupes en revue'),
  'est': ArchivePhoto(
    'militaires-est-goma.jpg',
    'Des militaires dans l\'Est du Congo',
    credit: 'Hugh Kinsella Cunningham / Getty Images',
  ),
  'emotion': ArchivePhoto('mobutu-emotion-1990.jpg', 'Mobutu, ému, le 24 avril 1990'),
  'mobututoque': ArchivePhoto('mobutu-toque.jpg', 'Mobutu Sese Seko et sa toque de léopard'),
  'zaire': ArchivePhoto(
    'drapeau-zaire.jpg',
    'Le drapeau du Zaïre : la main et la torche',
    credit: 'République du Zaïre',
  ),
  'mpr': ArchivePhoto('logo-mpr.jpg', 'Le Mouvement populaire de la révolution', credit: 'MPR'),
  'leopards': ArchivePhoto('leopards-1974.jpg', 'Les Léopards du Zaïre, champions d\'Afrique 1974'),
  'can74': ArchivePhoto('kidumu-can-1974.jpg', 'Le capitaine Kidumu soulève le trophée, Le Caire, 14 mars 1974'),
  'mondial74': ArchivePhoto('zaire-mondial-1974.jpg', 'Les Léopards du Zaïre à la Coupe du monde 1974'),
  'carte': ArchivePhoto(
    'carte-citoyen-zaire.jpg',
    'La carte d\'identité pour citoyen, République du Zaïre',
    credit: 'République du Zaïre',
  ),
  'papawemba': ArchivePhoto('papa-wemba-2016.jpg', 'Papa Wemba, le roi de la Sape, sur scène'),
  'koffi': ArchivePhoto('koffi-olomide.jpg', 'Koffi Olomidé, « le Grand Mopao »'),
  'kester': ArchivePhoto('king-kester-emeneya.jpg', 'King Kester Emeneya'),
  'wenge': ArchivePhoto('wenge-musica.jpg', 'Wenge Musica, l\'orchestre de la jeunesse kinoise'),
  'jeanpaul2': ArchivePhoto('jean-paul-ii-zaire.jpg', 'Le pape Jean-Paul II reçu par Mobutu au Zaïre'),
  'francois': ArchivePhoto(
    'pape-francois-kinshasa-2023.jpg',
    'Le pape François et la jeunesse au stade des Martyrs, 2 février 2023',
  ),
  'aliko': ArchivePhoto(
    'ali-foreman-ko-1974.jpg',
    'Foreman au tapis : Mohamed Ali redevient champion du monde, Kinshasa, 30 octobre 1974',
    wide: true,
  ),
  'aliforeman': ArchivePhoto(
    'ali-foreman-1974.jpg',
    'Mohamed Ali frappe George Foreman, Kinshasa, 30 octobre 1974',
    wide: true,
  ),
  'bakole': ArchivePhoto(
    'martin-bakole-2026.jpg',
    'Martin Bakole, Cardiff, 11 décembre 2026',
    credit: 'Richard Pelham / Getty Images pour Netflix',
  ),
  'bakolewilder': ArchivePhoto(
    'bakole-wilder-2026.jpg',
    'Deontay Wilder au tapis, Martin Bakole debout : Cardiff, 11 décembre 2026',
    credit: 'The Ring',
  ),
  'ali': ArchivePhoto('mobutu-ali-1974.jpg', 'Mobutu et Mohamed Ali, Kinshasa, 1974'),
  'abala': ArchivePhoto('ayidini-abala.jpg', 'Le pasteur Ayidini Abala'),
  'ldk': ArchivePhoto('laurent-desire-kabila.jpg', 'Laurent-Désiré Kabila'),
  'ldkserment': ArchivePhoto('serment-ldk-1997.jpg', 'Laurent-Désiré Kabila prête serment, 29 mai 1997'),
  'bembamlc': ArchivePhoto('bemba-mlc.jpg', 'Jean-Pierre Bemba, chef du MLC'),
  'franco': ArchivePhoto('franco-luambo.jpg', 'Franco Luambo Makiadi, le « Grand Maître »'),
  'cercueil': ArchivePhoto(
    'cercueil-mzee-2001.jpg',
    'Le cercueil de Mzee, et Joseph Kabila derrière lui, janvier 2001',
  ),
  'kapend': ArchivePhoto('eddy-kapend-2003.jpg', 'Le colonel Eddy Kapend perd ses insignes, 7 janvier 2003'),
  'obseques': ArchivePhoto('obseques-mzee-2001.jpg', 'Les obsèques de Mzee Laurent-Désiré Kabila, janvier 2001'),
  'serment': ArchivePhoto('serment-joseph-kabila-2001.jpg', 'Joseph Kabila prête serment, 26 janvier 2001'),
  'jkabila': ArchivePhoto('joseph-kabila.jpg', 'Joseph Kabila'),
  'tshisekedi': ArchivePhoto('felix-tshisekedi.jpg', 'Félix Tshisekedi'),
  'nyiragongo': ArchivePhoto('nyiragongo-goma.jpg', 'Le Nyiragongo au-dessus de Goma'),
  'gecamines': ArchivePhoto('gecamines-terril.jpg', 'Le terril de la Gécamines, Lubumbashi'),
  'chan2009': ArchivePhoto('chan-2009.jpg', 'Les Léopards champions du CHAN, Abidjan, 8 mars 2009'),
  'chan2016': ArchivePhoto('chan-2016.jpg', 'Les Léopards champions du CHAN, Kigali, 7 février 2016'),
  'mandela': ArchivePhoto('nelson-mandela-1997.jpg', 'Nelson Mandela, président de l\'Afrique du Sud, 1997'),
  'outeniqua': ArchivePhoto('outeniqua-1997.jpg', 'Mobutu, Mandela et Kabila sur l\'Outeniqua, 1997', wide: true),
  'wagenia': ArchivePhoto('wagenia-kisangani.jpg', 'Les pêcheurs Wagenia, Kisangani'),
  'lumumba': ArchivePhoto('patrice-lumumba.jpg', 'Patrice Emery Lumumba'),
  'secessions': ArchivePhoto('secession-katanga-kasai.jpg', 'Moïse Tshombe (Katanga) et Albert Kalonji (Sud-Kasaï)'),
  'kasavubu': ArchivePhoto('joseph-kasa-vubu.jpg', 'Joseph Kasa-Vubu'),
  'kalle': ArchivePhoto('grand-kalle.webp', 'Grand Kallé, auteur d\'« Indépendance Cha Cha »'),
  'mulele': ArchivePhoto('pierre-mulele.jpg', 'Pierre Mulele'),
  'etienne': ArchivePhoto('etienne-tshisekedi.jpg', 'Étienne Tshisekedi'),
  'bemba': ArchivePhoto('jean-pierre-bemba.jpg', 'Jean-Pierre Bemba'),
  'kamerhe': ArchivePhoto('vital-kamerhe.jpg', 'Vital Kamerhe'),
  'unplusquatre': ArchivePhoto('un-plus-quatre.jpg', 'Le « 1 + 4 » : Joseph Kabila et ses quatre vice-présidents'),
  'gizenga': ArchivePhoto('antoine-gizenga.jpg', 'Antoine Gizenga'),
  'mukwege': ArchivePhoto('denis-mukwege.jpg', 'Le Dr Denis Mukwege à Panzi'),
  'marche2016': ArchivePhoto('marche-opposition-2016.jpg', 'La marche de l\'opposition, Kinshasa, septembre 2016'),
  'conclave': ArchivePhoto(
    'opposition-conclave-2018.jpg',
    'Les leaders de l\'opposition réunis pour choisir un candidat commun, novembre 2018',
  ),
  'cach': ArchivePhoto('cach-kamerhe-tshisekedi-2018.jpg', 'Vital Kamerhe et Félix Tshisekedi, le « Cach »'),
  'dokolo': ArchivePhoto('sindika-dokolo.jpg', 'Sindika Dokolo', wide: true),
  'dokolohommage': ArchivePhoto('sindika-dokolo-hommage.jpg', 'L\'hommage à Sindika Dokolo, 2020', wide: true),
  'molotoguitare': ArchivePhoto('alain-moloto-guitare.jpg', 'Alain Moloto et sa guitare', wide: true),
  'misamu': ArchivePhoto('marie-misamu.jpg', 'Marie Misamu'),
  'pepekalle': ArchivePhoto('pepe-kalle.jpg', 'Pépé Kallé'),
  'monsengwo': ArchivePhoto('laurent-monsengwo.jpg', 'Le cardinal Laurent Monsengwo', wide: true),
  'okende': ArchivePhoto('cherubin-okende.jpg', 'Chérubin Okende', wide: true),
  'elections2018': ArchivePhoto('elections-2018.jpg', 'Les élections du 30 décembre 2018'),
  'serment2019': ArchivePhoto('serment-felix-tshisekedi-2019.jpg', 'Félix Tshisekedi prête serment, 24 janvier 2019'),
  'passation': ArchivePhoto(
    'passation-kabila-tshisekedi-2019.jpg',
    'Joseph Kabila et Félix Tshisekedi : la passation du pouvoir, 24 janvier 2019',
  ),
  'afc': ArchivePhoto('afc-nangaa.jpg', 'Corneille Nangaa, à la tête de l\'AFC'),
  'frn': ArchivePhoto('joseph-kabila-2027.jpg', 'Joseph Kabila'),
  'suminwa': ArchivePhoto('judith-suminwa-2024.jpg', 'Judith Suminwa Tuluka, première femme Première ministre'),
  'serment2024': ArchivePhoto('serment-tshisekedi-2024-a.jpg', 'Félix Tshisekedi prête serment, 20 janvier 2024'),
  'serment2024b': ArchivePhoto('serment-tshisekedi-2024-b.jpg', 'Félix Tshisekedi à la tribune, stade des Martyrs'),
  'servicenational': ArchivePhoto('service-national-2024.jpg', 'Un officier du Service national'),
  'mutamba': ArchivePhoto('constant-mutamba.jpg', 'Constant Mutamba, ancien ministre de la Justice'),
  // Logos et billets : marques et signes monétaires, à n'afficher qu'avec l'accord de la banque.
  'bcc': ArchivePhoto(
    'banque-centrale-immeuble.jpg',
    'Le siège de la Banque centrale du Congo',
    credit: 'BCC',
    wide: true,
  ),
  'bcdc': ArchivePhoto('logo-banque-commerciale.png', 'Banque commerciale du Congo', credit: 'Logo BCDC', wide: true),
  'mamayemo': ArchivePhoto(
    'hopital-mama-yemo.jpg',
    'L\'Hôpital général de Kinshasa, ancien Mama Yemo',
    credit: 'CHU Renaissance',
    wide: true,
  ),
  'stade': ArchivePhoto(
    'stade-des-martyrs.jpg',
    'Le stade des Martyrs, ancien stade Kamanyola',
    credit: 'Stade des Martyrs',
    wide: true,
  ),
  'pontmarechal': ArchivePhoto(
    'pont-marechal-matadi.jpg',
    'Le pont Maréchal sur le fleuve Congo, à Matadi',
    credit: 'Pont Maréchal',
    wide: true,
  ),
  'kamanyola': ArchivePhoto(
    'monument-kamanyola.jpg',
    'Le monument de Kamanyola, en mémoire de la bataille de 1964',
    credit: 'Monument de Kamanyola',
    wide: true,
  ),
  'hewabora': ArchivePhoto(
    'hewa-bora-tristar.jpg',
    'Un TriStar de Hewa Bora Airways (HBA), immatriculé 9Q-CHC',
    credit: 'Hewa Bora Airways',
    wide: true,
  ),
  'lac767': ArchivePhoto(
    'lac-boeing-767.jpg',
    'Un Boeing 767 aux couleurs des Lignes Aériennes Congolaises (LAC)',
    credit: 'Lignes Aériennes Congolaises',
    wide: true,
  ),
  'washington': ArchivePhoto(
    'accord-washington-2025.jpg',
    'Félix Tshisekedi, Donald Trump et Paul Kagame à la Maison-Blanche',
    credit: 'Accords de Washington',
    wide: true,
  ),
  'julianalumumba': ArchivePhoto('juliana-lumumba.jpg', 'Juliana Lumumba, candidate de la RDC à la Francophonie'),
  'equity': ArchivePhoto('logo-equity-bcdc.png', 'Equity BCDC', credit: 'Logo Equity BCDC', wide: true),
  'fally2006': ArchivePhoto('fally-ipupa-2006.jpg', 'Fally Ipupa, « Droit chemin », 2006'),
  'fallysdf': ArchivePhoto('fally-stade-de-france-2026.jpg', 'Fally Ipupa au Stade de France, 2 et 3 mai 2026'),
  'fallychevalier': ArchivePhoto('fally-chevalier-2026.jpg', 'Fally Ipupa reçoit les insignes de chevalier du Léopard'),
  // Le Mondial 2026 : la fiche du 17 juin, et les panneaux du boulevard Triomphal.
  'mondialportugal': ArchivePhoto(
    'mondial-portugal-2026.jpg',
    'RDC – Portugal (1-1), Houston, 17 juin 2026',
    wide: true,
  ),
  'mondialcr7': ArchivePhoto(
    'mondial-cr7-2026.jpg',
    'Chancel Mbemba face à Cristiano Ronaldo, 17 juin 2026',
    wide: true,
  ),
  'mondialangleterre': ArchivePhoto(
    'mondial-angleterre-2026.jpg',
    'RDC – Angleterre (1-2), Atlanta, 1er juillet 2026',
    wide: true,
  ),
  'mondialfete': ArchivePhoto('mondial-fete-2026.jpg', 'Les Léopards font la fête, Mondial 2026', wide: true),
  'mondialmaillot': ArchivePhoto('mondial-maillot-2026.jpg', 'Le maillot des Léopards, Mondial 2026', wide: true),
  'mondialpresident': ArchivePhoto(
    'mondial-president-2026.jpg',
    'Le président Félix Tshisekedi suit les Léopards au stade',
    wide: true,
  ),
  'president': ArchivePhoto('tshisekedi-president.jpg', 'Félix Tshisekedi, président de la République'),
  'mutombo': ArchivePhoto('dikembe-mutombo.jpg', 'Dikembe Mutombo, ambassadeur de la NBA, avec le drapeau de la RDC'),
  'mutombohawks': ArchivePhoto(
    'dikembe-mutombo-hawks.jpg',
    'Dikembe Mutombo et son doigt levé, avec les Hawks d\'Atlanta',
  ),
  'etienneudps': ArchivePhoto(
    'etienne-tshisekedi-udps.jpg',
    'Étienne Tshisekedi au milieu de ses partisans',
    wide: true,
  ),
  'etienneadieu': ArchivePhoto(
    'etienne-tshisekedi-adieu.jpg',
    'Le cercueil d\'Étienne Tshisekedi, sous le drapeau',
    wide: true,
  ),
  'mobutuobseques': ArchivePhoto(
    'mobutu-obseques-1997.jpg',
    'Les obsèques de Mobutu à Rabat, septembre 1997',
    wide: true,
  ),
  'mobutumausolee': ArchivePhoto(
    'mobutu-mausolee-rabat.jpg',
    'Le mausolée de Mobutu au cimetière chrétien de Rabat, marqué MSS',
    wide: true,
  ),
  'billet1f': ArchivePhoto('notes/billet-1-franc-1997.jpg', 'Billet de 1 franc congolais', credit: 'BCC, 1997'),
  'billet1z': ArchivePhoto('notes/billet-1-zaire-1977.jpg', 'Billet de 1 zaïre', credit: 'Banque du Zaïre, 1977'),
  'billetnz': ArchivePhoto(
    'notes/billet-1-nouveau-zaire-1993.jpg',
    'Billet de 1 nouveau zaïre',
    credit: 'Banque du Zaïre, 1993',
  ),
};

/// Les billets du jour : le plus récent déjà émis s'affiche, tout petit, pour payer.
class Banknote {
  const Banknote(this.value, this.from, this.file);

  final int value;
  final double from;
  final String file;

  String get asset => 'assets/notes/$file';
}

const banknotes = <Banknote>[
  Banknote(500, 2013.5, 'billet-500-francs-2013.jpg'),
  Banknote(5000, 2013.5, 'billet-5000-francs-2013.jpg'),
  Banknote(1000, 2020.5, 'billet-1000-francs-2020.jpg'),
  Banknote(20000, 2022.01, 'billet-20000-francs-2022.jpg'),
];

/// Le billet qui paie [amount] cette année-là (le plus petit qui suffit, sinon le plus grand), ou null.
Banknote? noteFor(int amount, double year) {
  final out = [
    for (final b in banknotes)
      if (b.from <= year) b,
  ]..sort((a, b) => a.value.compareTo(b.value));
  if (out.isEmpty) return null;
  return out.firstWhere((b) => b.value >= amount, orElse: () => out.last);
}

/// Le nom de la monnaie en toutes lettres, sous le montant.
String currencyName(String code) => switch (code) {
  'F' => 'francs',
  'Z' => 'zaïres',
  'NZ' => 'nouveaux zaïres',
  _ => 'francs congolais',
};

/// La monnaie de l'époque : franc, zaïre, nouveau zaïre, puis franc congolais.
String currencyAt(double year) => year < 1967.48
    ? 'F'
    : year < 1993.8
    ? 'Z'
    : year < 1998.49
    ? 'NZ'
    : 'FC';

/// Les cartes postales des escales : une petite photo à l'atterrissage dans certaines villes.
const airportPostcards = <String, (String, String)>{
  'Kisangani': ('wagenia', 'Aux chutes Wagenia, les pêcheurs tendent leurs nasses dans le courant du fleuve.'),
  'Lubumbashi': ('gecamines', 'Le terril de la Gécamines domine la ville du cuivre.'),
};

/// Le repas à bord : un accompagnement, un plat, une boisson.
const mealBases = ['Fufu', 'Chikwangue', 'Loso (riz)'];
const mealDishes = [
  'Madesu',
  'Fumbwa',
  'Pondu',
  'Makayabu (poisson salé)',
  'Poisson grillé',
  'Poulet mayo',
  'Dindon',
  'Ntaba',
  'Liboke',
];
const mealBeers = ['Primus', 'Turbo King', 'Castel', 'Heineken', 'Nkoyi', 'Tembo'];
const mealSodas = ['Eau', 'Vitalo', 'Bavaria', 'Fanta', 'Coca-Cola'];
const mealSpirits = ['Amarula', 'Chivas', 'Red Label', 'Jameson'];

/// L'année où chaque boisson de marque arrive dans l'avion (dates approchées, à affiner).
/// Les plats congolais, eux, sont servis à toutes les époques.
const drinkSince = <String, double>{
  'Heineken': 1987,
  'Castel': 1990,
  'Amarula': 1989,
  'Vitalo': 1985,
  'Turbo King': 2000,
  'Tembo': 2000,
  'Bavaria': 2005,
  'Nkoyi': 2010,
};

/// Seulement ce qui existait cette année-là.
List<String> inStoreAt(List<String> items, double year) => [
  for (final d in items)
    if (year >= (drinkSince[d] ?? 0)) d,
];

/// Les photos du menu (assets/meals).
const mealPhotos = <String, String>{
  'Fufu': 'fufu.jpg',
  'Chikwangue': 'chikwangue.jpg',
  'Loso (riz)': 'loso.jpg',
  'Madesu': 'madesu.jpg',
  'Fumbwa': 'fumbwa.jpg',
  'Pondu': 'pondu.jpg',
  'Makayabu (poisson salé)': 'makayabu.jpg',
  'Poisson grillé': 'poisson.jpg',
  'Poulet mayo': 'poulet.jpg',
  'Dindon': 'dindon.jpg',
  'Ntaba': 'ntaba.jpg',
  'Liboke': 'liboke.jpg',
  'Eau': 'eau.jpg',
  'Vitalo': 'vitalo.jpg',
  'Bavaria': 'bavaria.jpg',
  'Primus': 'primus.jpg',
  'Turbo King': 'turbo.jpg',
  'Castel': 'castel.jpg',
  'Heineken': 'heineken.jpg',
  'Nkoyi': 'nkoyi.jpg',
  'Tembo': 'tembo.jpg',
  'Fanta': 'fanta.jpg',
  'Coca-Cola': 'coca.jpg',
  'Amarula': 'amarula.jpg',
  'Chivas': 'chivas.jpg',
  'Red Label': 'redlabel.jpg',
  'Jameson': 'jameson.jpg',
};

const mealPhotoCredits =
    "Tshaka Madesu (Beans ＆ cassava leaves stew), OussamaHamama (CC BY-SA 4.0) · Bière Nkoyi, Serein (CC BY-SA 3.0) · Tembo- Congolese local beer, Rahul Tilak (CC BY-SA 4.0) · Fanta Orange Glass Bottle, Ayakln (CC BY-SA 4.0) · Coca-Cola glass bottle, Oleg Yunakov (CC BY-SA 4.0) · Chivas regal 12yo, Keeezawa (CC BY-SA 4.0) · Johnnie Walker Red Label, kallerna (CC BY-SA 3.0) · Jameson Irish Whiskey, Datenralfi (CC BY-SA 3.0 de)";

/// Le prix d'un verre : les liqueurs rapportent plus que les sucrés.
int drinkPrice(String drink) => mealSpirits.contains(drink) ? 60 : (mealBeers.contains(drink) ? 25 : 15);

/// Les chansons des moments : le jeu joue le fichier s'il est dans assets/audio,
/// une fois les droits obtenus. Sans fichier, le moment reste silencieux.
///
/// En vol, on n'entend qu'un extrait : la chanson part de [start], monte en douceur
/// pendant [fadeIn] jusqu'à [level] (une part du volume réglé), dure [seconds],
/// puis s'éteint en fondu. Entre deux chansons, le silence laisse le vol au calme.
class MomentSong {
  const MomentSong(
    this.file,
    this.title,
    this.artist, {
    this.start = 0,
    this.seconds = 40,
    this.level = 0.75,
    this.fadeIn = 1.5,
    this.then,
  });

  final String file;
  final String title;
  final String artist;

  /// Où commence l'extrait dans le fichier, en secondes (le refrain, par exemple).
  final double start;

  /// La durée de l'extrait en vol, fondu de fin compris.
  final double seconds;

  /// Le volume de la chanson, de 0 à 1 : une chanson ne couvre jamais le vol.
  final double level;

  /// La montée du début, en secondes.
  final double fadeIn;

  /// La chanson qui suit l'extrait sans silence (clé de momentSongs), ou null.
  final String? then;
}

const momentSongs = <String, MomentSong>{
  'chacha': MomentSong(
    'independance-cha-cha.mp3',
    'Indépendance Cha Cha',
    'Grand Kallé et l\'African Jazz',
    seconds: 50,
  ),
  // Quand rien d'autre ne joue : la chanson presque entière, doucement, sous le vol.
  'fond': MomentSong(
    'independance-cha-cha.mp3',
    'Indépendance Cha Cha',
    'Grand Kallé et l\'African Jazz',
    seconds: 180,
    level: 0.4,
    fadeIn: 3,
  ),
  // L'hymne du Zaïre : un court extrait, puis « République du Zaïre » de Franco prend la suite sans silence.
  'hymne': MomentSong(
    'zaire-hymne.mp3',
    'La Zaïroise',
    'Hymne national du Zaïre',
    seconds: 46,
    level: 0.6,
    fadeIn: 1,
    then: 'zaire',
  ),
  // Le pays devient le Zaïre : la chanson de Franco et du TPOK Jazz, après l'hymne. Elle revient pour l'époque.
  'zaire': MomentSong(
    'afrique/franco-republique-zaire.mp3',
    'République du Zaïre',
    'Franco et le TPOK Jazz',
    seconds: 84,
    level: 0.55,
    fadeIn: 0.8,
  ),
  // Tabu Ley à l'Olympia, fin 1970 : « Mokolo na kokufa » (à partir de 30 secondes) joue jusqu'au passage au Zaïre ;
  // le calendrier attend la fin de la chanson, puis l'hymne prend le relais.
  'tabuley': MomentSong(
    'afrique/faya-tess-mokolo.mp3',
    'Mokolo na kokufa',
    'Faya Tess · Afrisa de Tabu Ley',
    seconds: 70,
    level: 0.55,
    fadeIn: 1.5,
  ),
  // Le Zaïre redevient le Congo, Mzee prend le pouvoir : l'hymne chante pendant la fin de la guerre et le serment.
  'congo': MomentSong(
    'congo-hymne.mp3',
    'Debout Congolais',
    'Hymne national de la RDC',
    seconds: 88,
    level: 0.7,
    fadeIn: 0.5,
  ),
  // Le 30 juin 1998, le franc congolais revient : le début de la chanson de la monnaie, une minute.
  'monnaie': MomentSong(
    'franc-congolais.mp3',
    'Franc congolais',
    'Chanson du lancement de la monnaie, 1998',
    seconds: 62,
    level: 0.7,
    fadeIn: 0.4,
  ),
  // Les tam-tams, les harpes et la forêt remplacent les chansons d'artistes ; les moments de joie restent à Indépendance Cha Cha.
  // Le retour du M23, à partir de 2022 : on entre dans le noir de la forêt.
  'm23': MomentSong('afrique/jungle-noire.mp3', 'Dans le noir', 'Chacha 243', seconds: 90, level: 0.6, fadeIn: 6),
  // La guerre finie : les tam-tams se réveillent, puis Indépendance Cha Cha prend la suite.
  'victoire': MomentSong(
    'afrique/reveil-tam-tams.mp3',
    'Le réveil des tam-tams',
    'Chacha 243',
    start: 22,
    seconds: 38,
    level: 0.6,
    fadeIn: 2,
    then: 'fond',
  ),
  // En vol : les tam-tams relaient Indépendance Cha Cha.
  'vol1': MomentSong(
    'afrique/tam-tam-village.mp3',
    'Tam-tams de la route',
    'Chacha 243',
    seconds: 74,
    level: 0.55,
    fadeIn: 2,
  ),
  'vol2': MomentSong(
    'afrique/harpe-foret.mp3',
    'Au cœur de la jungle',
    'Chacha 243',
    seconds: 80,
    level: 0.55,
    fadeIn: 2,
  ),
  // Le passage des années 1970 aux années 1980 : un court instant de calme, puis Indépendance Cha Cha.
  'ngwasuma': MomentSong(
    'afrique/harpe-foret.mp3',
    'Au cœur de la jungle',
    'Chacha 243',
    seconds: 28,
    level: 0.7,
    fadeIn: 0.5,
    then: 'chacha',
  ),
  // La paix revenue, la descente vers l'aéroport : deux passages d'Indépendance Cha Cha.
  'paix1': MomentSong(
    'independance-cha-cha.mp3',
    'Indépendance Cha Cha',
    'Grand Kallé et l\'African Jazz',
    seconds: 45,
    level: 0.55,
    fadeIn: 1.5,
  ),
  'paix2': MomentSong(
    'independance-cha-cha.mp3',
    'Indépendance Cha Cha',
    'Grand Kallé et l\'African Jazz',
    start: 70,
    seconds: 45,
    level: 0.55,
    fadeIn: 1.5,
  ),
  // Le Zaïre redevient le Congo : Indépendance Cha Cha joue de la fin de la guerre de l'AFDL à la mort de Mzee, en 2001.
  'franc': MomentSong(
    'independance-cha-cha.mp3',
    'Indépendance Cha Cha',
    'Grand Kallé et l\'African Jazz',
    seconds: 189,
    level: 0.5,
    fadeIn: 3,
  ),
  'okjazz': MomentSong('afrique/harpe-tristesse.mp3', 'Le prix de la liberté', 'Chacha 243', seconds: 72),
  // « Comprenez mon émotion », en 1990 : la harpe joue le temps de la fiche, puis s'arrête.
  'desire': MomentSong('afrique/harpe-foret.mp3', 'Au cœur de la jungle', 'Chacha 243', seconds: 20, fadeIn: 1),
  // La mort de Franco, en 1989 : la harpe dans la forêt, jusqu'au moment suivant.
  'mario': MomentSong(
    'afrique/harpe-foret.mp3',
    'Au cœur de la jungle',
    'Chacha 243',
    seconds: 78,
    level: 0.65,
    fadeIn: 3,
  ),
  // Le combat du siècle : la cloche du ring, les coups de gant, et la foule de Kinshasa qui chante.
  // Très doux, derrière le vol : 48 secondes, le temps d'aller de la nuit du combat à 1975.
  'bomaye': MomentSong('afrique/ali-bomaye.mp3', 'Ali, boma ye !', 'Kinshasa 1974', seconds: 48, level: 0.4),
  // La descente sur le boulevard : l'extrait de 9 à 30 secondes, en boucle et doucement, jusqu'à ce que l'avion remonte.
  'boulevard': MomentSong(
    'afrique/boulevard-atterrissage.mp3',
    'Atterrissage au boulevard',
    'Chacha 243',
    seconds: 21,
    level: 0.3,
    fadeIn: 1,
  ),
  'viva': MomentSong('afrique/tam-tam-village.mp3', 'Tam-tams de la route', 'Chacha 243', seconds: 70),
  // La naissance de Wenge Musica, juillet 1981 : 30 secondes de rumba, écoutées jusqu'au bout ;
  // aucun autre moment ne vient pendant la musique.
  'wenge': MomentSong('afrique/rumba-jeunesse.mp3', 'La jeunesse', 'Chacha 243', seconds: 30, level: 0.6, fadeIn: 0.5),
  'koffi': MomentSong('afrique/tam-tam-village.mp3', 'Tam-tams de la route', 'Chacha 243', seconds: 70),
  'kester': MomentSong('afrique/harpe-tristesse.mp3', 'Le prix de la liberté', 'Chacha 243', seconds: 72),
  'reveil': MomentSong(
    'afrique/tam-tam-detresse.mp3',
    'Tam-tams de guerre',
    'Chacha 243',
    seconds: 78,
    level: 0.6,
    fadeIn: 5,
  ),
  // Les tam-tams des moments difficiles : doux, ils réconfortent sans couvrir le vol.
  'louange': MomentSong(
    'afrique/tam-tam-detresse.mp3',
    'Tam-tams de guerre',
    'Chacha 243',
    seconds: 45,
    level: 0.55,
    fadeIn: 6,
  ),
  // La dernière ligne droite, jusqu'au 30 juin 2027 : elle commence bas, puis remonte.
  'fally2006': MomentSong(
    'afrique/tam-tam-village.mp3',
    'Tam-tams de la route',
    'Chacha 243',
    seconds: 66,
    level: 0.7,
    fadeIn: 2,
  ),
  // Fally Ipupa fait chevalier du Léopard : la chanson joue tout bas, jusqu'au bout, puis Indépendance Cha Cha reprend.
  'fally2026': MomentSong(
    'afrique/fally-chevalier.mp3',
    'Chevalier du Léopard',
    'Kinshasa 2026',
    seconds: 40,
    level: 0.3,
    fadeIn: 2,
    then: 'fond',
  ),
  // La rencontre sur l'Outeniqua, mai 1997 : 14 secondes qui bougent, le temps de la grande fiche ;
  // puis Indépendance Cha Cha reprend, sans silence.
  'bateau': MomentSong(
    'afrique/ndombolo-bateau.mp3',
    'Le bateau',
    'Chacha 243',
    seconds: 14,
    level: 0.7,
    fadeIn: 0.3,
    then: 'fond',
  ),
  // Adieu Papa Wemba, avril 2016 : 46 secondes de rumba, un peu bas, écoutées jusqu'au bout ;
  // aucun autre moment ne vient pendant la musique.
  // Adieu Alain Moloto, août 2013 : 20 secondes de gospel avec la grande fiche, écoutées jusqu'au bout ;
  // aucun autre moment ne vient pendant la musique, puis la musique du vol reprend en fondu.
  'chantre': MomentSong(
    'afrique/gospel-chantre.mp3',
    'Le chantre',
    'Chacha 243',
    seconds: 20,
    level: 0.6,
    fadeIn: 0.8,
    then: 'fond',
  ),
  'wemba': MomentSong('afrique/rumba-souvenir.mp3', 'Le souvenir', 'Chacha 243', seconds: 46, level: 0.45, fadeIn: 2),
  // La naissance de Zaïko Langa Langa, fin 1969 : l'extrait de « Mbrouss » (3 min 38 à 4 min 48), puis la musique du vol.
  'zaiko': MomentSong(
    'afrique/zaiko-mbrouss.mp3',
    'Mbrouss',
    'Zaïko Langa Langa',
    seconds: 70,
    level: 0.55,
    fadeIn: 1,
    then: 'fond',
  ),
  // La naissance du MPR, en 1967 : le pays s'appelle encore le Congo, et son hymne est « Debout Congolais ».
  'mprhymne': MomentSong(
    'congo-hymne.mp3',
    'Debout Congolais',
    'Hymne national du Congo (1960 – 1971)',
    seconds: 46,
    level: 0.6,
    fadeIn: 1,
    then: 'fond',
  ),
  'moloto': MomentSong(
    'afrique/reveil-tam-tams.mp3',
    'Le réveil des tam-tams',
    'Chacha 243',
    seconds: 60,
    level: 0.45,
    fadeIn: 3,
  ),
};
