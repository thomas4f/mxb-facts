$ cat -n MXB_Engine_Tyre_Damage_2.1.0/pont_bridge/LISEZMOI_PONT_BRIDGE.txt
     1	﻿MXB Engine & Tyre Damage 2.1 - LE PONT / THE BRIDGE
     2	====================================================
     3	
     4	FRANCAIS
     5	Pendant que tu roules, le mod partage l'etat de ta moto (usures, pannes,
     6	chutes, reparations, boue sur les lunettes...) dans un petit bloc de
     7	memoire en lecture seule : "Local\MXB_Engine_Damage_Bridge_v1".
     8	D'autres plugins peuvent le lire pour reagir a la casse : casse visuelle,
     9	ragdoll, overlay de stream, tableau de bord...
    10	- mxb_engine_damage_bridge.h : la description du bloc et une fonction de
    11	  lecture. Libre d'utilisation (licence MIT).
    12	- exemple_lecture.c : un petit programme qui affiche l'etat chaque seconde.
    13	Rien ne sort du PC. Les compteurs (chutes, crevaisons, reparations...)
    14	ne font que monter : compare-les a ta lecture precedente pour savoir
    15	qu'un evenement vient d'arriver.
    16	
    17	ENGLISH
    18	While you ride, the mod shares your bike's state (wear, failures, crashes,
    19	repairs, mud on the goggles...) in a small read-only memory block:
    20	"Local\MXB_Engine_Damage_Bridge_v1".
    21	Other plugins can read it to react to the damage: visual damage, ragdoll,
    22	stream overlay, dashboard...
    23	- mxb_engine_damage_bridge.h: the block layout and a read function. Free
    24	  to use (MIT licence).
    25	- exemple_lecture.c: a small program that prints the state every second.
    26	Nothing leaves the PC. The counters (crashes, flats, repairs...) only go
    27	up: compare them with your previous read to know that something happened.
(exit 0)
