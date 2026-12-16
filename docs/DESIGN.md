# Jedi Millennium - design (v1 from Marcin, 2026-12-04)

Marcin's design text, kept word for word below. Open questions and decisions
that refine it go to `DECISIONS.md`; this file is updated when Marcin
changes the design.

---

Make the game run on windows 10 and 11, along with all the necessary optimizations for fast loading and good framerate. 
In the main menu (portrait, same as in UT Millenium) we have Stats on top (Force Users, Soldiers, Droids, where Force Users are most important, plus Missions cleared and Arenas cleared)

Also, three important buttons, like Easy Hard Medium match choices in UT Millenium, here we have "Tutorial" (opens the Training Mission from single player campaign, with no changes and the player character is Zebrak female face 2 and torso 2 yellow with yellow single lightsaber and first hilt), Mission, Free Arena and Duel Arena.

Mission and Arena buttons are more important than Tutorial

Mission launches a random mission with our choice of difficulty and enemies (below). BUT the Main Bosses (like Bounty Hunter) are never randomized. If a certain Force Skill or Weapon is needed for a certain mission (like a grenade to blow something up), the player should start with it or it should be available in the mission. There's no saving and a single life ;)

Free Arena Launches a map from Multiplier - it can be anything, like a CTF map, a Free For All Map or anything that uses big numbers of players, except that Assault-Objective like game mode (we dont use maps from that). It puts you in a Free For All match filled with Bots of random Force User enemies from the chosen enemy type (Jedi/Sith - with random models, where Jedi have random Custom Character models and sabers, and Sith use the Camapign Sith force users so whoever had a red lightsaber). Get a given number of kills (some random Free-For-All recomended thresholds) and you win. BUT! You have 5 Lives (Respawns). If you run out, you die and lose. So we need a Lives counter (red, with some icon that fits, like skull or sometihng - find something fitting in the game files. If you can't, let me know and I'll find some icons in google icons). Also, we dont count bot-on-bot kills - just player kills. So there must be two counters actually: Lives left and Frags (both need icons, first one is Red, second is Green, where frags are marked as X/Y (so X out of Y). Put these counters in a big visible sizes somewhere where there are no UI elements in OG game).  

Then we have the Duel Arena: picks random Duel or Power Duel arena and puts you against waves of Force Users (same differentiation as before). Theres 10 or 15 of them to be killed and they are released in waves of 1, 2 or 3 at a time, with 3 being rarest (like, you should see a 3 once every 3 matches statistically - dont make it a hard rule, but a % chance of that). Like in Free Arena, we have Kills to do and 3 Lives. Spawn next wave 3 seconds after the last enemy from previous wave is gone. 

If you finish a mission or arena, there's a slow down of time across 2s, fade out to black, and we see a MISSION CLEARED / ARENA CLEARED screen, with your chosen character doing random attack animaitons one by one in slo mo in place with camera slowly rotating around them. Button CONTINUE brings you back to main menu. 

If you die, you see the same Mission/Arena end screen but with your character dying in slo-mo and lying on the floor after that, with a YOU DIED screen similarly animated as in Dark Souls. 

Above these buttons we have a simple difficulty choice (default: Jedi) and Enemies choice (Sith = red-lightsaber Users + stormtroopers, Republic = Jedi from last mission but on aggro + tattooine Mos eisley mission type mercenaries, and last choice is Random = chooses one or the other). Enemies kill stats dont differentiate between these: there are only Force Users (lightsabersand mages of different type) and soldiers (gunners of different types).

There are two more buttons: Settings and Character

Character - A priminent, important button. Brings up the Profile menu from Multiplayer (you cna choose your player model or choose a custom one, along with next screen of lightsaber choice). 

Now interesting changes: Always our Lightsaber skills and Force Jump are maxed out. All other powers are on Level 1. Now, for each Soldier kill (stormtroopers and the like guys with guns) we get 3-6 Credits (new currency that we show in a panel of Main Menu and it appears (fades in and fades out) when we get new Credits in-game, somewhere theres no UI in OG game), and we get 10-15 Credits for Force User kills and 30 for completing a Mission and Free Arena, and 20 for Duel Arena). We use these Credits to boost our Force Powers for the next mission (we use a similar menu as the Force choice Menu in Multiplayer, but the Credits bought levels are shown with yellow indicators). Each level costs increments of 200 credits and is consumed upon starting the game mode (so credits are gone and our abilities are improved for this one game session. If we quit or finish or die, the bought levels are reset. Likewise we can buy equipment for the mission. We always have the default blaster, and each other gun (with full starting ammo) costs 200 credits. Likewise, we start the next game with it and thats done. This entire menu is under the Shop button in Main Menu (it should be marked in gold color, like the new Credits panel and number. For the Credits find some fitting icon in-game, can be anything really.

So when we start a Mission, we have a loading (just use OG Game assets to make it prettier and maybe animated than in original game) and then we have the Briefing Screen (just like in UT Millenium) with either rules of the Arena and thumbnail of the map and map info, or likewise the campaign briefing of the mission and map thumbnail and map info. If the Cutscenes are in-game (not prerendered) then we just play them along th emission as usual with the chosen player model and such. If a mission doesnt have an official briefing, just come up with something. If theres no Thumbnail, come up with some replacement like "Unknown Place". Also add some nice screen-like effects to this screen, like that noise animation on UT Millenium pre-match screen.

There is a hidden Dismemberment setting somewhere if I remember right. Turn it ON by default always. 

Settings button: Here we have all settings that are relevant to the modern user ("What the fuck is Vooodoo or OpenGL" is a common concern in 2026 and nobody cares, just make it work out of the box. If there are any community-agreed good hidden settings that could be turned on, do it of course). 

The main menu should play some nice menu music on loop, and buttons should have a nice SFX to them. Main Menu is in Portrait mode, but other menus (like Shop or Character) can resize the window to 4:3 bigger window. The game itself is always played in fullscreen or bettwr, borderless fullscreen if possible with widescreen resolutions supported (and remember the player can choose that in settings too).

Setup: like UT millenium, find the latest official version of game files (like steam, gog or whatever) in popular places and make folders and shortcut to Jedi Millennium like in UT Millenium). 

Before we proceed - did I forget anything? Give me a list I should consider or choose before we get balls-deep into that. Then I'll make the projects and so on. Btw, I started once both single player and multiplayer modes of the game for you.

PS (Marcin, 2026-12-04): Credits just like in UT Millenium. Button and contents, I mean.
