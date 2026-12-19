/// Les moments marquants du 30 juin 1960 au 30 juin 2027.
///
/// Les dates suivent le document de conception ; chacune doit encore être validée par
/// des historiens avant la sortie.
enum EventKind {
  /// Médaillon à attraper : une vie.
  life,

  /// Médaillon doré : une vie, des confettis aux couleurs du drapeau.
  glory,

  /// Moment difficile : une zone d'orages à traverser.
  obstacle,

  /// Pause de recueillement, sans médaillon.
  memory,
}

/// Une question sur un moment : trois réponses, la bonne, ce qu'il faut retenir, et une photo à regarder.
class EventQuestion {
  const EventQuestion(this.question, this.options, this.answer, this.why, {this.photo});

  final String question;
  final List<String> options;
  final int answer;
  final String why;
  final String? photo;
}

class HistoryEvent {
  const HistoryEvent(
    this.year,
    this.kind,
    this.date,
    this.city,
    this.title,
    this.text, {
    this.war = false,
    this.volcano = false,
    this.photo,
    this.photo2,
    this.song,
    this.big = false,
    this.medal,
    this.intro,
    this.tag,
    this.balls = false,
    this.brief,
    this.tribute = false,
    this.lifespan,
    this.ask,
  });

  /// Un hommage : le vol fait une courte pause, la grande photo s'affiche (les deux en alternance), puis le texte.
  /// Un grand moment de gloire (le combat du siècle) se montre de la même façon, en grand.
  final bool tribute;

  /// Une question posée juste après la grande photo, pour retenir ce qu'on vient d'apprendre.
  final EventQuestion? ask;

  /// Les années de vie, sous le nom, dans l'hommage (« 1966 – 2024 »).
  final String? lifespan;

  /// Une ligne pour comprendre, sous le titre de la fiche en vol (qui est Mutamba, ce que disent les accords…).
  final String? brief;

  /// Des ballons de football traversent le ciel : chacun apporte un peu de kérosène et d'entretien.
  final bool balls;

  /// Une étiquette propre à ce moment, à la place de celle de son genre.
  final String? tag;

  /// Année décimale (1974.83 = fin octobre 1974).
  final double year;
  final EventKind kind;
  final String date;
  final String city;
  final String title;
  final String text;

  /// Un moment de guerre : pas d'orages, mais des vagues d'avions de chasse (voir war_zones.dart).
  final bool war;

  /// Une éruption : on voit le volcan cracher sa lave sous l'avion.
  final bool volcano;

  /// La vignette d'archive (clé de archivePhotos) et la chanson du moment (clé de momentSongs).
  final String? photo;
  final String? song;

  /// Une seconde photo, qui alterne en fondu avec la première dans la fiche (le combat, après la poignée de main).
  final String? photo2;

  /// Un grand tournant (prise de pouvoir, changement de pays, passation) :
  /// le ciel entre en ébullition, le drapeau change sous tes yeux.
  final bool big;

  /// Le nom écrit sur la plaque du médaillon, à la place de l'année.
  final String? medal;

  /// Ce qu'il faut savoir en une ligne, annoncé avant que le médaillon arrive.
  final String? intro;

  int get yearLabel => year.floor();
}

/// Juste après le premier décollage, les deux visages de l'Indépendance passent devant l'avion.
/// Ils ne sont pas dans la frise : ils ouvrent le vol.
const independenceFaces = <HistoryEvent>[
  HistoryEvent(
    1960.5,
    EventKind.glory,
    '30 juin 1960',
    'Léopoldville',
    'Patrice Emery Lumumba',
    "Premier ministre du Congo indépendant. Le 30 juin 1960, devant le roi des Belges, il rappelle les souffrances de la colonisation et promet un pays libre et digne.",
    photo: 'lumumba',
    medal: 'Lumumba',
  ),
  HistoryEvent(
    1960.5,
    EventKind.glory,
    '30 juin 1960',
    'Léopoldville',
    'Joseph Kasa-Vubu',
    "Premier président de la République du Congo. Chef de l'Abako, il proclame avec Lumumba la naissance du pays indépendant.",
    photo: 'kasavubu',
    medal: 'Kasa-Vubu',
  ),
];

