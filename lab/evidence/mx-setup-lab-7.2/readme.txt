$ cat -n LISEZMOI.txt
     1	MX SETUP LAB 7.2 - plugin MX Bikes (par cross6200)
     2	================================================
     3	Analyse ta moto pendant que tu roules et te dit quoi changer dans le Garage :
     4	- Suspensions : sag, talonnages, compression, détente
     5	- Géométrie (onglet Autres) : guidonnage, wheeling
     6	- Moteur : patinage (mapping), rupteur ou moteur qui peine (transmission)
     7	Mod séparé : il ne touche ni à MXB Engine & Tyre Damage, ni à la manette.
     8	Fonctionne en solo et sur serveur (il ne fait que lire ta télémétrie).
     9	
    10	
    11	INSTALLATION
    12	------------
    13	1. Ferme MX Bikes.
    14	2. Double-clique sur "Installer_MX_Setup_Lab.exe".
    15	   Il trouve MX Bikes tout seul et copie le plugin.
    16	   Si MXB Garage (la version fusionnée) est installé, il propose de le retirer :
    17	   sinon les réglages seraient en double. Réinstalle ensuite ton
    18	   MXB Engine & Tyre Damage avec son INSTALL.bat.
    19	   Si Windows affiche "Windows a protégé votre ordinateur" :
    20	   "Informations complémentaires" puis "Exécuter quand même".
    21	3. Relance le même programme pour mettre à jour ou désinstaller.
    22	
    23	
    24	TOUCHES
    25	-------
    26	F7 : fiche de réglage (s'affiche aussi 20 s après chaque test)
    27	F8 : afficher / masquer le panneau suspensions
    28	F9 : terminer le test en cours et en commencer un nouveau
    29	F6 : activer / désactiver la création des réglages _auto (bandeau 3 s)
    30	Avec Ctrl, Alt ou Maj, ces touches sont ignorées (Ctrl+F8 reste au menu de
    31	MXB Engine & Tyre Damage).
    32	
    33	
    34	LA FICHE DE RÉGLAGE (F7)
    35	------------------------
    36	Les lignes de l'écran Garage, avec ta valeur ACTUELLE et la NOUVELLE :
    37	  AMORTISSEUR   ????? (tours)   1-3/4 tours  ->  1-1/2 tours  (plus dur aux sauts)
    38	En jaune : la seule ligne à changer pour le prochain test. "=" : ne touche pas.
    39	
    40	Au départ, la colonne ACTUEL contient le réglage PAR DÉFAUT du jeu
    41	(RM-Z450 : fourche 5.0 N/mm, 12, 12 clics, 4 mm, 100 mm ; amortisseur 48.0 N/mm,
    42	14 clics, 1-1/2 tours, 14 clics, 4 mm ; pignon 13 / couronne 50).
    43	La transmission se règle avec la couronne : moins de dents = rapport plus long.
    44	
    45	Corriger la colonne ACTUEL (le jeu ne donne pas ces valeurs aux plugins) :
    46	en piste, ouvre la fiche avec F7, puis
    47	  flèche haut / bas      : choisir la ligne
    48	  flèche gauche / droite : changer la valeur
    49	Mets les mêmes chiffres que dans le Garage. Elles sont gardées pour chaque moto
    50	et chaque nom de réglage (le plugin reconnaît la moto tout seul, rien à renommer).
    51	Sur une moto qu'il ne connaît pas encore, la colonne ACTUEL affiche « ? » et la
    52	fiche donne seulement le changement (ex. « -2 clics », « +3.0 N/mm ») ; dès que tu
    53	entres les valeurs une fois, tu as l'affichage « actuel -> nouveau ». Quand tu ressors avec un NOUVEAU nom de réglage, le plugin note
    54	tout seul le changement qu'il t'avait conseillé (message jaune en haut).
    55	Attention : au clavier, les flèches agissent aussi sur la moto. Arrête-toi
    56	avant de corriger les valeurs.
    57	
    58	
    59	RÉGLAGE AUTOMATIQUE (toutes les motos)
    60	--------------------------------------
    61	- Après chaque test, le plugin CRÉE un réglage tout prêt avec le changement
    62	  conseillé : 450_auto1, puis 450_auto2... (ton réglage d'origine n'est jamais
    63	  modifié). Au stand : Garage > Actuel > choisis 450_auto1, et ressors.
    64	- Il faut que le réglage soit enregistré dans le Garage (Enreg.sous) : le
    65	  plugin part de ce fichier. Il prend toujours le dossier de la moto en cours.
    66	- Seule la ligne en jaune est changée. Les lignes « à régler » (précharge
    67	  après un ressort, mapping) restent à faire à la main.
    68	- Suzuki RM-Z450 (moto calibrée) : valeurs exactes, ex. « 48.0 -> 51.0 N/mm »,
    69	  et la colonne ACTUEL est lue directement dans le Garage.
    70	- Toutes les autres motos (mode universel) : le plugin change le réglage en
    71	  crans, ex. « Rebond -2 clics », « Ressort +2 crans ». Les valeurs exactes ne
    72	  sont pas affichées (colonne ACTUEL = « ? », ou entre-les avec F7).
    73	  Ressorts : 3 crans maxi par test.
    74	- Pour couper cette fonction : F6 en piste (ou config.ini, reglage_auto=0).
    75	  Le choix est gardé. Désactivé : la fiche donne toujours les conseils, mais
    76	  aucun fichier n'est créé dans le Garage.
    77	- En ligne : teste d'abord un réglage _auto hors ligne.
    78	
    79	
    80	MÉTHODE DE TEST
    81	---------------
    82	1. Sors en piste. Reste 2-3 s ARRÊTÉ sur le plat au départ (mesure du sag).
    83	2. Fais au moins un saut, puis 3-4 tours propres, sans chute.
    84	3. Rentre au stand (ou F9) : la fiche s'affiche 20 s.
    85	4. Choisis le réglage _auto créé (Garage > Actuel), ressors et recommence.
    86	   (Ou change toi-même UNE SEULE ligne, la jaune, et Enreg.sous avec un
    87	   NOUVEAU nom, ex. 450_v6.)
    88	5. Compare tes tests dans l'analyseur (sur ton Bureau).
    89	Dans le jeu : clics et tours -> chiffre PLUS PETIT = PLUS DUR.
    90	Ordre suivi par le plugin : sag -> talonnages -> détente -> géométrie ->
    91	mapping et transmission.
    92	
    93	
    94	FICHIERS
    95	--------
    96	Documents\PiBoSo\MX Bikes\suspension_lab\
    97	  config.ini       cibles de sag, seuils, touches F6/F7/F8/F9
    98	  reglages.ini     tes valeurs ACTUEL, par nom de réglage
    99	  historique.csv   1 ligne par test (Excel)
   100	  rapports\        rapport détaillé de chaque test
   101	  telemetrie\      données pour l'analyseur
   102	Si tu avais MXB Garage, son dossier mxb_garage est repris automatiquement.
   103	
   104	
   105	Police Roboto Mono (SIL OFL 1.1), convertie par le projet MXBMRP3 (thomas4f, MIT).
(exit 0)
