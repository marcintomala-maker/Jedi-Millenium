# Enemy types (from the game's own data, 2026-12-04)
How this was made: parsed `ext_data/npcs/*.npc` (types, weapons, Force powers, health) and the entity data of all 34 campaign maps (how often and where each type is used); the AI behavior notes come from the open-source game code (OpenJK `code/game/AI_*.cpp`, `NPC.cpp`), read at file level - exact tactics are summarized, not tested in play.

**Randomization rule (Marcin, 2026-12-04):** only **humanoid** enemies are swapped, and only with other humanoids. Bosses, monsters, droids, walkers and anything a mission script depends on stay as they are; names, scripts, death triggers and keys always stay.

## Families

### Stormtroopers & Imperials
*CLASS_STORMTROOPER (imperial ones), CLASS_SWAMPTROOPER, CLASS_IMPERIAL, CLASS_IMPWORKER*

Squad soldiers (AI_Stormtrooper): move and shoot in groups, take cover, flank, call others when they spot you, retreat when hurt. Mostly blaster rifles; officers/commanders lead squads. Weapon decides the brain: a sniper rifle uses the sniper AI (stays back, aims long), thermal detonators use the grenadier AI (keeps distance, throws).

### Mercenaries
*human_merc*, Rodian, Weequay, Trandoshan, Gran, saboteur*, Noghri, lannik_racto*

Same squad AI as troopers with different guns (bowcaster, flechette, repeater, disruptor, concussion). Saboteurs can cloak. Gran throw detonators. In the game's data the human mercs are class STORMTROOPER - we tell them apart by name.

### Heavy troopers
*RocketTrooper*, hazardtrooper**

Rocket troopers fly with jetpacks and fire rockets (AI_RocketTrooper). Hazard troopers are armored heavy gunners (AI_HazardTrooper).

### Tusken & creatures that fight like soldiers
*tusken, tuskensniper, jawa_armed*

Tusken Raiders charge with gaderffii sticks or snipe (AI_Tusken / sniper). Armed jawas shoot ion blasters.

### Dark Jedi: Reborn & cultists
*CLASS_REBORN (42 types)*

Saber users (AI_Jedi): block, parry, dodge, flip; each type has its own saber style and Force powers (see table): acrobats leap around, Force users push/pull/grip/lightning/drain, cultists are Ragnos' disciples (some only throw Force powers, some use sabers).

### Shadowtroopers & Reborn masters
*CLASS_SHADOWTROOPER*

Elite dark Jedi: cloak (become nearly invisible), strong saber skills incl. dual/staff variants, heavy Force use.

### Jedi
*CLASS_JEDI (Jedi, JediF, JediMaster, jedi_* species variants)*

Saber users with the same AI_Jedi brain as Reborn; normally allies. In the dark-side finale they fight you - that's the 'Republic' enemy group.

### Bosses
*Tavion, Alora, Kothos twins, Rosh (dark), Ragnos, Boba Fett, Rancor, mutant Rancor, Desann, Galak mech*

Never randomized (they stay where the game puts them). Desann's look and fighting is also one of the Sith Force users we place (DECISIONS 2026-12-15). Alora: fast dual-saber acrobat. Tavion: Sith with the scepter powers. Kothos twins fight together with Force powers. Ragnos: Sith spirit, huge Force powers. Boba Fett: jetpack, flamethrower, rockets, rifle (AI_BobaFett). Rancor: huge melee monster that grabs and eats.

### Monsters
*wampa, howler, sand creature, mine monster*

Never randomized (non-humanoid). Wampa: melee, drags victims. Howler: screech stuns, leaps. Sand creature: burrows and erupts under you. Mine monster: small melee biter.

### Droids & walkers
*probe, sentry, remote, interrogator, mark1, mark2, assassin droid, saber droid, AT-ST*

Never randomized (non-humanoid). Probe/remote/sentry: hovering or fixed gun turrets. Interrogator: poisons. Mark1/Mark2: heavy walking droids. Assassin droid: shielded gunner. Saber droid: training droid with a saber. AT-ST: walker with cannons.

## All types

Team: enemy/player/neutral as defined in the game data. Used = number of placements in the 34 campaign maps by this type name. Some levels place characters through special entities instead (e.g. `NPC_BobaFett`, `NPC_Monster_Rancor`, `NPC_Droid_ATST`); those are listed after the table.

