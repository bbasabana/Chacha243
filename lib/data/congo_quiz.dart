/// Des questions sur le Congo : géographie, nature, musique, sport, histoire.
/// Une bonne réponse rapporte du kérosène, des points et de l'argent.
class CongoQuiz {
  const CongoQuiz(this.from, this.question, this.options, this.why);

  /// L'année à partir de laquelle la question a un sens dans le voyage.
  final double from;
  final String question;

  /// La première réponse est toujours la bonne ; le jeu les mélange.
  final List<String> options;
  final String why;
}

const congoQuizzes = <CongoQuiz>[
  CongoQuiz(1961, 'Quel est le plus grand fleuve du pays ?', ['Le fleuve Congo', 'Le Nil', 'Le Niger'],
      'Il mesure environ 4 700 km et passe deux fois l\'équateur.'),
  CongoQuiz(1961, 'Quel est le sommet le plus haut du Congo ?', ['Le pic Marguerite', 'Le Nyiragongo', 'Le mont Ngaliema'],
      'Dans le Ruwenzori, à 5 109 mètres, avec des neiges éternelles.'),
  CongoQuiz(1961, 'Quel barrage produit l\'électricité près de Matadi ?', ['Inga', 'Kariba', 'Assouan'],
      'Inga I date de 1972 et Inga II de 1982, au Kongo Central.'),
  CongoQuiz(1961, 'Quel pays est juste en face de Kinshasa ?', ['Le Congo-Brazzaville', 'Le Gabon', 'Le Cameroun'],
      'Kinshasa et Brazzaville se regardent, de part et d\'autre du fleuve.'),
  CongoQuiz(1962, 'Quel animal ne vit à l\'état sauvage qu\'au Congo ?', ['L\'okapi', 'Le lion', 'L\'éléphant'],
      'Il vit dans la forêt de l\'Ituri. On l\'appelle parfois la girafe des forêts.'),
  CongoQuiz(1962, 'Le parc des Virunga a été créé en quelle année ?', ['1925', '1960', '1990'],
      'C\'est le plus vieux parc national d\'Afrique.'),
  CongoQuiz(1963, 'Quel lac du Congo est le plus profond d\'Afrique ?', ['Le lac Tanganyika', 'Le lac Kivu', 'Le lac Mai-Ndombe'],
      'Il descend à environ 1 470 mètres de profondeur.'),
  CongoQuiz(1964, 'Qui a chanté « Indépendance Cha Cha » ?', ['Grand Kallé et l\'African Jazz', 'Koffi Olomide', 'Papa Wemba'],
      'La chanson est née à Bruxelles, en 1960, pendant la Table ronde.'),
  CongoQuiz(1965, 'Combien de langues nationales a le Congo ?', ['Quatre', 'Une', 'Dix'],
      'Le kikongo, le lingala, le swahili et le tshiluba. Le français est la langue officielle.'),
  CongoQuiz(1967, 'Comment s\'appelait Kinshasa avant 1966 ?', ['Léopoldville', 'Stanleyville', 'Élisabethville'],
      'Stanleyville est devenue Kisangani, et Élisabethville, Lubumbashi.'),
  CongoQuiz(1969, 'Quel minerai a fait la richesse du Katanga ?', ['Le cuivre', 'Le charbon', 'Le sel'],
      'On y trouve aussi beaucoup de cobalt, utilisé dans les batteries.'),
  CongoQuiz(1970, 'Quelle ville est la capitale du diamant ?', ['Mbuji-Mayi', 'Matadi', 'Goma'],
      'La ville a grandi autour des mines de diamant du Kasaï.'),
  CongoQuiz(1973, 'Quel port du Congo reçoit les grands bateaux ?', ['Matadi', 'Kananga', 'Bunia'],
      'Après Matadi, les rapides empêchent les navires de remonter le fleuve.'),
  CongoQuiz(1975, 'Où Ali a-t-il battu Foreman en 1974 ?', ['À Kinshasa', 'À New York', 'À Lubumbashi'],
      'Le combat a eu lieu au stade du 20-Mai, l\'actuel stade Tata Raphaël.'),
  CongoQuiz(1975, 'Combien de fois les Léopards ont-ils gagné la CAN ?', ['Deux fois', 'Jamais', 'Cinq fois'],
      'En 1968 et en 1974.'),
  CongoQuiz(1978, 'Comment appelle-t-on les élégants de Kinshasa ?', ['Les sapeurs', 'Les wewa', 'Les shegués'],
      'La Sape, c\'est la Société des ambianceurs et des personnes élégantes.'),
  CongoQuiz(1981, 'Quel grand singe ne vit qu\'au Congo ?', ['Le bonobo', 'Le gorille', 'Le babouin'],
      'Il vit au sud du fleuve Congo. Un sanctuaire le protège près de Kinshasa.'),
  CongoQuiz(1985, 'Quel est le plat fait de feuilles de manioc ?', ['Le pondu', 'Le fufu', 'Le liboke'],
      'Le fufu l\'accompagne souvent. Le liboke se cuit dans des feuilles.'),
  CongoQuiz(1988, 'Quel artiste appelait-on « le Grand Maître » ?', ['Franco Luambo', 'Tabu Ley', 'King Kester'],
      'Franco a dirigé l\'orchestre TP OK Jazz.'),
  CongoQuiz(1995, 'Quel stade de Kinshasa a ouvert en 1994 ?', ['Le stade des Martyrs', 'Le stade Tata Raphaël', 'Le stade TP Mazembe'],
      'Il s\'appelait d\'abord stade Kamanyola.'),
  CongoQuiz(1999, 'Quelle monnaie est revenue en 1998 ?', ['Le franc congolais', 'Le zaïre', 'Le franc CFA'],
      'Elle a remplacé le nouveau zaïre.'),
  CongoQuiz(2006.8, 'Que s\'est-il passé en 2006 pour le vote ?', ['Des élections générales', 'Un coup d\'État', 'Rien'],
      'Une nouvelle Constitution a aussi été promulguée le 18 février 2006.'),
  CongoQuiz(2011, 'Quel club congolais a joué la finale du Mondial des clubs 2010 ?', ['Le TP Mazembe', 'L\'AS Vita Club', 'Le DCMP'],
      'Le premier club africain à atteindre cette finale.'),
  CongoQuiz(2016, 'Combien de provinces compte le pays depuis 2015 ?', ['26', '11', '50'],
      'Avant, il y en avait 11.'),
  CongoQuiz(2019, 'Quel médecin congolais a reçu le prix Nobel de la paix en 2018 ?', ['Denis Mukwege', 'Jean-Jacques Muyembe', 'Oscar Kashala'],
      'Il soigne les femmes à l\'hôpital de Panzi, à Bukavu.'),
  CongoQuiz(2022, 'Quel patrimoine de l\'Unesco le pays partage-t-il avec Brazzaville ?', ['La rumba congolaise', 'Le tango', 'Le reggae'],
      'Elle a été inscrite en décembre 2021.'),
];
