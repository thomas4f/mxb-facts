$ cat -n MXB_Engine_Tyre_Damage_3.1_beta_2/pont_bridge/LISEZMOI_PONT_BRIDGE.txt
     1	MXB Engine & Tyre Damage 2.1 - LE PONT / THE BRIDGE
     2	====================================================
     3	
     4	FRANCAIS
     5	A activer d'abord : menu (Ctrl+F8) > EFFETS > "Partage avec d'autres
     6	plugins" = Oui (desactive par defaut depuis 2.1.1). Les autres programmes
     7	peuvent seulement le LIRE.
     8	Pendant que tu roules, le mod partage l'etat de ta moto (usures, pannes,
     9	chutes, reparations, boue sur les lunettes...) dans un petit bloc de
    10	memoire en lecture seule : "Local\MXB_Engine_Damage_Bridge_v1".
    11	D'autres plugins peuvent le lire pour reagir a la casse : casse visuelle,
    12	ragdoll, overlay de stream, tableau de bord...
    13	- mxb_engine_damage_bridge.h : la description du bloc et une fonction de
    14	  lecture. Libre d'utilisation (licence MIT).
    15	- exemple_lecture.c : un petit programme qui affiche l'etat chaque seconde.
    16	Rien ne sort du PC. Les compteurs (chutes, crevaisons, reparations...)
    17	ne font que monter : compare-les a ta lecture precedente pour savoir
    18	qu'un evenement vient d'arriver.
    19	
    20	ENGLISH
    21	Turn it on first: menu (Ctrl+F8) > EFFECTS > "Share with other plugins"
    22	= Yes (off by default since 2.1.1). Other programs can only READ it.
    23	While you ride, the mod shares your bike's state (wear, failures, crashes,
    24	repairs, mud on the goggles...) in a small read-only memory block:
    25	"Local\MXB_Engine_Damage_Bridge_v1".
    26	Other plugins can read it to react to the damage: visual damage, ragdoll,
    27	stream overlay, dashboard...
    28	- mxb_engine_damage_bridge.h: the block layout and a read function. Free
    29	  to use (MIT licence).
    30	- exemple_lecture.c: a small program that prints the state every second.
    31	Nothing leaves the PC. The counters (crashes, flats, repairs...) only go
    32	up: compare them with your previous read to know that something happened.
    33	
    34	BETA 3.1
    35	Nouveaux champs (pris dans la zone reservee, taille et version inchangees) :
    36	airFilterClog (filtre a air, 0-100 %), forkSealWear (joints de fourche,
    37	0-100 %, fuite a partir de 60), lastRacePlace et lastRaceEntrants (place
    38	et nombre de classes de la derniere manche).
    39	New fields (taken from the reserved area, same size and version):
    40	airFilterClog, forkSealWear, lastRacePlace, lastRaceEntrants.
    41	
    42	BETA 3.2
    43	rimBend[2] (jantes voilees 0-100 %), coolantLevel (liquide 0-100 %),
    44	exhaustDamage (pot 0-100 %), engineTempEstimated (temperature du jeu +
    45	manque de liquide, estimation). Taille et version inchangees.
    46	
    47	3.0 RC6
    48	terrain (0 normal, 1 sable, 2 boue, 3 sol dur, 4 supercross),
    49	championshipPoints (points du championnat en cours, -1 = aucun),
    50	usedParts (pieces d'occasion posees). Taille et version inchangees.
    51	Guide complet pour les auteurs de mods (anglais) : docs/BRIDGE.md sur
    52	https://github.com/anthony-dupont02/mxb-engine-tyre-damage
    53	New fields: terrain, championshipPoints, usedParts. Same size and version.
    54	Full guide for mod authors: docs/BRIDGE.md in the GitHub repository.
(exit 0)