| Type | Class | Team | Weapon | Saber | Health | Force powers | Used | Pool |
|---|---|---|---|---|---|---|---|---|
| alora_dual | alora | enemy | saber | single_4 red | 500 | levitation=3 speed=3 push=3 pull=3 grip=2 lightning=2 rage=3 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | boss |
| assassin_droid | assassin_droid | enemy | blaster | - | 150 | - | 0 | non-humanoid |
| atst | atst | enemy | atst_main | - | 200 | - | 0 | non-humanoid |
| Bartender | bartender | neutral | none | - | - | - | 1 | humanoid |
| BespinCop | bespin_cop | player | blaster_pistol | - | 40 | - | 0 | humanoid |
| BespinCop2 | bespin_cop | player | blaster_pistol | - | 40 | - | 0 | humanoid |
| boba_fett | bobafett | enemy | melee | - | 400 | levitation=3 | 0 | boss |
| Desann | desann | enemy | saber | desann | 500 | levitation=3 speed=3 push=3 pull=3 grip=3 lightning=3 rage=3 drain=3 see=3 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | boss |
| Tavion_sith_sword | desann | enemy | saber | sith_sword | 250 | levitation=3 speed=3 push=3 pull=3 grip=3 lightning=3 rage=3 drain=3 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | boss |
| Galak_Mech | galak_mech | enemy | repeater | - | 1000 | - | 0 | boss |
| Glider | glider | neutral | melee | - | - | - | 0 | non-humanoid |
| gonk | gonk | neutral | none | - | - | - | 0 | non-humanoid |
| Gran | gran | enemy | thermal | - | 30 | - | 23 | humanoid |
| Gran2 | gran | enemy | thermal | - | 30 | - | 0 | humanoid |
| GranBoxer | gran | enemy | melee | - | 50 | - | 0 | humanoid |
| GranShooter | gran | enemy | blaster | - | 40 | - | 0 | humanoid |
| Ragnos | gran | enemy | none | - | - | - | 2 | boss |
| hazardtrooper | hazard_trooper | enemy | repeater | - | 150 | - | 35 | humanoid |
| hazardtrooperconcussion | hazard_trooper | enemy | concussion | - | 150 | - | 0 | humanoid |
| hazardtrooperofficer | hazard_trooper | enemy | flechette | - | 150 | - | 0 | humanoid |
| Howler | howler | free | melee | - | 60 | - | 0 | non-humanoid |
| Galak | imperial | enemy | blaster | - | - | - | 0 | humanoid |
| ImpCommander | imperial | enemy | blaster | - | 80 | - | 0 | humanoid |
| Imperial | imperial | enemy | blaster_pistol | - | 20 | - | 56 | humanoid |
| ImpOfficer | imperial | enemy | blaster | - | 40 | - | 0 | humanoid |
| Rax | imperial | enemy | concussion | - | 300 | - | 3 | humanoid |
| ImpWorker | impworker | enemy | blaster_pistol | - | 30 | - | 47 | humanoid |
| ImpWorker2 | impworker | enemy | blaster_pistol | - | 30 | - | 0 | humanoid |
| ImpWorker3 | impworker | enemy | blaster_pistol | - | 30 | - | 0 | humanoid |
| interrogator | interrogator | enemy | none | - | 100 | - | 0 | non-humanoid |
| Jan | jan | player | blaster | - | - | - | 0 | humanoid |
| jawa | jawa | neutral | none | - | 10 | - | 22 | non-humanoid |
| jawa_armed | jawa | neutral | jawa | - | 10 | - | 0 | non-humanoid |
| Jedi | jedi | player | saber | single_2 yellow | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 97 | humanoid |
| Jedi2 | jedi | player | saber | single_7 orange | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 6 | humanoid |
| jedi_hf1 | jedi | player | saber | single_1 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_hf2 | jedi | player | saber | single_2 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_hm1 | jedi | player | saber | single_3 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_hm2 | jedi | player | saber | single_4 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_kdm1 | jedi | player | saber | dual_3 random | 200 | heal=1 levitation=2 speed=1 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_kdm2 | jedi | player | saber | single_5 random | 200 | heal=2 levitation=2 speed=2 push=2 pull=3 telepathy=1 protect=2 absorb=2 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_rm1 | jedi | player | saber | single_6 random | 200 | heal=1 levitation=3 speed=3 push=2 pull=1 telepathy=1 protect=1 absorb=2 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_rm2 | jedi | player | saber | single_7 random | 200 | heal=2 levitation=3 speed=3 push=2 pull=1 telepathy=1 protect=2 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_tf1 | jedi | player | saber | dual_5 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_tf2 | jedi | player | saber | single_8 random | 200 | heal=2 levitation=3 speed=3 push=2 pull=2 telepathy=1 protect=2 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_zf1 | jedi | player | saber | single_9 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| jedi_zf2 | jedi | player | saber | single_9 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| JediF | jedi | player | saber | dual_3 random | 200 | heal=1 levitation=2 speed=2 push=2 pull=1 telepathy=1 protect=1 absorb=1 see=2 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| JediMaster | jedi | player | saber | dual_3 green | 400 | heal=2 levitation=3 speed=3 push=3 pull=2 telepathy=2 protect=2 absorb=2 see=2 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | humanoid |
| JediTrainer | jedi | player | saber | jedi purple | 400 | heal=2 levitation=3 speed=3 push=3 pull=2 telepathy=2 protect=2 absorb=2 see=2 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | humanoid |
| rosh_penin | jedi | player | saber | training | - | levitation=3 speed=3 push=2 pull=3 saberthrow=2 saber_defense=3 saber_offense=3 | 22 | humanoid |
| Kyle | kyle | player | bryar_pistol | kyle | 1000 | heal=3 levitation=3 speed=3 push=3 pull=3 telepathy=3 grip=3 lightning=2 saberthrow=3 protect=3 absorb=3 see=3 saber_defense=3 saber_offense=3 | 50 | humanoid |
| Kyle_boss | kyle | player | saber | kyle_boss | 300 | heal=3 levitation=3 speed=3 push=3 pull=3 telepathy=3 grip=3 protect=3 absorb=3 see=3 saber_defense=3 saber_offense=3 | 0 | boss |
| rocks | kyle | neutral | none | - | 100 | - | 1 | humanoid |
| test | kyle | player | none | - | - | - | 0 | humanoid |
| Lando | lando | player | blaster | - | - | - | 0 | humanoid |
| Luke | luke | player | saber | luke | 200 | heal=3 levitation=3 speed=3 push=3 pull=3 telepathy=3 saberthrow=3 protect=3 absorb=3 see=3 saber_defense=3 saber_offense=3 | 14 | humanoid |
| mark1 | mark1 | enemy | bot_laser | - | 300 | - | 0 | non-humanoid |
| mark2 | mark2 | enemy | bot_laser | - | - | - | 0 | non-humanoid |
| Minemonster | minemonster | enemy | melee | - | 40 | - | 0 | non-humanoid |
| MonMothma | monmothma | player | none | - | - | - | 0 | humanoid |
| MorganKatarn | morgan | neutral | none | - | - | - | 0 | humanoid |
| mouse | mouse | neutral | none | - | - | - | 0 | non-humanoid |
| Noghri | noghri | free | noghri_stick | - | 100 | - | 25 | humanoid |
| Player | player | - | - | - | - | - | 106 | humanoid |
| Elder | prisoner | player | none | - | - | - | 0 | humanoid |
| Elder2 | prisoner | player | none | - | - | - | 0 | humanoid |
| Merchant | prisoner | player | none | - | - | - | 4 | humanoid |
| Prisoner | prisoner | player | none | - | - | - | 16 | humanoid |
| Prisoner2 | prisoner | player | none | - | - | - | 0 | humanoid |
| probe | probe | enemy | bot_laser | - | 200 | - | 0 | non-humanoid |
| protocol | protocol | neutral | none | - | - | - | 0 | non-humanoid |
| protocol_imp | protocol | neutral | none | - | - | - | 0 | non-humanoid |
| r2d2 | r2d2 | neutral | none | - | - | - | 0 | non-humanoid |
| r2d2_imp | r2d2 | neutral | none | - | - | - | 0 | non-humanoid |
| r5d2 | r5d2 | neutral | none | - | - | - | 0 | non-humanoid |
| r5d2_imp | r5d2 | neutral | none | - | - | - | 0 | non-humanoid |
| mutant_rancor | rancor | free | melee | - | 10000 | - | 0 | boss |
| rancor | rancor | free | melee | - | 2000 | - | 1 | boss |
| chewie | rebel | player | bowcaster | - | 400 | - | 0 | humanoid |
| Rebel | rebel | player | blaster | - | - | - | 1 | humanoid |
| Rebel2 | rebel | player | blaster | - | - | - | 0 | humanoid |
| Rebel2 | rebel | player | blaster | - | - | - | 0 | humanoid |
| rosh_penin_noforce | rebel | player | melee | - | - | pull=1 | 0 | humanoid |
| alora | reborn | enemy | saber | single_4 red | 300 | levitation=2 speed=2 push=2 pull=2 saberthrow=2 saber_defense=2 saber_offense=2 | 17 | boss |
| cultist | reborn | enemy | blaster | - | 50 | levitation=3 speed=2 push=2 pull=2 grip=1 lightning=1 drain=1 | 97 | humanoid |
| cultist_destroyer | reborn | enemy | melee | - | 100 | levitation=3 | 0 | humanoid |
| cultist_drain | reborn | enemy | melee | - | 100 | levitation=1 push=3 drain=3 | 0 | humanoid |
| cultist_grip | reborn | enemy | melee | - | 100 | levitation=1 push=3 pull=2 grip=2 | 0 | humanoid |
| cultist_lightning | reborn | enemy | melee | - | 100 | levitation=1 push=3 lightning=3 | 0 | humanoid |
| cultist_saber | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=3 saber_offense=1 | 51 | humanoid |
| cultist_saber2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=3 saber_offense=2 | 0 | humanoid |
| cultist_saber_all | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=3 saber_offense=3 | 0 | humanoid |
| cultist_saber_all2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=3 saber_offense=3 | 0 | humanoid |
| cultist_saber_all_throw | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=2 saber_offense=3 saberthrow=2 | 0 | humanoid |
| cultist_saber_all_throw2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=2 saber_offense=3 saberthrow=2 | 0 | humanoid |
| cultist_saber_med | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=2 saber_offense=2 | 0 | humanoid |
| cultist_saber_med2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=3 saber_offense=3 | 0 | humanoid |
| cultist_saber_med_throw | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=1 saber_offense=2 saberthrow=2 | 0 | humanoid |
| cultist_saber_med_throw2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=2 saber_offense=2 saberthrow=2 | 0 | humanoid |
| cultist_saber_strong | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=1 saber_offense=3 | 0 | humanoid |
| cultist_saber_strong2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=2 saber_offense=3 | 0 | humanoid |
| cultist_saber_strong_throw | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=1 saber_offense=3 saberthrow=2 | 0 | humanoid |
| cultist_saber_strong_throw2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=2 saber_offense=3 saberthrow=2 | 0 | humanoid |
| cultist_saber_throw | reborn | enemy | saber | reborn | 100 | levitation=1 saber_defense=2 saber_offense=1 saberthrow=1 | 0 | humanoid |
| cultist_saber_throw2 | reborn | enemy | saber | reborn | 150 | push=1 levitation=1 saber_defense=2 saber_offense=2 saberthrow=1 | 0 | humanoid |
| cultistcommando | reborn | enemy | blaster_pistol | - | 250 | levitation=2 | 0 | humanoid |
| DKothos | reborn | enemy | melee | - | 500 | levitation=3 speed=2 push=3 grip=2 lightning=2 protect=2 absorb=2 drain=2 | 0 | boss |
| Reborn | reborn | enemy | saber | reborn | 40 | levitation=1 speed=1 saber_defense=1 saber_offense=1 | 0 | humanoid |
| reborn_dual | reborn | enemy | saber | reborn | 300 | levitation=3 speed=3 push=3 pull=2 grip=2 lightning=1 rage=2 drain=2 see=2 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| reborn_dual2 | reborn | enemy | saber | reborn | 175 | levitation=3 speed=1 push=2 pull=1 rage=1 saberthrow=2 saber_defense=2 saber_offense=3 | 0 | humanoid |
| reborn_new | reborn | enemy | saber | reborn_new | 300 | levitation=3 speed=3 push=3 pull=2 grip=3 lightning=1 rage=2 drain=2 see=2 saberthrow=2 saber_defense=3 saber_offense=3 | 100 | humanoid |
| reborn_new2 | reborn | enemy | saber | shadowtrooper | 175 | levitation=3 speed=1 push=2 pull=1 grip=2 rage=1 saberthrow=2 saber_defense=2 saber_offense=3 | 0 | humanoid |
| reborn_staff | reborn | enemy | saber | dual_1 red | 300 | levitation=3 speed=3 push=3 pull=2 grip=2 lightning=1 rage=2 drain=2 see=2 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| reborn_staff2 | reborn | enemy | saber | dual_1 red | 175 | levitation=3 speed=1 push=2 pull=1 rage=1 saberthrow=2 saber_defense=2 saber_offense=3 | 0 | humanoid |
| RebornAcrobat | reborn | enemy | saber | reborn red | 100 | levitation=2 speed=1 saber_defense=1 saber_offense=1 | 0 | humanoid |
| RebornBoss | reborn | enemy | saber | shadowtrooper | 150 | levitation=2 speed=2 push=2 pull=1 grip=2 rage=1 drain=1 see=1 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | boss |
| RebornChiss | reborn | enemy | saber | reborn | 100 | speed=1 push=2 rage=1 see=1 saberthrow=2 saber_defense=3 saber_offense=2 | 0 | humanoid |
| RebornFencer | reborn | enemy | saber | reborn | 100 | speed=1 push=2 rage=1 saberthrow=2 saber_defense=3 saber_offense=2 | 0 | humanoid |
| RebornForceUser | reborn | enemy | saber | reborn | 100 | levitation=1 speed=1 push=2 pull=1 see=1 saber_defense=1 saber_offense=1 | 0 | humanoid |
| RebornRodian | reborn | enemy | saber | saberstar2 red | 100 | levitation=3 speed=2 push=1 pull=1 see=1 saberthrow=2 saber_defense=3 saber_offense=2 | 0 | humanoid |
| RebornTrandoshan | reborn | enemy | saber | sabertrident red | 150 | levitation=2 push=2 pull=2 grip=1 rage=1 drain=1 saber_defense=3 saber_offense=2 | 0 | humanoid |
| RebornWeequay | reborn | enemy | saber | saberbroad red | 150 | levitation=2 push=3 pull=3 grip=1 rage=2 drain=1 saberthrow=1 saber_defense=3 saber_offense=2 | 0 | humanoid |
| rosh_dark | reborn | enemy | saber | shadowtrooper | 500 | levitation=2 speed=2 push=2 pull=2 grip=2 lightning=1 rage=1 protect=1 absorb=1 saberthrow=2 saber_defense=2 saber_offense=2 | 0 | boss |
| Tavion_scepter | reborn | enemy | scepter | tavion red | 400 | levitation=3 speed=3 push=3 pull=3 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | boss |
| VKothos | reborn | enemy | melee | - | 500 | levitation=3 speed=2 push=3 grip=2 lightning=2 protect=2 absorb=2 drain=2 | 0 | boss |
| Reelo | reelo | enemy | blaster | - | - | - | 0 | non-humanoid |
| remote_sp | remote | enemy | bot_laser | - | - | - | 0 | non-humanoid |
| RocketTrooper2 | rockettrooper | enemy | rocket_launcher | - | 200 | - | 0 | humanoid |
| RocketTrooper2Officer | rockettrooper | enemy | repeater | - | 400 | - | 0 | humanoid |
| Rodian | rodian | enemy | disruptor | - | 25 | - | 29 | humanoid |
| Rodian2 | rodian | enemy | blaster | - | 20 | - | 0 | humanoid |
| saber_droid | saber_droid | enemy | saber | droid | 300 | saber_defense=3 saber_offense=3 | 0 | non-humanoid |
| saber_droid_training | saber_droid | enemy | saber | droid | 50 | saber_defense=1 saber_offense=1 | 0 | non-humanoid |
| saboteur | saboteur | enemy | blaster_rifle | - | 200 | - | 62 | humanoid |
| saboteurcommando | saboteur | enemy | blaster_rifle | - | 200 | - | 0 | humanoid |
| saboteurpistol | saboteur | enemy | blaster_pistol | - | 100 | - | 0 | humanoid |
| saboteursniper | saboteur | enemy | disruptor | - | 100 | - | 0 | humanoid |
| sand_creature | sand_creature | free | none | - | 150 | - | 0 | non-humanoid |
| sand_creature_fast | sand_creature | free | none | - | 500 | - | 0 | non-humanoid |
| remote | seeker | free | bot_laser | - | - | - | 0 | non-humanoid |
| seeker | seeker | player | bot_laser | - | - | - | 0 | non-humanoid |
| sentry | sentry | enemy | none | - | 100 | - | 0 | non-humanoid |
| RebornMaster | shadowtrooper | enemy | saber | rebornmaster | 200 | heal=3 levitation=3 speed=3 push=3 pull=3 grip=3 lightning=3 rage=3 protect=2 absorb=2 drain=2 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | humanoid |
| RebornMasterDual | shadowtrooper | enemy | saber | shadowtrooper | 200 | heal=3 levitation=3 speed=3 push=3 pull=3 grip=3 lightning=3 rage=3 protect=2 absorb=2 drain=2 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | humanoid |
| RebornMasterStaff | shadowtrooper | enemy | saber | dual_1 red | 200 | heal=3 levitation=3 speed=3 push=3 pull=3 grip=3 lightning=3 rage=3 protect=2 absorb=2 drain=2 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | humanoid |
| ShadowTrooper | shadowtrooper | enemy | saber | shadowtrooper | 200 | levitation=3 speed=3 push=3 pull=2 grip=2 lightning=1 rage=2 drain=2 see=2 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| ShadowTrooper2 | shadowtrooper | enemy | saber | shadowtrooper red | 200 | levitation=3 speed=3 push=3 pull=2 grip=2 lightning=1 rage=2 drain=2 see=2 saberthrow=2 saber_defense=3 saber_offense=3 | 0 | humanoid |
| human_merc | stormtrooper | enemy | blaster | - | 100 | - | 100 | humanoid |
| human_merc | stormtrooper | enemy | blaster | - | 100 | - | 100 | humanoid |
| human_merc_bow | stormtrooper | enemy | bowcaster | - | 100 | - | 0 | humanoid |
| human_merc_bow | stormtrooper | enemy | bowcaster | - | 100 | - | 0 | humanoid |
| human_merc_cnc | stormtrooper | enemy | concussion | - | 100 | - | 0 | humanoid |
| human_merc_flc | stormtrooper | enemy | flechette | - | 100 | - | 0 | humanoid |
| human_merc_flc | stormtrooper | enemy | flechette | - | 100 | - | 0 | humanoid |
| human_merc_key | stormtrooper | enemy | blaster | - | 100 | - | 0 | humanoid |
| human_merc_rep | stormtrooper | enemy | repeater | - | 100 | - | 0 | humanoid |
| human_merc_rep | stormtrooper | enemy | repeater | - | 100 | - | 0 | humanoid |
| lannik_racto | stormtrooper | enemy | concussion | - | 300 | - | 3 | humanoid |
| RocketTrooper | stormtrooper | enemy | rocket_launcher | - | 60 | - | 19 | humanoid |
| SnowTrooper | stormtrooper | enemy | blaster | - | 30 | - | 152 | humanoid |
| STCommander | stormtrooper | enemy | repeater | - | 60 | - | 0 | humanoid |
| STOfficer | stormtrooper | enemy | flechette | - | 60 | - | 0 | humanoid |
| STOfficerAlt | stormtrooper | enemy | flechette | - | 60 | - | 0 | humanoid |
| STOfficerAlt | stormtrooper | enemy | flechette | - | 60 | - | 0 | humanoid |
| StormPilot | stormtrooper | enemy | blaster_pistol | - | 30 | - | 0 | humanoid |
| StormTrooper | stormtrooper | enemy | blaster | - | 30 | - | 377 | humanoid |
| StormTrooper2 | stormtrooper | enemy | blaster | - | 30 | - | 0 | humanoid |
| SwampTrooper | swamptrooper | enemy | flechette | - | 70 | - | 0 | humanoid |
| SwampTrooper2 | swamptrooper | enemy | repeater | - | 70 | - | 0 | humanoid |
| Tavion | tavion | enemy | saber | tavion red | 300 | levitation=3 speed=3 push=3 pull=2 grip=2 lightning=2 rage=2 drain=1 see=1 saberthrow=3 saber_defense=3 saber_offense=3 | 0 | boss |
| Tavion_new | tavion | enemy | saber | tavion red | 300 | levitation=3 speed=3 push=3 pull=2 grip=3 lightning=2 rage=2 drain=2 see=1 saberthrow=3 saber_defense=3 saber_offense=3 | 9 | boss |
| Trandoshan | trandoshan | enemy | repeater | - | 40 | - | 35 | humanoid |
| tusken | tusken | free | tusken_staff | - | 50 | - | 92 | humanoid |
| tuskensniper | tusken | enemy | tusken_rifle | - | 50 | - | 0 | humanoid |
| Ugnaught | ugnaught | neutral | none | - | 10 | - | 0 | humanoid |
| Ugnaught2 | ugnaught | neutral | none | - | 10 | - | 0 | humanoid |
| 1300 | vehicle | neutral | none | - | - | - | 0 | non-humanoid |
| 95 | vehicle | neutral | - | - | - | - | 0 | non-humanoid |
| ATST_vehicle | vehicle | free | bowcaster | - | 3000 | - | 0 | non-humanoid |
| bomber | vehicle | neutral | - | - | - | - | 0 | non-humanoid |
| bomber2 | vehicle | neutral | - | - | - | - | 0 | non-humanoid |
| fighter | vehicle | neutral | - | - | - | - | 0 | non-humanoid |
| LambdaShuttle | vehicle | neutral | none | - | - | - | 0 | non-humanoid |
| Rancor_vehicle | vehicle | neutral | none | - | - | - | 0 | non-humanoid |
| Swoop | vehicle | neutral | blaster | - | - | - | 27 | non-humanoid |
| Swoop_black | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Swoop_blue | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Swoop_cin | vehicle | neutral | blaster | - | - | - | 5 | non-humanoid |
| Swoop_gold | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Swoop_green | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| swoop_mp | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| swoop_mp2 | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Swoop_purple | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Swoop_red | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Swoop_silver | vehicle | neutral | blaster | - | - | - | 0 | non-humanoid |
| Tauntaun | vehicle | neutral | none | - | - | - | 3 | non-humanoid |
| wampa_vehicle | vehicle | neutral | none | - | - | - | 0 | non-humanoid |
| WildTauntaun | vehicle | neutral | none | - | - | - | 3 | non-humanoid |
| Wing | vehicle | neutral | - | - | - | - | 0 | non-humanoid |
| wampa | wampa | free | melee | - | 800 | - | 0 | non-humanoid |
| Weequay | weequay | enemy | bowcaster | - | 30 | - | 29 | humanoid |
| Weequay2 | weequay | enemy | bowcaster | - | 30 | - | 0 | humanoid |
| Weequay3 | weequay | enemy | bowcaster | - | 30 | - | 0 | humanoid |
| Weequay4 | weequay | enemy | bowcaster | - | 30 | - | 0 | humanoid |
| nullDriver | kyle | neutral | none | - | - | - | 0 | humanoid |
| RocketTrooper_ver1 | stormtrooper | enemy | blaster | - | 30 | - | 0 | humanoid |