const historyEvents = <HistoryEvent>[
  HistoryEvent(
    1960.5,
    EventKind.glory,
    '30 juin 1960',
    'Kinshasa (Léopoldville)',
    'Indépendance',
    "Le 30 juin 1960, après 75 ans de colonisation belge, le Congo devient un pays libre. Le roi des Belges, Baudouin, vient à Léopoldville ; Joseph Kasa-Vubu devient président et Patrice Lumumba Premier ministre. Le soir, toute la ville danse sur « Indépendance Cha Cha » de Grand Kallé et l'African Jazz.",
    photo: 'kalle',
    song: 'chacha',
  ),
  HistoryEvent(
    1960.53,
    EventKind.obstacle,
    'juillet 1960 – janvier 1963',
    'Lubumbashi (Élisabethville)',
    'Sécession du Katanga',
    'Le 11 juillet 1960, Moïse Tshombe, chef de la Conakat, proclame l\'indépendance du Katanga. Le pays traverse sa première grande crise.',
    war: true,
    photo: 'tshombe',
  ),
  HistoryEvent(
    1960.6,
    EventKind.obstacle,
    'août 1960',
    'Mbuji-Mayi (Bakwanga)',
    'Sécession du Sud-Kasaï',
    'Le 8 août 1960, Albert Kalonji proclame l\'État autonome du Sud-Kasaï, à côté du Katanga de Moïse Tshombe. Le pays est coupé en morceaux jusqu\'en 1962–1963.',
    war: true,
    photo: 'secessions',
  ),
  HistoryEvent(
    1960.8,
    EventKind.life,
    'depuis 1922',
    'Léopoldville',
    'Bralima et Marsavco',
    "Bien avant l'indépendance, le pays fabrique lui-même sa bière et son savon. La Marsavco naît en 1922 et fait le savon et l'huile ; la Bralima naît le 23 octobre 1923 et sort sa première bière Primus en 1926. Ces usines donnent du travail à des milliers de Congolais.",
  ),
  HistoryEvent(
    1960.82,
    EventKind.life,
    'depuis 1909',
    'Léopoldville',
    'La Banque commerciale du Congo',
    'Née en 1909 sous le nom de Banque du Congo belge, la BCDC est la plus ancienne banque commerciale du pays : '
        'elle garde l\'argent des familles et des commerces avant et après l\'indépendance.',
    photo: 'bcdc',
  ),
  HistoryEvent(
    1961.05,
    EventKind.memory,
    '17 janvier 1961',
    'Katanga',
    'Assassinat de Patrice Lumumba',
    'Patrice Emery Lumumba, premier Premier ministre du Congo, est assassiné au Katanga avec Maurice Mpolo et Joseph Okito. Un moment de silence.',
    tag: 'À SAVOIR · BOYEBI',
    photo: 'lumumba',
  ),
  HistoryEvent(
    1961.2,
    EventKind.life,
    'années 1960',
    'Léopoldville',
    'Franco et l\'OK Jazz font danser le pays',
    "Franco Luambo Makiadi, né en 1938, joue de la guitare depuis qu'il est enfant. En 1956, il fonde avec ses amis l'OK Jazz, qui deviendra le TPOK Jazz. Au début des années 1960, leurs chansons de rumba passent dans tous les bars, à la radio et dans les fêtes du pays.",
    song: 'okjazz',
  ),
  HistoryEvent(
    1961.49,
    EventKind.life,
    '29 juin 1961',
    'Kinshasa',
    'Naissance d\'Air Congo',
    "En juin 1961, le pays a sa propre compagnie d'avions : Air Congo. Ses premiers avions à hélices, des DC-3, DC-4 et DC-6, relient Léopoldville aux grandes villes du pays. En 1971, elle deviendra Air Zaïre.",
  ),
  HistoryEvent(
    1964.04,
    EventKind.obstacle,
    '16 janvier 1964',
    'Kwilu (Idiofa, Gungu)',
    'Rébellion de Pierre Mulele',
    "Pierre Mulele, ancien ministre de Lumumba, revient de Chine et soulève la province du Kwilu en janvier 1964. Ses combattants, souvent des jeunes paysans, veulent chasser le pouvoir de Léopoldville. La rébellion durera jusqu'en 1968.",
    photo: 'mulele',
  ),
  HistoryEvent(
    1964.46,
    EventKind.glory,
    'juin 1964',
    'Kamanyola, Sud-Kivu',
    'La bataille de Kamanyola',
    'Face aux rebelles Simba qui tiennent l\'Est, l\'armée de Mobutu garde le pont de Kamanyola, à la frontière du Rwanda et du Burundi, '
        'et remporte une victoire qui compte. Mobutu en fera le nom de sa division d\'élite, puis celui du grand stade de Kinshasa.',
    photo: 'kamanyola',
  ),
  HistoryEvent(
    1964.47,
    EventKind.life,
    '22 juin 1964',
    'Kinshasa',
    'La banque du pays',
    'La Banque nationale du Congo, créée en 1961, entre en fonction : elle émet la monnaie. Elle deviendra la Banque du Zaïre, puis la Banque centrale du Congo. La Banque commerciale du Congo, elle, remonte à 1909.',
    photo: 'bcc',
  ),
  HistoryEvent(
    1964.5,
    EventKind.obstacle,
    '1964',
    'Kisangani (Stanleyville)',
    'Rébellions',
    "En 1964, des rebelles qu'on appelle les Simba (« lions » en swahili) prennent une grande partie de l'Est et du centre du pays. En août, ils s'emparent de Stanleyville, l'actuelle Kisangani. Le pays vit des mois de combats et de peur.",
    war: true,
  ),
  HistoryEvent(
    1965.9,
    EventKind.life,
    '24 novembre 1965',
    'Kinshasa',
    'Mobutu prend le pouvoir',
    'Le général Joseph-Désiré Mobutu prend le pouvoir. Il le gardera plus de 30 ans. Sa toque de léopard devient son image. '
        'Le pays garde encore son nom et son drapeau : tout changera pas à pas, la monnaie en 1967, puis le pays, '
        'le drapeau et Air Zaïre en 1971.',
    brief:
        'Par un coup d\'État, le général Mobutu écarte le président Kasa-Vubu. Il gardera le pouvoir plus de 30 ans.',
    photo: 'mobututoque',
    big: true,
  ),
  HistoryEvent(
    1966.42,
    EventKind.memory,
    '2 juin 1966',
    'Kinshasa',
    'Les martyrs de la Pentecôte',
    "Le 2 juin 1966, jour de la Pentecôte, quatre hommes politiques, Évariste Kimba, Jérôme Anany, Emmanuel Bamba et Alexandre Mahamba, sont accusés de complot contre Mobutu et pendus devant la foule à Kinshasa. Plus tard, le grand stade de Kinshasa prendra leur nom : le stade des Martyrs.",
    brief:
        'Quatre anciens ministres, accusés de complot, sont pendus devant la foule. Le stade des Martyrs porte leur nom.',
  ),
  HistoryEvent(
    1966.5,
    EventKind.life,
    '1er juillet 1966',
    'Tout le pays',
    'Les villes changent de nom',
    "En 1966, les villes quittent leurs noms coloniaux, donnés par les Belges : Léopoldville devient Kinshasa, Élisabethville devient Lubumbashi, Stanleyville devient Kisangani. Le pays reprend des noms de chez lui.",
  ),
  HistoryEvent(
    1967.0,
    EventKind.life,
    '2 janvier 1967',
    'Lubumbashi',
    'La Gécamines',
    'Les mines de cuivre du Katanga, jusque-là à l\'Union minière, deviennent congolaises (Gécomin, puis Gécamines en 1972). Le terril de Lubumbashi en est le symbole.',
    brief: 'Les mines de cuivre du Katanga, belges jusque-là, deviennent congolaises.',
    photo: 'gecamines',
  ),
  HistoryEvent(
    1967.38,
    EventKind.life,
    '20 mai 1967',
    'N\'Sele',
    'Naissance du MPR',
    'Mobutu fonde le Mouvement populaire de la révolution. En 1970, il devient le seul parti permis, puis le parti-État : '
        'chaque citoyen en est membre. Le pays s\'appelle encore le Congo : il ne deviendra le Zaïre qu\'en 1971, '
        'et son hymne est toujours « Debout Congolais ».',
    brief:
        'Le parti de Mobutu naît à N\'Sele, avec la torche pour symbole. Le pays s\'appelle encore le Congo ; le Zaïre viendra en 1971.',
    photo: 'mpr',
    song: 'mprhymne',
  ),
  HistoryEvent(
    1967.48,
    EventKind.life,
    '24 juin 1967',
    'Kinshasa',
    'Nouvelle monnaie : le zaïre',
    'Une nouvelle monnaie, le zaïre, remplace le franc congolais : 1 zaïre vaut 1 000 francs. Ton portefeuille passe en zaïres. '
        'La monnaie prend le nom du fleuve avant le pays : le Congo deviendra le Zaïre en 1971.',
    brief:
        'Le franc congolais laisse place au zaïre : 1 zaïre vaut 1 000 francs. Le pays, lui, s\'appelle encore le Congo.',
    photo: 'billet1z',
  ),
  HistoryEvent(
    1968.06,
    EventKind.glory,
    '21 janvier 1968',
    'Addis-Abeba',
    'Champions d\'Afrique',
    "En janvier 1968, à Addis-Abeba, en Éthiopie, les Léopards du Congo-Kinshasa battent le Ghana 1 à 0 en finale, grâce à un but de Pierre Kalala. C'est la première Coupe d'Afrique des nations du pays : tout Kinshasa fête ses champions.",
    brief: 'Les Léopards battent le Ghana 1 à 0 à Addis-Abeba : première Coupe d\'Afrique du Congo.',
    medal: 'CAN 1968',
    intro: 'Première Coupe d\'Afrique pour le Congo · attrape les ballons',
    balls: true,
  ),
  HistoryEvent(
    1968.76,
    EventKind.memory,
    'octobre 1968',
    'Kinshasa',
    'Mort de Pierre Mulele',
    "En septembre 1968, on promet à Pierre Mulele le pardon s'il rentre au pays. Il revient à Kinshasa, mais il est arrêté, jugé et exécuté début octobre. Sa mort choque beaucoup de Congolais.",
    brief: 'Rentré d\'exil sur une promesse d\'amnistie, l\'ancien chef de la rébellion du Kwilu est exécuté.',
    photo: 'mulele',
  ),
  HistoryEvent(
    1969.42,
    EventKind.memory,
    '4 juin 1969',
    'Kinshasa',
    'Les étudiants de Lovanium',
    'Les étudiants de l\'université Lovanium marchent pour demander de meilleures conditions d\'études. '
        'L\'armée tire sur le cortège : plusieurs jeunes tombent, d\'autres sont arrêtés et jugés. '
        'Chaque 4 juin, le pays se souvient de ses étudiants martyrs.',
    photo: 'lovanium',
    tribute: true,
  ),
  HistoryEvent(
    1969.6,
    EventKind.life,
    '1969',
    'Kinshasa',
    'Le Batteur de tam-tam',
    'À l\'entrée de la première Foire internationale de Kinshasa (FIKIN), le sculpteur André Lufwa Mawidi dresse '
        'une grande statue blanche : un homme qui frappe son tam-tam. Elle salue un batteur légendaire des années 1950, '
        'venu de Ndibu, au Kongo Central. Elle veille toujours sur la FIKIN.',
    photo: 'tamtam',
    photo2: 'tamtambatteur',
    tribute: true,
    tag: 'SAVIEZ-VOUS ?',
    medal: 'FIKIN 1969',
    brief: 'À l\'entrée de la FIKIN, la statue d\'André Lufwa salue un grand batteur du Kongo Central.',
    ask: EventQuestion(
      'Qui a sculpté le Batteur de tam-tam de la FIKIN ?',
      ['André Lufwa Mawidi', 'Papa Wemba', 'Olivier-Clément Cacoub'],
      0,
      'André Lufwa Mawidi, professeur à l\'Académie des beaux-arts de Kinshasa, en 1969.',
      photo: 'tamtam',
    ),
  ),
  HistoryEvent(
    1969.98,
    EventKind.life,
    '24 décembre 1969',
    'Kinshasa',
    'Naissance de Zaïko Langa Langa',
    'Des jeunes de Kinshasa fondent Zaïko Langa Langa. Avec Nyoka Longo et Papa Wemba, ils inventent une rumba '
        'plus rapide et plus jeune : l\'école de toute une génération de musiciens.',
    photo: 'zaiko',
    brief: 'Nyoka Longo, Papa Wemba et leurs amis inventent une nouvelle rumba.',
    medal: 'Zaïko',
    song: 'zaiko',
  ),
  HistoryEvent(
    1970.4,
    EventKind.life,
    '1970 – 1974',
    'Kinshasa',
    'La tour de l\'Échangeur',
    'À Limete, les quatre colonnes de béton de la tour de l\'Échangeur montent vers le ciel : 210 mètres. '
        'Voulue par Mobutu en mémoire de Lumumba, dessinée par l\'architecte Olivier-Clément Cacoub, elle reste '
        'inachevée en 1974. Elle est devenue le symbole de Kinshasa.',
    photo: 'echangeur',
    photo2: 'echangeur2022',
    tribute: true,
    tag: 'SAVIEZ-VOUS ?',
    medal: 'Tour de l\'Échangeur',
    brief: 'À Limete, la tour de l\'Échangeur monte jusqu\'à 210 mètres.',
    ask: EventQuestion(
      'Combien mesure la tour de l\'Échangeur de Limete ?',
      ['110 mètres', '210 mètres', '310 mètres'],
      1,
      '210 mètres : quatre colonnes de béton, construites de 1970 à 1974.',
      photo: 'echangeurcolonnes',
    ),
  ),
  HistoryEvent(
    1970.95,
    EventKind.glory,
    '12 décembre 1970',
    'Paris',
    'Tabu Ley à l\'Olympia',
    'Tabu Ley Rochereau et son orchestre Afrisa chantent à l\'Olympia de Paris : c\'est la première fois qu\'un artiste '
        'd\'Afrique noire monte sur cette scène. La rumba congolaise part à la conquête du monde.',
    photo: 'tabuley',
    brief: 'Premier artiste d\'Afrique noire sur la scène de l\'Olympia.',
    medal: 'Tabu Ley',
    song: 'tabuley',
  ),
  HistoryEvent(
    1971.82,
    EventKind.life,
    '27 octobre 1971',
    'Kinshasa',
    'Le pays devient le Zaïre',
    'Le Congo prend le nom de sa monnaie et de son fleuve : il devient la République du Zaïre. Nouveau drapeau, '
        'la main tenant la torche, nouvel hymne, « La Zaïroise », et Air Congo devient Air Zaïre.',
    brief: 'Le Congo prend le nom du fleuve : République du Zaïre. « La Zaïroise » devient l\'hymne national.',
    photo: 'zaire',
    song: 'hymne',
    big: true,
  ),
  HistoryEvent(
    1972.03,
    EventKind.life,
    'janvier 1972',
    'Kinshasa',
    'Mobutu Sese Seko',
    'Avec l\'« authenticité », Joseph-Désiré Mobutu abandonne son prénom chrétien et devient Mobutu Sese Seko Kuku Ngbendu '
        'wa Za Banga. En février, le MPR demande à chaque Zaïrois de prendre un nom zaïrois.',
    brief:
        'Avec l\'« authenticité », Joseph-Désiré Mobutu abandonne son prénom chrétien. Tous les Zaïrois doivent faire pareil.',
    photo: 'mobutu',
  ),
  HistoryEvent(
    1972.4,
    EventKind.life,
    '1972',
    'Kinshasa',
    'Mama Yemo, l\'hôpital de la capitale',
    'Né comme dispensaire pour les Congolais au début du siècle (1912 ou 1924, selon les sources), l\'Hôpital général de '
        'Kinshasa prend en 1972 le nom de Mama Yemo, la mère de Mobutu. Le nom est abandonné en 1997 ; la population, elle, '
        'continue de dire « Mama Yemo ».',
    brief:
        'L\'Hôpital général de Kinshasa prend le nom de la mère de Mobutu. Les Kinois disent toujours « Mama Yemo ».',
    photo: 'mamayemo',
  ),
  HistoryEvent(
    1972.8,
    EventKind.glory,
    '1972',
    'Inga (Bas-Congo)',
    'Le barrage d\'Inga',
    'Sur les rapides du fleuve Congo, le premier barrage d\'Inga commence à produire de l\'électricité : 351 mégawatts. '
        'Le grand fleuve devient une source de lumière pour le pays.',
    photo: 'inga1',
    brief: 'Le premier barrage d\'Inga, sur les rapides du fleuve Congo.',
    medal: 'Inga',
  ),
  HistoryEvent(
    1973.91,
    EventKind.obstacle,
    '30 novembre 1973',
    'Kinshasa',
    'La zaïrianisation',
    'Mobutu annonce que les commerces, les plantations et les entreprises des étrangers passent aux mains de Zaïrois. '
        'Beaucoup de nouveaux patrons ne savent pas les gérer : les rayons se vident, les prix montent.',
    photo: 'zairianisation',
    brief: 'Les commerces des étrangers sont donnés à des Zaïrois.',
  ),
  HistoryEvent(
    1973.96,
    EventKind.glory,
    '16 décembre 1973',
    'Kinshasa',
    'Vita Club champion d\'Afrique',
    'Battu 4-2 à Kumasi, l\'AS Vita Club renverse l\'Asante Kotoko 3-0 au stade du 20 Mai : '
        'le club de Kinshasa devient champion d\'Afrique des clubs.',
    photo: 'vita73',
    brief: 'Battu 4-2 à l\'aller, le club gagne 3-0 au retour à Kinshasa.',
    medal: 'Vita Club',
    balls: true,
  ),
  HistoryEvent(
    1974.2,
    EventKind.glory,
    '14 mars 1974',
    'Le Caire',
    'Deuxième titre africain',
    'Les Léopards du Zaïre battent la Zambie 2 à 0 en finale rejouée : le capitaine Kidumu soulève la coupe. Le Zaïre est encore champion d\'Afrique.',
    photo: 'can74',
    medal: 'CAN 1974',
    intro: 'Deuxième Coupe d\'Afrique · attrape les ballons',
    balls: true,
  ),
  HistoryEvent(
    1974.52,
    EventKind.glory,
    'juin 1974',
    'Allemagne',
    'Les Léopards à la Coupe du monde',
    "En juin 1974, le Zaïre est le premier pays d'Afrique noire à jouer une Coupe du monde, en Allemagne. Face au Brésil, à l'Écosse et à la Yougoslavie, les Léopards perdent leurs trois matchs, mais tout le pays est fier d'eux.",
    photo: 'mondial74',
    medal: 'Mondial 74',
    intro: 'Premier pays d\'Afrique noire à la Coupe du monde',
  ),
  HistoryEvent(
    1974.7,
    EventKind.glory,
    'septembre 1974',
    'Kinshasa',
    'Festival Zaïre 74',
    "En septembre 1974, juste avant le combat Ali – Foreman, Kinshasa reçoit un grand festival de musique. James Brown, B.B. King, Miriam Makeba, Franco et Tabu Ley chantent devant des milliers de spectateurs au stade du 20 Mai.",
  ),
  HistoryEvent(
    1974.83,
    EventKind.glory,
    '30 octobre 1974',
    'Kinshasa',
    'Ali – Foreman',
    'Vers 4 heures du matin, au stade du 20 Mai, Mohamed Ali bat George Foreman par KO au 8e round '
        'et redevient champion du monde des poids lourds. Toute la foule de Kinshasa chante « Ali, boma ye ! » : '
        'c\'est « le combat du siècle », the Rumble in the Jungle.',
    photo: 'aliko',
    photo2: 'aliforeman',
    tribute: true,
    song: 'bomaye',
    medal: 'Combat du siècle',
    brief: 'Au stade du 20 Mai, Ali met Foreman KO au 8e round : « le combat du siècle ».',
  ),
  HistoryEvent(
    1975.6,
    EventKind.obstacle,
    'août – novembre 1975',
    'Frontière angolaise',
    'La guerre d\'Angola',
    'Le 11 novembre 1975, l\'Angola devient indépendant en pleine guerre civile. L\'armée zaïroise entre en Angola ; '
        'à Kifangondo, près de Luanda, la bataille tourne mal et les soldats rentrent début 1976.',
    war: true,
  ),
  HistoryEvent(
    1976.7,
    EventKind.obstacle,
    '1976',
    'Yambuku (Équateur)',
    'Première épidémie d\'Ebola',
    "En 1976, une maladie inconnue et très dangereuse frappe Yambuku, un village de l'Équateur. Les médecins découvrent un nouveau virus et lui donnent le nom d'une rivière toute proche : Ebola. C'est la première fois qu'on le voit dans le monde.",
  ),
  HistoryEvent(
    1977.12,
    EventKind.glory,
    'février 1977',
    'Kinshasa',
    'Naissance de Viva la Musica',
    "En 1977, Papa Wemba, ancien chanteur de Zaïko Langa Langa, fonde son orchestre, Viva la Musica, dans son « village Molokaï » à Matonge. Il devient aussi le roi de la Sape : s'habiller avec élégance devient tout un art, connu jusqu'à Paris.",
    song: 'viva',
  ),
  HistoryEvent(
    1977.2,
    EventKind.obstacle,
    '1977',
    'Katanga (Shaba)',
    'Guerre du Shaba I',
    "En mars 1977, des rebelles du FLNC, d'anciens gendarmes katangais réfugiés en Angola, entrent au Shaba, le nom du Katanga à l'époque. Ils avancent vers les villes minières. Avec l'aide de soldats marocains, l'armée zaïroise les repousse : on l'appelle la guerre des 80 jours.",
    war: true,
  ),
  HistoryEvent(
    1978.4,
    EventKind.obstacle,
    'mai 1978',
    'Kolwezi',
    'Guerre du Shaba II',
    "En mai 1978, les rebelles du FLNC reviennent et prennent Kolwezi, la ville du cuivre et du cobalt. Des habitants et des étrangers sont pris au piège. Des parachutistes français et belges sautent sur la ville et la reprennent en quelques jours.",
    war: true,
  ),
  HistoryEvent(
    1980.35,
    EventKind.glory,
    '2 – 6 mai 1980',
    'Kinshasa',
    "Première visite du pape Jean-Paul II",
    "Du 2 au 6 mai 1980, Jean-Paul II vient au Zaïre : c'est la première fois qu'un pape pose le pied dans le pays, et son tout premier voyage en Afrique. Accueilli par le cardinal Malula, il célèbre de grandes messes à Kinshasa et à Kisangani, et ordonne de nouveaux évêques africains.",
    photo: 'jeanpaul2',
    medal: 'Jean-Paul II · 1980',
    intro: 'Le pape Jean-Paul II arrive au Zaïre',
  ),
  HistoryEvent(
    1981.54,
    EventKind.life,
    'juillet 1981',
    'Kinshasa',
    'Naissance de Wenge Musica',
    "En juillet 1981, des jeunes de Kinshasa, autour de Didier Masela et de Werrason, fondent Wenge Musica. Fin 1982, JB Mpiana les rejoint, puis prend la tête du groupe. Leur rumba, jeune et pleine d'énergie, fait danser toute une génération. En 1997, le groupe se sépare en deux : Wenge BCBG de JB Mpiana et Wenge Maison Mère de Werrason.",
    photo: 'wenge',
    song: 'wenge',
  ),
  HistoryEvent(
    1982.12,
    EventKind.life,
    '15 février 1982',
    'Kinshasa',
    'Naissance de l\'UDPS',
    'Le 15 février 1982, Étienne Tshisekedi wa Mulumba et douze autres parlementaires fondent l\'Union pour la démocratie '
        'et le progrès social : le premier parti d\'opposition face au parti unique de Mobutu. Son fondateur, « le Sphinx '
        'de Limete », en restera la grande figure.',
    photo: 'etienne',
    photo2: 'etienneudps',
  ),
  HistoryEvent(
    1982.5,
    EventKind.glory,
    '1982',
    'Inga – Kolwezi',
    'Inga II et la ligne Inga–Shaba',
    'Le deuxième barrage d\'Inga s\'allume, et une ligne électrique de plus de 1 700 km porte son courant jusqu\'aux '
        'mines du Shaba. Pendant des années, c\'est la plus longue ligne de ce genre au monde.',
    photo: 'inga2',
    brief: 'Le courant d\'Inga part jusqu\'aux mines du Shaba, à 1 700 km.',
    medal: 'Inga II',
  ),
  HistoryEvent(
    1982.9,
    EventKind.life,
    '1982',
    'Kinshasa',
    'King Kester Emeneya et Victoria Eleison',
    'Kester Emeneya, chanteur vedette de Viva la Musica, quitte Papa Wemba et fonde Victoria Eleison. '
        'On l\'appelle « King Kester » : il devient l\'un des grands noms de la rumba des années 1980.',
    photo: 'kester',
    medal: 'King Kester',
    song: 'kester',
  ),
  HistoryEvent(
    1983.38,
    EventKind.glory,
    '20 mai 1983',
    'Matadi',
    'Le pont Maréchal',
    'Construit avec le Japon, le pont suspendu de Matadi est ouvert : 722 mètres au-dessus du fleuve Congo, le seul passage '
        'entre Kinshasa et le port. Il s\'appelle d\'abord pont Maréchal, en l\'honneur de Mobutu.',
    photo: 'pontmarechal',
  ),
  HistoryEvent(
    1983.5,
    EventKind.life,
    '1983',
    'Kinshasa',
    'Koffi Olomidé se lance en solo',
    'Né le 13 juillet 1956 à Kisangani, Antoine Christophe Agbepa Mumba, dit Koffi Olomidé, écrit d\'abord des chansons '
        'pour Papa Wemba. En 1983, il se lance en solo avec l\'album « Ngounda », puis fonde le Quartier Latin '
        'International en 1986. On l\'appelle « le Grand Mopao » : il devient une star de la rumba en Afrique et en Europe.',
    photo: 'koffi',
    medal: 'Grand Mopao',
    song: 'koffi',
  ),
  HistoryEvent(
    1984.52,
    EventKind.life,
    '1er – 15 juillet 1984',
    'Tout le pays',
    'Le recensement',
    'Du 1er au 15 juillet 1984, le Zaïre fait son premier recensement scientifique : des agents passent de maison en '
        'maison dans tout le pays et comptent environ 30 millions d\'habitants.',
  ),
  HistoryEvent(
    1985.62,
    EventKind.glory,
    '14 – 16 août 1985',
    'Kinshasa',
    'Deuxième visite de Jean-Paul II',
    "Cinq ans après sa première visite, le pape Jean-Paul II revient au Zaïre, du 14 au 16 août 1985. Le 15 août, à Kinshasa, il déclare bienheureuse sœur Anuarite Nengapeta : cette religieuse, née en 1939 près de Wamba, a été tuée en 1964 pendant la rébellion parce qu'elle refusait de céder à un officier. C'est la première Zaïroise ainsi honorée. Le pape va aussi à Lubumbashi.",
    photo: 'jeanpaul2',
    medal: 'Jean-Paul II · 1985',
  ),
  HistoryEvent(
    1986.4,
    EventKind.life,
    '1986',
    'Kinshasa',
    "Telecel, le premier réseau de portables",
    "En 1986, l'homme d'affaires Miko Rwayitare lance Telecel au Zaïre : le premier réseau de téléphone portable d'Afrique au sud du désert du Sahara, ce qu'on appelle l'Afrique subsaharienne. Pour la première fois, on peut appeler sans fil, depuis sa voiture ou dans la rue. Les premiers téléphones sont gros comme une brique et coûtent très cher. Telecel ira ensuite dans plusieurs autres pays d'Afrique.",
    photo: 'telecel',
    brief: "Le premier réseau de téléphone portable d'Afrique au sud du Sahara.",
    medal: 'Telecel',
  ),
  HistoryEvent(
    1989.78,
    EventKind.memory,
    '12 octobre 1989',
    "Belgique, Kinshasa",
    'Franco Luambo Makiadi nous quitte',
    "Le 12 octobre 1989, Franco Luambo Makiadi, le « Grand Maître » de la rumba et chef du TPOK Jazz, meurt malade dans un hôpital en Belgique, à 51 ans. Son corps est ramené à Kinshasa : le pays observe quatre jours de deuil national, on vient lui dire adieu au Palais du Peuple, puis des milliers de Kinois l'accompagnent jusqu'au cimetière de la Gombe, où il repose.",
    photo: 'franco',
    song: 'mario',
    intro: 'Adieu au « Grand Maître » de la rumba',
  ),
  HistoryEvent(
    1990.31,
    EventKind.life,
    '24 avril 1990',
    'Kinshasa',
    '« Comprenez mon émotion »',
    'Le 24 avril 1990, Mobutu annonce la fin du parti unique : il accepte le multipartisme. Ému aux larmes, il dit « Comprenez mon émotion ». Sa phrase reste dans toutes les mémoires.',
    photo: 'emotion',
    medal: 'Mobutu · 1990',
    song: 'desire',
    intro: '« Comprenez mon émotion » · Mobutu accepte le multipartisme',
  ),
  HistoryEvent(
    1990.6,
    EventKind.life,
    'années 1990 (à confirmer)',
    'Ituri, Kinshasa',
    'Ayidini Abala, père du réveil',
    "Les églises de réveil sont des églises chrétiennes nouvelles, avec beaucoup de prière, de louange et de chants. Dans les années 1990, elles se répandent dans tout le pays et leurs chants passent partout. Le pasteur Ayidini Abala, né le 15 juillet 1927 en Ituri et fondateur de son église, est appelé le « père du réveil » au Congo.",
    brief: "Le pasteur qu'on appelle le « père du réveil » au Congo.",
    photo: 'abala',
    medal: 'Ayidini Abala',
    intro: 'Le père du réveil au Congo',
    song: 'reveil',
  ),
  HistoryEvent(
    1991.7,
    EventKind.obstacle,
    'septembre 1991',
    'Kinshasa',
    'Les pillages',
    'Les 23 et 24 septembre 1991, des militaires mal payés, puis une partie de la population, pillent magasins et usines '
        'de Kinshasa et d\'autres villes. L\'économie du Zaïre s\'effondre.',
  ),
  HistoryEvent(
    1992.12,
    EventKind.memory,
    '16 février 1992',
    'Kinshasa',
    'La marche des chrétiens',
    "Le 16 février 1992, des milliers de chrétiens marchent dans Kinshasa avec des bibles, des chapelets et des bougies. Sans armes, ils demandent la reprise de la Conférence nationale, que le pouvoir vient d'arrêter. Les soldats tirent sur la foule : de nombreux marcheurs sont tués.",
  ),
  HistoryEvent(
    1992.5,
    EventKind.life,
    '1991 – 1992',
    'Kinshasa',
    'Conférence nationale souveraine',
    "D'août 1991 à décembre 1992, près de 2 800 délégués venus de tout le pays se réunissent au Palais du Peuple, à Kinshasa : partis, églises, syndicats, associations. Chacun dit ce qui ne va pas et propose un avenir pour le Zaïre. Mgr Laurent Monsengwo la préside, et elle élit Étienne Tshisekedi Premier ministre.",
  ),
  HistoryEvent(
    1993.8,
    EventKind.obstacle,
    '22 octobre 1993',
    'Kinshasa',
    'Le nouveau zaïre',
    "En 1993, les prix montent chaque jour : c'est ce qu'on appelle l'hyperinflation. Il faut des liasses de billets pour acheter du pain. Le 22 octobre 1993, l'État crée une nouvelle monnaie, le nouveau zaïre : 1 nouveau zaïre vaut 3 millions d'anciens zaïres.",
    photo: 'billetnz',
  ),
  HistoryEvent(
    1994.55,
    EventKind.obstacle,
    '1994',
    'Goma',
    'Réfugiés et choléra',
    "En juillet 1994, après le génocide contre les Tutsi au Rwanda, plus d'un million de Rwandais fuient vers le Zaïre et arrivent à Goma en quelques jours. Dans les camps, l'eau propre manque, et le choléra, une maladie qui se transmet par l'eau sale, fait des dizaines de milliers de morts.",
  ),
  HistoryEvent(
    1994.7,
    EventKind.life,
    '14 septembre 1994',
    'Kinshasa',
    "Construction du stade des Martyrs",
    "Pendant cinq ans, de 1988 à 1993, des ouvriers chinois et zaïrois construisent à Kinshasa le plus grand stade du pays, payé grâce à la coopération avec la Chine. Il ouvre le 14 septembre 1994 avec 80 000 places. On l'appelle d'abord stade Kamanyola ; en 1997, il prend le nom de stade des Martyrs de la Pentecôte, en souvenir des quatre hommes pendus en public en 1966.",
    brief: "Le plus grand stade du pays, construit avec la Chine.",
    photo: 'stade',
  ),
  HistoryEvent(
    1995.4,
    EventKind.obstacle,
    '1995',
    'Kikwit',
    'Ebola à Kikwit',
    "En 1995, la fièvre Ebola revient, cette fois à Kikwit, une grande ville du Bandundu. La maladie se transmet par le contact avec les malades : environ 250 personnes meurent, dont beaucoup d'infirmiers et de médecins qui les soignaient. La ville est mise à l'écart pour arrêter l'épidémie.",
  ),
  HistoryEvent(
    1995.45,
    EventKind.memory,
    'juin 1995',
    'Kinshasa',
    'Fin d\'Air Zaïre',
    "Air Zaïre, la compagnie nationale née d'Air Congo, a de vieux avions et beaucoup de dettes. En 1995, elle s'arrête de voler. Le Zaïre n'a plus de grande compagnie nationale : de petites compagnies privées prennent sa place.",
  ),
  HistoryEvent(
    1996.02,
    EventKind.memory,
    '8 janvier 1996',
    'Kinshasa',
    'La catastrophe du marché Type K',
    'Un vieil Antonov chargé de marchandises ne parvient pas à décoller de l\'aéroport de N\'Dolo. Il quitte la piste '
        'et s\'écrase sur le marché Type K, plein de monde. Plus de 200 personnes perdent la vie, presque toutes au sol.',
    photo: 'typek',
    tribute: true,
  ),
  HistoryEvent(
    1996.75,
    EventKind.life,
    '18 octobre 1996',
    'Lemera (Sud-Kivu)',
    'Naissance de l\'AFDL',
    'À Lemera, quatre mouvements s\'unissent derrière Laurent-Désiré Kabila : l\'Alliance des forces démocratiques '
        'pour la libération du Congo. Le lendemain, Uvira tombe : la première guerre du Congo commence.',
    photo: 'lemera',
    brief: 'Laurent-Désiré Kabila prend la tête d\'une alliance de rebelles.',
    medal: 'AFDL',
  ),
  HistoryEvent(
    1996.8,
    EventKind.obstacle,
    'octobre 1996 – mai 1997',
    'De l\'est du Congo jusqu\'à Kinshasa',
    'Guerre de l\'AFDL',
    'Laurent-Désiré Kabila prend la tête de l\'AFDL. Soutenue par les armées du Rwanda, de l\'Ouganda et du Burundi, elle part de l\'Est et traverse le pays jusqu\'à Kinshasa.',
    photo: 'afdl',
    war: true,
  ),
  HistoryEvent(
    1997.38,
    EventKind.life,
    '17 mai 1997',
    'Kinshasa',
    'Le Zaïre redevient le Congo',
    'L\'AFDL de Laurent-Désiré Kabila entre à Kinshasa, Mobutu est parti. Le Zaïre redevient la République démocratique du Congo : '
        'le drapeau à l\'étoile revient, les FAZ deviennent les FAC, et le franc congolais remplacera le zaïre.',
    song: 'congo',
    big: true,
  ),
  HistoryEvent(
    1997.41,
    EventKind.life,
    '29 mai 1997',
    'Kinshasa, stade des Martyrs',
    'Mzee Laurent-Désiré Kabila prête serment',
    'Le 29 mai 1997, douze jours après l\'entrée de l\'AFDL à Kinshasa, Laurent-Désiré Kabila prête serment '
        'devant la foule du stade des Martyrs et devient le troisième président du Congo. Il a 57 ans ; '
        'on l\'appelle Mzee, « le sage ». Il dirige le pays jusqu\'à sa mort, le 16 janvier 2001.',
    photo: 'ldkserment',
    medal: 'Mzee · 1997',
    intro: 'Mzee Laurent-Désiré Kabila devient président',
  ),
  HistoryEvent(
    1997.68,
    EventKind.memory,
    '7 septembre 1997',
    'Rabat (Maroc)',
    'Mort de Mobutu',
    'Chassé de Kinshasa par l\'AFDL en mai, malade d\'un cancer, Mobutu Sese Seko meurt en exil à Rabat, à 66 ans, '
        'après 32 ans au pouvoir. Il repose au cimetière chrétien de Rabat, dans un petit mausolée marqué de ses initiales, MSS.',
    photo: 'mobutuobseques',
    photo2: 'mobutumausolee',
    tribute: true,
    lifespan: '1930 – 1997',
  ),
  HistoryEvent(
    1998.3,
    EventKind.life,
    '1998',
    'Kinshasa',
    'Hewa Bora Airways',
    'Trois petites compagnies, Zaire Airlines, Zaire Express et Congo Airlines, se réunissent et donnent Hewa Bora Airways, « le meilleur vent ». Elle deviendra la grande compagnie privée de Kinshasa, avec ses TriStar.',
    photo: 'hewabora',
  ),
  HistoryEvent(
    1998.49,
    EventKind.life,
    '30 juin 1998',
    'Kinshasa',
    'Retour du franc congolais',
    'Le franc congolais remplace le nouveau zaïre : 1 franc vaut 100 000 nouveaux zaïres. La Banque du Zaïre devient la Banque centrale du Congo.',
    photo: 'billet1f',
    song: 'monnaie',
  ),
  HistoryEvent(
    1998.57,
    EventKind.life,
    '27 juillet 1998',
    'Kinshasa',
    'Kabila renvoie ses anciens alliés',
    'Mzee Laurent-Désiré Kabila met fin à la coopération militaire avec le Rwanda et l\'Ouganda. '
        'Leurs soldats, venus avec l\'AFDL jusqu\'au pouvoir, doivent quitter le pays : ils se replient vers Goma, à l\'est.',
    medal: 'Juillet 1998',
    intro: 'Kabila rompt avec le Rwanda et l\'Ouganda',
  ),
  HistoryEvent(
    1998.6,
    EventKind.obstacle,
    '2 août 1998',
    'Goma, l\'est du Congo',
    'Deuxième guerre du Congo',
    'Depuis Goma, le RCD, une rébellion soutenue par le Rwanda et l\'Ouganda, prend les armes contre Kabila. '
        'L\'Angola, le Zimbabwe et la Namibie viennent aider Kinshasa : de nombreux pays de la région entrent dans la guerre.',
    war: true,
  ),
  HistoryEvent(
    1998.625,
    EventKind.life,
    '16 août 1998',
    'Goma, Nord-Kivu',
    'Le RCD naît à Goma',
    'Le 2 août 1998, des soldats se soulèvent à Goma ; le 4 août, des troupes rwandaises atterrissent à Kitona, '
        'à l\'ouest, pour marcher sur Kinshasa. Le 16 août, la rébellion prend son nom à Goma : le Rassemblement congolais '
        'pour la démocratie, le RCD, mené par Ernest Wamba dia Wamba et soutenu par le Rwanda et l\'Ouganda.',
  ),
  HistoryEvent(
    1998.65,
    EventKind.life,
    'fin août 1998',
    'Kinshasa, Bas-Congo',
    'L\'Angola et le Zimbabwe au secours de Kinshasa',
    'Mzee appelle le pays à résister et demande l\'aide de ses voisins. Les parachutistes du Zimbabwe arrivent à Kinshasa ; '
        'le 22 août, l\'armée angolaise entre par le Bas-Congo, reprend Kitona puis Matadi, et la Namibie les rejoint. '
        'Fin août, Kinshasa tient : les rebelles venus de l\'ouest reculent, la guerre se fixe à l\'est.',
  ),
  HistoryEvent(
    1998.85,
    EventKind.life,
    'fin 1998',
    'Gbadolite, Équateur',
    'Jean-Pierre Bemba et le MLC',
    'Jean-Pierre Bemba crée le Mouvement de libération du Congo, soutenu par l\'Ouganda. '
        'Depuis l\'Équateur, ses troupes combattent elles aussi le pouvoir de Kinshasa.',
    photo: 'bembamlc',
    medal: 'Bemba · MLC',
    intro: 'Jean-Pierre Bemba entre dans la guerre',
  ),
  HistoryEvent(
    1998.91,
    EventKind.memory,
    '28 novembre 1998',
    'Kinshasa',
    'Adieu Pépé Kallé',
    'Jean-Baptiste Kabasele Yampanya, la grande voix de l\'Empire Bakuba, s\'éteint à Kinshasa d\'une crise '
        'cardiaque, à 47 ans. Il avait pris le nom de Kallé en hommage à Grand Kallé, le père de la rumba moderne.',
    photo: 'pepekalle',
    tribute: true,
    lifespan: '1951 – 1998',
  ),
  HistoryEvent(
    1999.52,
    EventKind.life,
    '10 juillet 1999',
    'Lusaka, Zambie',
    'Le cessez-le-feu de Lusaka',
    'À Lusaka, le Congo, l\'Angola, la Namibie, le Zimbabwe, le Rwanda et l\'Ouganda signent un cessez-le-feu. '
        'Le MLC de Jean-Pierre Bemba signe le 1er août, le RCD le 31 août. Sur le terrain, les combats reprennent vite.',
    medal: 'Lusaka · 1999',
  ),
  HistoryEvent(
    1999.91,
    EventKind.life,
    '30 novembre 1999',
    'New York, Kinshasa',
    'Les Casques bleus de la MONUC',
    "Le 30 novembre 1999, l'ONU, l'organisation qui réunit presque tous les pays du monde, crée la MONUC. Des Casques bleus, des soldats venus de nombreux pays, arrivent au Congo pour surveiller le cessez-le-feu et aider à ramener la paix.",
  ),
  HistoryEvent(
    2000.13,
    EventKind.life,
    '19 février 2000',
    'Paris',
    'Koffi Olomidé remplit Bercy',
    'Koffi Olomidé est le premier artiste africain à remplir le Palais omnisports de Paris-Bercy. '
        'Malgré la guerre au pays, la rumba congolaise fait vibrer Paris.',
    medal: 'Bercy · Koffi',
  ),
  HistoryEvent(
    2000.45,
    EventKind.memory,
    'juin 2000',
    'Kisangani',
    'Guerre des Six Jours',
    "Du 5 au 10 juin 2000, les armées du Rwanda et de l'Ouganda, venues au Congo pendant la guerre, se battent entre elles dans la ville de Kisangani. Les obus tombent sur les maisons : des centaines d'habitants meurent et une partie de la ville est détruite.",
  ),
  HistoryEvent(
    2000.71,
    EventKind.glory,
    '16 septembre 2000',
    'Paris',
    'Werrason remplit Bercy',
    'Quelques mois après Koffi Olomidé, Werrason et Wenge Musica Maison Mère remplissent à leur tour Bercy. '
        'Le « Roi de la forêt » entre en scène sur un cheval blanc. L\'album « Bercy 2000 : le Live du Millénaire » '
        'garde la trace de cette nuit.',
    photo: 'werrason2000',
    medal: 'Bercy 2000',
    brief: 'Le « Roi de la forêt » arrive sur un cheval blanc devant une salle comble.',
  ),
  HistoryEvent(
    2001.04,
    EventKind.memory,
    '16 janvier 2001',
    'Kinshasa',
    'Mzee Laurent-Désiré Kabila est assassiné',
    'Le 16 janvier 2001, le président Laurent-Désiré Kabila, que l\'on appelle Mzee, est assassiné par balles '
        'dans son palais de marbre, à Kinshasa. Le pays est en deuil : ses obsèques ont lieu le 23 janvier, '
        'et il repose au mausolée près du palais de la Nation.',
    photo: 'obseques',
    photo2: 'cercueil',
    song: 'fond',
    intro: 'Le deuil de Mzee Laurent-Désiré Kabila',
  ),
  HistoryEvent(
    2001.05,
    EventKind.memory,
    '17 janvier 2001',
    'Kinshasa',
    'Qui succède à Mzee ?',
    'Kinshasa retient son souffle. Le 17 janvier, le gouvernement confie la direction du pays et le haut commandement '
        'de l\'armée au général-major Joseph Kabila, le fils de Mzee ; la mort n\'est annoncée officiellement que le 18. '
        'Le colonel Eddy Kapend, l\'aide de camp de Mzee, est arrêté peu après avec d\'autres officiers, accusé du complot.',
    photo: 'kapend',
    intro: 'Qui succède à Mzee ?',
  ),
  HistoryEvent(
    2001.07,
    EventKind.life,
    '26 janvier 2001',
    'Kinshasa',
    'Joseph Kabila prête serment',
    'Dix jours après la mort de son père, Joseph Kabila prête serment et devient président de la République. Il a 29 ans.',
    photo: 'serment',
    medal: 'Joseph Kabila · 2001',
    intro: 'Joseph Kabila devient président',
    big: true,
  ),
  HistoryEvent(
    2002.05,
    EventKind.obstacle,
    '17 janvier 2002',
    'Goma',
    'Éruption du Nyiragongo',
    "Le 17 janvier 2002, le volcan Nyiragongo, au-dessus de Goma, se réveille. Des rivières de lave coulent jusqu'au centre-ville et jusqu'au lac Kivu : maisons, rues et une partie de l'aéroport sont détruites. Des centaines de milliers d'habitants fuient.",
    volcano: true,
    photo: 'nyiragongo',
  ),
  HistoryEvent(
    2002.3,
    EventKind.life,
    'avril 2002',
    'Sun City, Afrique du Sud',
    'Le dialogue intercongolais',
    'À Sun City, le gouvernement de Joseph Kabila, le RCD, le MLC de Jean-Pierre Bemba, l\'opposition '
        'et la société civile se retrouvent pour réunifier le pays.',
    medal: 'Sun City · 2002',
  ),
  HistoryEvent(
    2002.96,
    EventKind.life,
    '17 décembre 2002',
    'Pretoria, Afrique du Sud',
    'L\'accord global de Pretoria',
    'L\'accord global et inclusif met fin à la guerre : le pays sera réunifié, et une transition commencera '
        'avec un président et quatre vice-présidents.',
    medal: 'Paix · 2002',
  ),
  HistoryEvent(
    2003.02,
    EventKind.memory,
    '7 janvier 2003',
    'Kinshasa',
    'Le procès de l\'assassinat de Mzee',
    'Deux ans après la mort de Laurent-Désiré Kabila, la cour militaire juge 135 accusés. Le colonel Eddy Kapend, '
        'son ancien aide de camp, perd ses insignes et il est condamné à mort, comme une trentaine d\'autres. '
        'La peine n\'est pas exécutée : il reste en prison jusqu\'à sa grâce, en janvier 2021.',
    photo: 'kapend',
    intro: 'Le procès de l\'assassinat de Mzee',
  ),
  HistoryEvent(
    2003.49,
    EventKind.life,
    '30 juin 2003',
    'Kinshasa',
    'Le « 1 + 4 »',
    'Un président, Joseph Kabila, et quatre vice-présidents : Abdoulaye Yerodia Ndombasi, Azarias Ruberwa, '
        'Arthur Z\'ahidi Ngoma et Jean-Pierre Bemba. Ensemble, ils conduisent la transition jusqu\'aux élections de 2006.',
    photo: 'unplusquatre',
  ),
  HistoryEvent(
    2003.5,
    EventKind.life,
    '2003',
    'Kinshasa',
    'Naissance des FARDC',
    "Pendant la guerre, chaque camp avait ses soldats : l'armée de Kinshasa, ceux du RCD, ceux du MLC. Avec la paix, on les réunit dans une seule armée nationale : les Forces armées de la République démocratique du Congo, les FARDC.",
  ),
  HistoryEvent(
    2005.3,
    EventKind.life,
    '2005',
    'Kinshasa',
    'Les LAC repartent',
    'Le gouvernement crée de nouveau les Lignes Aériennes Congolaises, avec des avions loués comme ce Boeing 767. La compagnie sera liquidée en 2013.',
    photo: 'lac767',
  ),
  HistoryEvent(
    2006.13,
    EventKind.glory,
    '2006',
    'Tout le pays',
    'Nouvelle Constitution, élections',
    "En février 2006, le pays adopte une nouvelle Constitution, votée par le peuple, et un nouveau drapeau bleu ciel à l'étoile jaune, traversé d'une bande rouge. Le 30 juillet, les Congolais votent : ce sont les premières élections libres, avec plusieurs partis, depuis plus de quarante ans.",
    photo: 'jkabila',
    big: true,
  ),
  HistoryEvent(
    2006.45,
    EventKind.life,
    'juin 2006',
    'Kinshasa',
    'Fally Ipupa se lance en solo',
    'Depuis 1999, Fally Ipupa chante dans le Quartier Latin de Koffi Olomidé. En 2006, il sort son premier album solo, '
        '« Droit chemin », et quitte le groupe : de tous les musiciens du Quartier Latin, il devient celui qui '
        'tient le mieux seul.',
    photo: 'fally2006',
    medal: 'Fally Ipupa · 2006',
    song: 'fally2006',
  ),
  HistoryEvent(
    2006.83,
    EventKind.life,
    '29 octobre 2006',
    'Tout le pays',
    'Kabila face à Bemba',
    "Le 29 octobre 2006, au second tour de la présidentielle, Joseph Kabila obtient environ 58 % des voix face à Jean-Pierre Bemba. Il devient président élu par le peuple. Les partisans des deux camps s'affrontent ensuite à Kinshasa.",
    photo: 'bemba',
  ),
  HistoryEvent(
    2006.96,
    EventKind.life,
    '16 décembre 2006',
    'Kinshasa',
    'Vital Kamerhe au perchoir',
    "Le « perchoir », c'est le siège du président de l'Assemblée nationale, là où se réunissent les députés. En décembre 2006, Vital Kamerhe, venu du Sud-Kivu, est élu à ce poste. Il le garde jusqu'en 2009.",
    photo: 'kamerhe',
  ),
  HistoryEvent(
    2006.99,
    EventKind.life,
    '30 décembre 2006',
    'Kinshasa',
    'Antoine Gizenga, Premier ministre',
    "Antoine Gizenga, ancien compagnon de Patrice Lumumba et chef du PALU, devient Premier ministre à 81 ans : il dirige le gouvernement jusqu'en septembre 2008.",
    photo: 'gizenga',
  ),
  HistoryEvent(
    2007.1,
    EventKind.obstacle,
    '2007 – 2008',
    'Bas-Congo',
    'Bundu dia Kongo',
    "En 2007 et 2008, au Bas-Congo, le mouvement politique et religieux Bundu dia Kongo réclame plus de pouvoir pour le peuple kongo. Des affrontements avec la police font de nombreuses victimes.",
  ),
  HistoryEvent(
    2008.29,
    EventKind.memory,
    '15 avril 2008',
    'Goma',
    'Le DC-9 tombe sur Birere',
    'Un DC-9 de Hewa Bora rate son décollage à Goma, franchit le bout de la piste et s\'écrase sur le quartier de Birere, '
        'près du marché. Une quarantaine de personnes meurent, à bord et au sol.',
    photo: 'birere',
    tribute: true,
  ),
  HistoryEvent(
    2008.6,
    EventKind.life,
    '2008',
    'Kinshasa',
    'Les résultats de l\'Exam d\'État par SMS',
    'Sous le ministre Maker Mwangu, les résultats de l\'Examen d\'État arrivent sur le téléphone : on envoie son numéro '
        'par SMS et le finaliste sait tout de suite s\'il a réussi. Fini les longues heures devant les tableaux d\'affichage.',
    photo: 'examen',
    brief: 'Le finaliste reçoit son résultat par SMS.',
    medal: 'Exam d\'État',
  ),
  HistoryEvent(
    2009.18,
    EventKind.glory,
    '8 mars 2009',
    'Abidjan, Côte d\'Ivoire',
    'Les Léopards gagnent le premier CHAN',
    'Au stade Félix-Houphouët-Boigny, les Léopards battent le Ghana 2 à 0 en finale du tout premier '
        'Championnat d\'Afrique des nations, joué par les footballeurs des championnats africains. '
        'Kaluyituka et Mbenza Bedi marquent : le Congo est le premier champion du CHAN.',
    photo: 'chan2009',
    medal: 'CHAN 2009',
    balls: true,
  ),
  HistoryEvent(
    2010.42,
    EventKind.memory,
    '2 juin 2010',
    'Kinshasa',
    'Floribert Chebeya',
    'Le directeur de la Voix des Sans Voix, qui défendait les droits humains depuis 1983, est retrouvé mort dans sa voiture '
        'à la sortie de Kinshasa, après une convocation à l\'inspection de la police. Son chauffeur, Fidèle Bazana, '
        'disparaît avec lui. Le pays perd une voix courageuse.',
    photo: 'chebeya',
    tribute: true,
    lifespan: '1963 – 2010',
  ),
  HistoryEvent(
    2010.5,
    EventKind.glory,
    '30 juin 2010',
    'Kinshasa',
    'Cinquantenaire',
    "Le 30 juin 2010, le Congo fête ses 50 ans d'indépendance. Un grand défilé passe sur le boulevard Triomphal, à Kinshasa, devant de nombreux invités venus du monde entier, dont le roi des Belges, Albert II.",
  ),
  HistoryEvent(
    2010.51,
    EventKind.life,
    '1er juillet 2010',
    'Kinshasa',
    'La MONUC devient la MONUSCO',
    "Le 1er juillet 2010, la mission de l'ONU prend un nouveau nom : la MONUSCO, la mission pour la stabilisation du Congo. Ses Casques bleus doivent surtout protéger les habitants de l'Est, encore attaqués par des groupes armés.",
  ),
  HistoryEvent(
    2010.96,
    EventKind.glory,
    '18 décembre 2010',
    'Abou Dhabi',
    'Mazembe en finale du Mondial',
    'Le TP Mazembe bat l\'Internacional du Brésil et devient le premier club hors d\'Europe et d\'Amérique du Sud '
        'en finale de la Coupe du monde des clubs. Il perd 3-0 face à l\'Inter Milan, mais le monde découvre les Corbeaux.',
    photo: 'mazembe2010',
    brief: 'Premier club africain en finale de la Coupe du monde des clubs.',
    medal: 'Mazembe',
    balls: true,
  ),
  HistoryEvent(
    2011.52,
    EventKind.life,
    '8 juillet 2011',
    'Kinshasa',
    'Fin de Hewa Bora',
    "Le 8 juillet 2011, un Boeing 727 de Hewa Bora s'écrase en atterrissant sous l'orage à Kisangani : plus de 70 morts. Après plusieurs accidents, les autorités suspendent son certificat le 16 juillet : la compagnie ne vole plus.",
    photo: 'hewabora',
  ),
  HistoryEvent(
    2011.91,
    EventKind.life,
    '28 novembre 2011',
    'Tout le pays',
    'Élections de 2011',
    "Le 28 novembre 2011, les Congolais votent pour leur président et leurs députés. Joseph Kabila est déclaré réélu avec environ 49 % des voix. Étienne Tshisekedi, arrivé deuxième, refuse les résultats et se proclame lui aussi président. Vital Kamerhe est aussi candidat.",
    photo: 'etienne',
  ),
  HistoryEvent(
    2012.78,
    EventKind.life,
    '13 – 14 octobre 2012',
    'Kinshasa',
    'Le sommet de la Francophonie',
    'Kinshasa accueille le XIVe sommet de la Francophonie : les chefs d\'État de tout l\'espace francophone se retrouvent '
        'dans la plus grande ville francophone du monde.',
    photo: 'francophonie2012',
    brief: 'Kinshasa reçoit les chefs d\'État de la Francophonie.',
    medal: 'Francophonie',
  ),
  HistoryEvent(
    2012.88,
    EventKind.obstacle,
    'novembre 2012',
    'Goma',
    'Le M23 prend Goma',
    'Né en avril 2012 d\'anciens rebelles du CNDP entrés dans l\'armée, le M23 tient son nom de l\'accord du 23 mars 2009, dont il réclame l\'application. Des experts de l\'ONU le disent soutenu par le Rwanda, qui le nie. Il prend Goma, puis est défait fin 2013.',
    photo: 'est',
    war: true,
  ),
  HistoryEvent(
    2013.59,
    EventKind.memory,
    '2 août 2013',
    'Kinshasa',
    'Alain Moloto',
    'Le chantre de « Naza ya Yesu », fondateur du groupe GAEL (Groupe Adorons l\'Éternel), s\'éteint à Kinshasa '
        'à 52 ans. Né à Kisangani, il avait porté le gospel congolais jusqu\'aux Kora Awards.',
    photo: 'moloto',
    photo2: 'molotoguitare',
    song: 'chantre',
    tribute: true,
    lifespan: '1961 – 2013',
  ),
  HistoryEvent(
    2013.9,
    EventKind.glory,
    '5 novembre 2013',
    'Rutshuru (Nord-Kivu)',
    'Fin du M23',
    'Après des semaines de combats, les FARDC, appuyées par la brigade d\'intervention de l\'ONU, reprennent Bunagana. '
        'Le M23 annonce la fin de sa rébellion.',
    photo: 'm23fin',
    brief: 'Les FARDC reprennent Bunagana : le M23 dépose les armes.',
    medal: 'FARDC',
  ),
  HistoryEvent(
    2015.1,
    EventKind.glory,
    '7 février 2015',
    'Malabo',
    'Les Léopards en bronze',
    'À la CAN 2015, les Léopards tiennent la Guinée équatoriale 0-0, puis gagnent 4-2 aux tirs au but : '
        'la médaille de bronze.',
    photo: 'can2015',
    brief: 'Troisièmes de la CAN 2015, après les tirs au but.',
    medal: 'Bronze',
    balls: true,
  ),
  HistoryEvent(
    2015.8,
    EventKind.life,
    '20 octobre 2015',
    'Kinshasa',
    'Congo Airways décolle',
    "Le 20 octobre 2015, la nouvelle compagnie nationale, Congo Airways, fait son premier vol avec deux Airbus A320. Elle relie Kinshasa aux grandes villes du pays.",
  ),
  HistoryEvent(
    2016.04,
    EventKind.memory,
    '16 janvier 2016',
    'Kinshasa',
    'Adieu Marie Misamu',
    'La grande voix du gospel congolais, celle de « Mystère du voile », s\'éteint à Kinshasa d\'une crise '
        'cardiaque, à 41 ans. Des milliers de Kinois viennent lui dire adieu.',
    photo: 'misamu',
    tribute: true,
    lifespan: '1974 – 2016',
  ),
  HistoryEvent(
    2016.1,
    EventKind.glory,
    '7 février 2016',
    'Kigali, Rwanda',
    'Deuxième CHAN pour les Léopards',
    'Au stade Amahoro, les Léopards de Florent Ibenge battent le Mali 3 à 0 en finale : Meschak Elia marque deux fois, '
        'Jonathan Bolingi une fois. Le Congo devient le premier pays à gagner le CHAN deux fois.',
    photo: 'chan2016',
    medal: 'CHAN 2016',
    balls: true,
  ),
  HistoryEvent(
    2016.3,
    EventKind.memory,
    'avril 2016',
    'Abidjan',
    'Adieu Papa Wemba',
    'Le 24 avril 2016, Papa Wemba, le roi de la rumba et de la Sape, s\'effondre sur scène à Abidjan, '
        'pendant le festival FEMUA. Tout le Congo pleure le « Mzee Fula Ngenge » de Viva la Musica.',
    photo: 'papawemba',
    song: 'wemba',
    intro: 'Adieu au roi de la Sape',
  ),
  HistoryEvent(
    2016.6,
    EventKind.obstacle,
    'août 2016 – 2017',
    'Kasaï',
    'Kamuina Nsapu',
    "En août 2016, au Kasaï, le chef coutumier Kamuina Nsapu, qui s'opposait au pouvoir, est tué par la police. Ses partisans, souvent très jeunes, prennent les armes, et l'armée réplique. Jusqu'en 2017, il y a des milliers de morts et plus d'un million de personnes doivent fuir leur maison.",
  ),
  HistoryEvent(
    2016.72,
    EventKind.memory,
    '19 septembre 2016',
    'Kinshasa',
    'La marche de l\'opposition',
    'L\'opposition marche pour exiger des élections et le départ de Joseph Kabila à la fin de son mandat, en décembre. '
        'La répression fait des dizaines de morts. Les élections sont reportées, encore et encore.',
    photo: 'marche2016',
    intro: 'La marche de l\'opposition',
  ),
  HistoryEvent(
    2017.08,
    EventKind.memory,
    '1er février 2017',
    'Bruxelles',
    'Mort d\'Étienne Tshisekedi',
    'Fondateur de l\'UDPS en 1982, trois fois Premier ministre, opposant à Mobutu puis à Kabila : le « Sphinx de Limete » '
        's\'éteint à Bruxelles, à 84 ans. Il ne verra pas son fils Félix devenir président. Son corps rentre à Kinshasa '
        'le 30 mai 2019.',
    photo: 'etienne',
    photo2: 'etienneadieu',
    tribute: true,
    lifespan: '1932 – 2017',
  ),
  HistoryEvent(
    2018.0,
    EventKind.memory,
    'décembre 2017 – 2018',
    'Kinshasa',
    'Marches du CLC',
    "Fin 2017 et début 2018, le Comité laïc de coordination, des catholiques qui ne sont pas prêtres, organise des marches à la sortie des messes. Ils demandent des élections, que Joseph Kabila ne se représente pas, et le respect de l'accord de la Saint-Sylvestre. Des fidèles sont tués par les forces de l'ordre.",
  ),
  HistoryEvent(
    2018.6,
    EventKind.obstacle,
    '2018 – 2020',
    'Beni, Butembo',
    'Ebola au Nord-Kivu',
    "D'août 2018 à juin 2020, Ebola frappe le Nord-Kivu et l'Ituri, autour de Beni et de Butembo : près de 2 300 personnes meurent. C'est l'une des plus graves épidémies d'Ebola du monde. Un nouveau vaccin aide à la vaincre.",
  ),
  HistoryEvent(
    2018.76,
    EventKind.glory,
    '5 octobre 2018',
    'Bukavu (Panzi)',
    'Nobel de la paix',
    "Le 5 octobre 2018, le Dr Denis Mukwege, né à Bukavu en 1955, reçoit le prix Nobel de la paix. À l'hôpital de Panzi, il soigne depuis des années des milliers de femmes blessées pendant les guerres de l'Est : on l'appelle « l'homme qui répare les femmes ».",
    photo: 'mukwege',
  ),
  HistoryEvent(
    2018.86,
    EventKind.life,
    'novembre 2018',
    'Genève',
    'L\'opposition cherche un candidat',
    'Pour la présidentielle, les leaders de l\'opposition se retrouvent pour trouver un candidat commun. '
        'Ils choisissent Martin Fayulu au nom de la coalition Lamuka, mais Félix Tshisekedi et Vital Kamerhe se retirent.',
    photo: 'conclave',
  ),
  HistoryEvent(
    2018.89,
    EventKind.life,
    '23 novembre 2018',
    'Nairobi',
    'Le Cach',
    'Félix Tshisekedi et Vital Kamerhe s\'allient dans le « Cap pour le changement », le Cach. '
        'Félix sera le candidat, Vital Kamerhe le soutient.',
    photo: 'cach',
    medal: 'Cach · 2018',
  ),
  HistoryEvent(
    2018.99,
    EventKind.life,
    '30 décembre 2018',
    'Tout le pays',
    'Les élections de 2018',
    'Les troisièmes élections organisées sous Joseph Kabila, après 2006 et 2011, repoussées de 2016 à 2018. '
        'Le 10 janvier 2019, Félix Tshisekedi est proclamé président.',
    photo: 'elections2018',
  ),
  HistoryEvent(
    2019.07,
    EventKind.glory,
    '24 janvier 2019',
    'Kinshasa',
    'Passation pacifique',
    "Le 24 janvier 2019, Félix Tshisekedi, fils d'Étienne Tshisekedi, prête serment au Palais de la Nation. Joseph Kabila lui remet le pouvoir : pour la première fois depuis l'indépendance, un président sortant passe la main sans guerre ni coup d'État.",
    photo: 'serment2019',
    photo2: 'passation',
    big: true,
  ),
  HistoryEvent(
    2020.2,
    EventKind.obstacle,
    'mars 2020',
    'Tout le pays',
    'Covid-19',
    "En mars 2020, le coronavirus arrive au Congo. Écoles fermées, masques, lavage des mains, frontières fermées : à Kinshasa, la commune de la Gombe est même mise en confinement. Dans le monde entier, la vie s'arrête pendant des mois.",
    photo: 'covid2020',
  ),
  HistoryEvent(
    2020.83,
    EventKind.memory,
    '29 octobre 2020',
    'Dubaï',
    'Mort de Sindika Dokolo',
    'Né à Kinshasa, fils de l\'homme d\'affaires Augustin Dokolo, il devient l\'un des grands collectionneurs d\'art '
        'africain contemporain et se bat pour le retour en Afrique des œuvres emportées pendant la colonisation. '
        'En 2017, il lance le mouvement citoyen « Les Congolais debout ». Il se noie pendant une plongée en apnée '
        'à Dubaï, à 48 ans.',
    photo: 'dokolo',
    photo2: 'dokolohommage',
    tribute: true,
    lifespan: '1972 – 2020',
  ),
  HistoryEvent(
    2021.1,
    EventKind.glory,
    '6 février 2021',
    'Addis-Abeba',
    'Président de l\'Union africaine',
    'Au sommet d\'Addis-Abeba, Félix Tshisekedi prend pour un an la présidence de l\'Union africaine. Depuis Mobutu, en 1967, aucun président congolais n\'avait dirigé l\'organisation des pays africains.',
    photo: 'ua2021',
    brief: 'Pour un an, Félix Tshisekedi dirige l\'Union africaine : une première depuis Mobutu.',
  ),
  HistoryEvent(
    2021.11,
    EventKind.life,
    '11 février 2021',
    'Kinshasa',
    'Equity BCDC',
    'Equity Group, venu du Kenya, rachète la majorité de la BCDC en 2020. La fusion avec Equity Bank Congo est '
        'approuvée le 30 décembre 2020, et Equity BCDC lance ses activités le 11 février 2021.',
    photo: 'equity',
  ),
  HistoryEvent(
    2021.4,
    EventKind.obstacle,
    '22 mai 2021',
    'Goma',
    'Le Nyiragongo se réveille',
    "Le soir du 22 mai 2021, le Nyiragongo se réveille de nouveau. La lave s'arrête aux portes de Goma, mais elle détruit des villages et des maisons ; des milliers de familles fuient vers Sake et vers le Rwanda.",
    volcano: true,
    photo: 'nyiragongo',
  ),
  HistoryEvent(
    2021.53,
    EventKind.memory,
    '11 juillet 2021',
    'Versailles (France)',
    'Mort du cardinal Monsengwo',
    'Archevêque de Kinshasa et cardinal, il avait présidé la Conférence nationale souveraine en 1991 – 1992 '
        'et défendu la démocratie face à tous les pouvoirs. Il s\'éteint en France, où il était soigné, à 81 ans.',
    photo: 'monsengwo',
    tribute: true,
    lifespan: '1939 – 2021',
  ),
  HistoryEvent(
    2021.9,
    EventKind.obstacle,
    'fin 2021',
    'Nord-Kivu',
    'Retour du M23',
    'Le M23 reprend les armes au Nord-Kivu. Il dit défendre les Tutsi congolais et réclame l\'application des accords. Kinshasa et des experts de l\'ONU l\'accusent d\'être appuyé par le Rwanda.',
    photo: 'est',
    war: true,
  ),
  HistoryEvent(
    2022.24,
    EventKind.life,
    '29 mars 2022',
    'Arusha (Tanzanie)',
    'La RDC entre en Afrique de l\'Est',
    'La RDC devient le septième membre de la Communauté d\'Afrique de l\'Est, avec le Kenya, la Tanzanie, l\'Ouganda, le Rwanda, le Burundi et le Soudan du Sud. Un marché commun de près de 300 millions d\'habitants, de l\'océan Indien à l\'Atlantique.',
    photo: 'eac2022',
    brief: 'Septième membre de la Communauté d\'Afrique de l\'Est : de l\'océan Indien à l\'Atlantique.',
  ),
  HistoryEvent(
    2022.47,
    EventKind.memory,
    'juin 2022',
    'Kinshasa',
    'Lumumba rentre au pays',
    "En juin 2022, la Belgique rend à sa famille une dent de Patrice Lumumba, la seule trace de son corps, gardée par un policier belge après son assassinat en 1961. Son cercueil fait le tour du pays, de son village d'Onalua jusqu'à Kinshasa, où il repose désormais dans un mausolée.",
    photo: 'lumumba',
  ),
  HistoryEvent(
    2022.95,
    EventKind.obstacle,
    '13 décembre 2022',
    'Kinshasa',
    'Kinshasa sous les eaux',
    'Dans la nuit du 12 au 13 décembre 2022, des pluies diluviennes inondent Kinshasa : routes coupées, maisons emportées par les eaux et les glissements de terrain. Plus de 120 personnes meurent.',
    photo: 'kinshasa2022',
    brief: 'Des pluies diluviennes inondent la capitale : plus de 120 morts.',
  ),
  HistoryEvent(
    2023.08,
    EventKind.glory,
    '31 janvier – 3 février 2023',
    'Kinshasa',
    'Visite du pape François',
    'Trente-huit ans après Jean-Paul II, le pape François vient à Kinshasa. Le 1er février, plus d\'un million '
        'de fidèles assistent à sa messe à l\'aéroport de N\'dolo ; le lendemain, il rencontre la jeunesse '
        'au stade des Martyrs.',
    photo: 'francois',
    medal: 'Pape François · 2023',
    intro: 'Le pape François arrive à Kinshasa',
  ),
  HistoryEvent(
    2023.35,
    EventKind.obstacle,
    '4 mai 2023',
    'Kalehe (Kivu)',
    'Les coulées de Kalehe',
    'Après des pluies torrentielles, les rivières débordent à Bushushu et Nyamukubi, dans le territoire de Kalehe : la boue et les rochers emportent des villages entiers. Plus de 400 personnes meurent, des milliers d\'autres disparaissent.',
    photo: 'kalehe2023',
    brief: 'La boue emporte des villages au bord du lac Kivu : plus de 400 morts.',
  ),
  HistoryEvent(
    2023.53,
    EventKind.memory,
    '13 juillet 2023',
    'Kinshasa',
    'Chérubin Okende',
    'Ancien ministre des Transports et porte-parole d\'Ensemble pour la République, le parti de Moïse Katumbi, '
        'il avait disparu la veille près de la Cour constitutionnelle. Il est retrouvé mort dans sa voiture, à 61 ans. '
        'L\'enquête officielle conclut à un suicide ; sa famille et son parti parlent d\'assassinat.',
    photo: 'okende',
    tribute: true,
  ),
  HistoryEvent(
    2023.57,
    EventKind.glory,
    '28 juillet – 6 août 2023',
    'Kinshasa',
    'Les Jeux de la Francophonie',
    'Kinshasa reçoit les IXes Jeux de la Francophonie : des milliers de jeunes athlètes et artistes '
        'au stade des Martyrs et dans toute la capitale.',
    photo: 'jeux2023',
    brief: 'Des milliers de jeunes athlètes et artistes à Kinshasa.',
    medal: 'Jeux 2023',
  ),
  HistoryEvent(
    2023.97,
    EventKind.life,
    'décembre 2023',
    'Tout le pays',
    'Élections générales',
    "Le 20 décembre 2023, les Congolais votent pour leur président, leurs députés et leurs conseillers. Félix Tshisekedi est réélu avec environ 73 % des voix, devant Moïse Katumbi et Martin Fayulu.",
    photo: 'elections2023',
  ),
  HistoryEvent(
    2024.0,
    EventKind.life,
    'décembre 2023 – 2024',
    'Nairobi, Goma',
    'L\'AFC revendique la légitimité',
    'Corneille Nangaa, qui présidait la CENI en 2018, devient rebelle et fonde l\'Alliance Fleuve Congo, l\'AFC. '
        'Alliée au M23, elle conteste la légitimité du pouvoir et réclame ses droits.',
    photo: 'afc',
  ),
  HistoryEvent(
    2024.05,
    EventKind.glory,
    '20 janvier 2024',
    'Kinshasa',
    'Le deuxième serment de Félix Tshisekedi',
    'Réélu en décembre 2023, Félix Tshisekedi prête serment pour un second mandat au stade des Martyrs, '
        'devant la foule et une vingtaine de chefs d\'État africains.',
    photo: 'serment2024',
    photo2: 'serment2024b',
    medal: 'Second mandat · 2024',
  ),
  HistoryEvent(
    2024.1,
    EventKind.glory,
    'février 2024',
    'Côte d\'Ivoire',
    'Demi-finale de la CAN',
    "À la CAN 2024, en Côte d'Ivoire, les Léopards éliminent l'Égypte puis la Guinée et arrivent en demi-finale. Avant le match, les joueurs mettent une main sur la bouche et deux doigts sur la tempe pour dire au monde la souffrance de l'Est. Ils perdent 1-0 contre la Côte d'Ivoire.",
    photo: 'can2024',
  ),
  HistoryEvent(
    2024.25,
    EventKind.glory,
    '1er avril 2024',
    'Kinshasa',
    'Une première femme Première ministre',
    'Judith Suminwa Tuluka, économiste et ministre du Plan, est nommée Première ministre : '
        'la première femme à ce poste dans l\'histoire du pays.',
    photo: 'suminwa',
    medal: 'Judith Suminwa · 2024',
  ),
  HistoryEvent(
    2024.38,
    EventKind.memory,
    '19 mai 2024',
    'Kinshasa',
    'Tentative de coup d\'État',
    'À l\'aube, des hommes armés conduits par Christian Malanga attaquent la résidence de Vital Kamerhe, puis entrent '
        'au Palais de la Nation. L\'armée reprend le contrôle en quelques heures ; Malanga est tué, des dizaines '
        'd\'assaillants arrêtés.',
    photo: 'coup2024',
    brief: 'Un commando attaque le Palais de la Nation ; l\'armée reprend la main.',
    tag: 'MOMENT DIFFICILE',
  ),
  HistoryEvent(
    2024.39,
    EventKind.life,
    'mai 2024',
    'Kinshasa',
    'Kamerhe retrouve le perchoir',
    "En mai 2024, Vital Kamerhe est élu de nouveau président de l'Assemblée nationale, le « perchoir ». Il dirige les députés jusqu'en septembre 2025.",
    photo: 'kamerhe',
  ),
  HistoryEvent(
    2024.45,
    EventKind.life,
    '2024',
    'Kinshasa',
    'Bemba aux Transports',
    "Ancien vice-président et chef du MLC, Jean-Pierre Bemba devient vice-Premier ministre chargé des Transports : les routes, les trains, les bateaux et les avions du pays.",
    photo: 'bemba',
  ),
  HistoryEvent(
    2024.47,
    EventKind.life,
    '20 juin 2024',
    'Lubumbashi',
    'Les trains du Service national',
    'Le Service national, rattaché à la Présidence, lance à Lubumbashi ses trains : ils doivent amener '
        'sa production agricole vers les grands centres de consommation du pays.',
    photo: 'servicenational',
  ),
  HistoryEvent(
    2024.62,
    EventKind.obstacle,
    '14 août 2024',
    'Tout le pays',
    'Le mpox, urgence mondiale',
    'L\'OMS déclare le mpox urgence de santé publique de portée internationale. La RDC, où circule un nouveau variant, compte la plupart des cas d\'Afrique. Les premiers vaccins arrivent à Kinshasa début septembre.',
    photo: 'mpox2024',
    brief: 'L\'OMS déclare l\'urgence mondiale : la RDC compte la plupart des cas d\'Afrique.',
  ),
  HistoryEvent(
    2024.75,
    EventKind.memory,
    '30 septembre 2024',
    'Atlanta (États-Unis)',
    'Mort de Dikembe Mutombo',
    'Né à Kinshasa, il devient l\'un des plus grands contreurs de la NBA : 18 saisons, quatre fois meilleur défenseur, '
        'au Temple de la renommée en 2015, célèbre pour son doigt levé. Au-delà du basket, il est entrepreneur et bâtit '
        'à Masina l\'hôpital Biamba Marie Mutombo, du nom de sa mère. Une tumeur au cerveau l\'emporte à 58 ans.',
    photo: 'mutombo',
    photo2: 'mutombohawks',
    tribute: true,
    lifespan: '1966 – 2024',
  ),
  HistoryEvent(
    2024.92,
    EventKind.life,
    '1er décembre 2024',
    'Kinshasa',
    'Air Congo renaît',
    "Le 1er décembre 2024, la nouvelle Air Congo fait ses premiers vols, avec l'aide d'Ethiopian Airlines, une grande compagnie africaine. Elle relie Kinshasa aux grandes villes du pays.",
    photo: 'aircongo2024',
  ),
  HistoryEvent(
    2025.08,
    EventKind.obstacle,
    'janvier – février 2025',
    'Goma, Bukavu',
    'Goma et Bukavu tombent',
    "Fin janvier 2025, les rebelles du M23 et de l'AFC, soutenus par le Rwanda selon les experts de l'ONU, entrent dans Goma. Mi-février, ils prennent aussi Bukavu. Des milliers de personnes meurent et des centaines de milliers fuient.",
    war: true,
    photo: 'gomabukavu2025',
  ),
  HistoryEvent(
    2025.3,
    EventKind.memory,
    '21 avril 2025',
    'Rome',
    'Mort du pape François',
    "Le 21 avril 2025, le pape François meurt à Rome, à 88 ans. Deux ans plus tôt, il était venu à Kinshasa et avait demandé au monde de laisser l'Afrique et le Congo en paix.",
    photo: 'francois2025',
  ),
  HistoryEvent(
    2025.44,
    EventKind.glory,
    '10 juin 2025',
    'Kolwezi',
    'La nouvelle aérogare de Kolwezi',
    'Le président Félix Tshisekedi inaugure la nouvelle aérogare internationale de Kolwezi, construite avec l\'argent '
        'de la province du Lualaba, la capitale du cobalt. Le même jour, la ville reçoit son tout premier échangeur.',
    photo: 'kolwezi2025',
    brief: 'Le Lualaba se paie une aérogare internationale aux normes, avec son propre argent.',
  ),
  HistoryEvent(
    2025.67,
    EventKind.memory,
    '2 septembre 2025',
    'Kinshasa',
    'Constant Mutamba condamné',
    'Ancien ministre de la Justice, Constant Mutamba avait démissionné le 17 juin 2025 après la levée de son immunité. '
        'La Cour de cassation le condamne à trois ans de travaux forcés pour des fonds détournés '
        'd\'une prison à Kisangani. Il nie et dénonce un procès politique.',
    photo: 'mutamba',
    brief:
        'Ancien ministre de la Justice : trois ans de travaux forcés pour 19 millions de dollars détournés d\'une prison.',
  ),
  HistoryEvent(
    2025.75,
    EventKind.life,
    '30 septembre 2025',
    'Kinshasa',
    'Kabila condamné à mort',
    'La Haute Cour militaire condamne à mort par contumace l\'ancien président Joseph Kabila, accusé de trahison et de soutien à l\'AFC/M23. Il vit hors du pays et rejette ce jugement.',
    photo: 'kabila2025',
    brief: 'L\'ancien président est condamné par contumace, pour trahison.',
  ),
  HistoryEvent(
    2025.87,
    EventKind.glory,
    '15 novembre 2025',
    'Kinshasa',
    'La RDC à la tête des Grands Lacs',
    'Au neuvième sommet de la Conférence internationale sur la région des Grands Lacs, au Palais du Peuple, l\'Angolais João Lourenço passe le marteau à Félix Tshisekedi. La RDC préside la CIRGL pour deux ans et demande le départ des troupes étrangères de son sol.',
    photo: 'cirgl2025',
    brief: 'João Lourenço passe le marteau : la RDC préside la CIRGL pour deux ans.',
  ),
  HistoryEvent(
    2025.92,
    EventKind.glory,
    '4 décembre 2025',
    'Washington',
    'Les Accords de Washington',
    'Sous la médiation de Donald Trump, Félix Tshisekedi et Paul Kagame signent à Washington un accord de paix entre la RDC et le Rwanda, '
        'après des mois de négociations. Kagame prévient qu\'il y aura « des hauts et des bas » : la paix reste à construire.',
    photo: 'washington',
    brief: 'Tshisekedi et Kagame signent la paix entre la RDC et le Rwanda, devant Donald Trump.',
  ),
  HistoryEvent(
    2026.07,
    EventKind.glory,
    '27 janvier 2026',
    'Kananga',
    'Le campus de l\'Université de Kananga',
    'Née en 2000 comme centre universitaire, devenue l\'Université de Kananga (UNIKAN) en 2007, elle reçoit enfin '
        'son grand campus à Katambayi. Construit par l\'État de 2022 à 2025, il accueille environ 3 500 étudiants '
        'dans ses neuf facultés. Le président Tshisekedi l\'inaugure.',
    photo: 'kananga2026',
    brief: 'Un campus moderne pour 3 500 étudiants du Kasaï, construit par l\'État de 2022 à 2025.',
  ),
  HistoryEvent(
    2026.14,
    EventKind.glory,
    '20 février 2026',
    'Kinshasa',
    'Air Congo s\'envole loin',
    "Air Congo annonce ses premières lignes vers d'autres pays d'Afrique : Cotonou au Bénin, Douala au Cameroun, Johannesburg en Afrique du Sud et Kampala en Ouganda.",
    photo: 'aircongo2026',
  ),
  HistoryEvent(
    2026.16,
    EventKind.glory,
    '26 février 2026',
    'Kinshasa',
    'Juliana Lumumba à la Francophonie',
    'Le gouvernement présente Juliana Amato Lumumba, fille de Patrice Lumumba, comme candidate au secrétariat général de l\'Organisation '
        'internationale de la Francophonie. La RDC est le premier pays francophone d\'Afrique et l\'un des tout premiers au monde. '
        'Le vote est prévu au sommet de Phnom Penh, à la mi-novembre 2026 : rien n\'est encore joué.',
    photo: 'julianalumumba',
    brief: 'La fille de Patrice Lumumba, candidate de la RDC pour diriger la Francophonie. Vote en novembre 2026.',
  ),
  HistoryEvent(
    2026.25,
    EventKind.glory,
    '31 mars 2026',
    'Guadalajara',
    'Les Léopards qualifiés !',
    'Au bout des prolongations, les Léopards battent la Jamaïque 1-0 en finale des barrages intercontinentaux, au Mexique. La RDC retourne au Mondial pour la première fois depuis 1974, du temps du Zaïre.',
    photo: 'qualif2026',
    balls: true,
    brief: '1-0 contre la Jamaïque : la RDC retourne au Mondial, 52 ans après.',
  ),
  HistoryEvent(
    2026.27,
    EventKind.glory,
    '9 avril 2026',
    'Londres, Kinshasa',
    'Le premier Eurobond',
    'Pour la première fois, la RDC emprunte sur les marchés financiers internationaux : 1,25 milliard de dollars '
        'en euro-obligations. Les investisseurs proposent plus de 5 milliards, quatre fois plus que demandé. '
        'L\'argent doit financer les routes et les grands travaux.',
    photo: 'eurobond2026',
    medal: 'Eurobond · 2026',
    brief: 'La RDC lève 1,25 milliard de dollars ; les investisseurs en proposaient plus de 5 milliards.',
  ),
  HistoryEvent(
    2026.28,
    EventKind.glory,
    '13 avril 2026',
    'Kolwezi',
    'La première passerelle du pays',
    'À l\'aéroport de Kolwezi, les passagers montent pour la première fois dans l\'avion par une passerelle couverte, '
        'sans marcher sur la piste : une première en RDC. Kolwezi vise maintenant la certification internationale '
        'et des vols vers Johannesburg, Nairobi et Addis-Abeba.',
    photo: 'passerelle2026',
    brief: 'Une première en RDC : on monte dans l\'avion par une passerelle, à Kolwezi.',
  ),
  HistoryEvent(
    2026.33,
    EventKind.glory,
    '2 et 3 mai 2026',
    'Saint-Denis (Paris)',
    'Double Stade de France',
    'Pour ses vingt ans de carrière, Fally Ipupa remplit le Stade de France le 2 mai 2026. Le concert est complet : '
        'il en ajoute un second, le 3 mai. Un exploit pour un artiste congolais.',
    photo: 'fallysdf',
    medal: 'Stade de France',
    brief:
        'Deux soirs complets, pour ses vingt ans de carrière : une première pour un Congolais '
        'et pour un artiste d\'Afrique francophone.',
  ),
  HistoryEvent(
    2026.37,
    EventKind.obstacle,
    '15 mai 2026',
    'Ituri',
    'Ebola en Ituri',
    'En Ituri, la RDC déclare sa 17e épidémie d\'Ebola, due au virus Bundibugyo, contre lequel il n\'existe ni vaccin ni traitement. Deux jours plus tard, l\'OMS déclare une urgence internationale. Elle devient la plus grande épidémie d\'Ebola de l\'histoire du pays.',
    photo: 'ebola2026',
    brief: 'La 17e épidémie d\'Ebola, sans vaccin : la plus grande de l\'histoire du pays.',
  ),
  HistoryEvent(
    2026.43,
    EventKind.glory,
    '6 juin 2026',
    'Kinshasa',
    'Fally Ipupa, chevalier',
    'Le président Félix Tshisekedi élève Fally Ipupa au grade de chevalier de l\'Ordre national du Léopard '
        '(ordonnance du 3 juin) et lui remet ses insignes.',
    photo: 'fallychevalier',
    medal: 'Chevalier · 2026',
    song: 'fally2026',
    brief: 'Après le Stade de France, le président Tshisekedi lui remet les insignes de l\'Ordre national du Léopard.',
  ),
  // Puis, le 1er juillet, la descente sur le boulevard Triomphal pour fêter tout le parcours.
  HistoryEvent(
    2026.46,
    EventKind.glory,
    '17 juin 2026',
    'Houston',
    'Les Léopards au Mondial',
    'Pour leur premier Mondial depuis 1974, du temps du Zaïre, les Léopards accrochent le Portugal '
        'de Cristiano Ronaldo : 1-1, d\'une tête de Yoane Wissa. Le 28 juin, ils battent l\'Ouzbékistan 3-1 '
        'et passent en seizièmes de finale, une première.',
    photo: 'mondialportugal',
    medal: 'Mondial 2026',
    balls: true,
    brief: 'Premier Mondial depuis 1974 : 1-1 contre le Portugal, puis la qualification pour les seizièmes.',
  ),
  HistoryEvent(
    2026.49,
    EventKind.glory,
    '30 juin 2026',
    'Kinshasa',
    'Le Dreamliner d\'Air Congo',
    'Le président Tshisekedi accueille à N\'djili le premier Boeing 787 « Dreamliner » d\'Air Congo. Le lendemain, '
        '1er juillet, il s\'envole pour Bruxelles : la compagnie nationale retrouve l\'Europe, puis Paris en août. Fin octobre, un deuxième 787 rejoint la flotte.',
    photo: 'dreamliner2026',
    brief: 'Un Boeing 787 pour Air Congo : Kinshasa – Bruxelles dès le 1er juillet, puis Paris.',
  ),
  HistoryEvent(
    2026.78,
    EventKind.life,
    '12 octobre 2026',
    'Goma',
    'Kabila prend la tête du FRN',
    'L\'ancien président Joseph Kabila prend la tête du Front pour la refondation de la nation, le FRN, '
        'un mouvement politico-militaire qui rassemble l\'AFC/M23. Kinshasa l\'accuse de déstabiliser le pays ; '
        'lui conteste sa condamnation à mort par contumace.',
    photo: 'frn',
  ),
  HistoryEvent(
    2026.87,
    EventKind.glory,
    '14 novembre 2026',
    'Paris',
    'JB Mpiana à l\'Accor Arena',
    'JB Mpiana, le « Souverain », ancien de Wenge Musica, retrouve la grande salle de Bercy, l\'Accor Arena, '
        'devant la diaspora venue de toute l\'Europe. Vingt-six ans après les nuits de Bercy 2000, '
        'la rumba congolaise y est toujours chez elle.',
    photo: 'mpiana2026',
    medal: 'Accor Arena · 2026',
    brief: 'Le « Souverain » de la rumba sur la grande scène de Bercy.',
  ),
  HistoryEvent(
    2026.875,
    EventKind.life,
    '16 novembre 2026',
    'Phnom Penh',
    'La Francophonie attend 2027',
    'Au sommet de Phnom Penh, les pays de la Francophonie ne départagent pas les quatre candidats, dont la Congolaise '
        'Juliana Lumumba. Le mandat de Louise Mushikiwabo est prolongé d\'un an : le vote aura lieu en 2027.',
    photo: 'phnompenh2026',
    brief: 'Pas de vote à Phnom Penh : Juliana Lumumba reste candidate pour 2027.',
  ),
  HistoryEvent(
    2026.94,
    EventKind.glory,
    '11 décembre 2026',
    'Cardiff',
    'Bakole bat Wilder',
    'Au Principality Stadium de Cardiff, le soir de Fury – Joshua, le Congolais Martin Bakole affronte l\'Américain '
        'Deontay Wilder, ancien champion du monde des poids lourds. Appelé trois semaines avant pour remplacer un autre boxeur, '
        'il l\'arrête au 3e round et gagne la ceinture WBA Gold. Né à Kananga en 1993, il boxe depuis l\'Écosse.',
    photo: 'bakole',
    photo2: 'bakolewilder',
    tribute: true,
    medal: 'Bakole · Cardiff 2026',
    brief: 'À Cardiff, le Congolais Martin Bakole arrête Deontay Wilder au 3e round.',
  ),
];