## Placements through special entities

| Entity (NPC_...) | Placements | Maps |
|---|---|---|
| monster_sand_creature | 131 | t1_danger |
| droid_protocol | 14 | t1_rail, t1_sour, t1_surprise, t3_byss, taspir1, vjun1, vjun3 |
| tie_pilot | 10 | t2_dpred, t2_wedge, t3_byss |
| droid_assassin | 9 | t2_rogue, vjun3 |
| droid_r2d2 | 8 | hoth2, hoth3, t1_fatal, t1_rail, t1_sour, t2_wedge, taspir1, vjun3 |
| droid_r5d2 | 8 | hoth3, t1_sour, t1_surprise, taspir1, vjun3 |
| monster_howler | 7 | yavin1b, yavin2 |
| droid_mouse | 6 | hoth2, t1_fatal, t1_surprise, t3_byss, taspir1, vjun3 |
| kothos | 6 | vjun3, yavin1b |
| droid_remote | 5 | yavin2 |
| chewbacca | 5 | t1_sour |
| droid_probe | 5 | hoth2 |
| droid_gonk | 5 | t1_surprise, t3_byss |
| droid_sentry | 4 | vjun2, vjun3 |
| bobafett | 4 | t3_bounty |
| droid_saber | 3 | vjun3, yavin2 |
| cultist_saber_powers | 3 | t3_rift |
| monster_wampa | 3 | hoth2, hoth3 |
| droid_atst | 2 | hoth2, t2_dpred |
| tavion_new_dark | 2 | yavin1b |
| droid_interrogator | 2 | vjun3 |
| monster_mutant_rancor | 1 | t3_stamp |
| monster_rancor | 1 | t2_rancor |
