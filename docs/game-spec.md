# RomakaseOS games

RomakaseOS launches each original game with LÖVE 11.5. A `.love` file is a ZIP archive with `main.lua` at its root.

## Create a game

1. Install LÖVE 11.5, Python 3 and PyYAML.
2. Copy the template with `cp -r games/TEMPLATE games/my-game`.
3. Set `name`, `desc`, `genre` and `players` in `games/my-game/meta.yml`. Add `kids: true` when the game is right for small children. [Kids mode](../README.md#kids-mode) then picks it first.
4. Edit `games/my-game/main.lua`.
5. Run `./scripts/play-game.sh games/my-game`.
6. Add a gameplay capture at `games/my-game/screenshot.png`. Use a 960 by 544 PNG for the library.
7. Check the package with `./scripts/play-game.sh --validate`.
8. Create the archive with `python3 scripts/pack-games.py pack games/my-game my-game.love`.
9. Test the archive with `love my-game.love`.

The package script reads each game directory and includes local assets and linked modules. It excludes `meta.yml` and `screenshot.png` from the archive.
The OS package installs games, screenshots and `gamelist.xml` under `/usr/share/romakase/games`.
To add a game manually, copy the archive to `/userdata/roms/romakase/`.

## Share a game

A game can also stay in its own GitHub repository. Tag a release with the `.love` file, then add the link to `community/`. The game shows on the website and in the launcher under `Community`. [community/README.md](../community/README.md) has the steps and the rules.

## Runtime

Use `love.load`, `love.update` and `love.draw` for a standalone game. Use the LuaJIT syntax that LÖVE 11.5 supports.
Set a unique `t.identity` in `conf.lua`. Store progress with `love.filesystem`.
The launcher sets `XDG_DATA_HOME` to `/userdata/saves/romakase` for original games.
The launcher draws the frame rate over the top right corner of the game when **Show FPS** is on. A game needs no code for it.
The launcher shows its loading screen until the first picture of the game. Do slow work in `love.load`, before that picture.

Lava Chicken uses its own renderer and physics. It keeps the `chicken` package name and save directory. Four games share `games/studio.lua` for graphics, sound, controls and progress.
`games/arcade.lua` manages acts, menus and music for Duel Tanks, Maki Stack and Neon Drift.
The packer includes these files in each archive. Each game runs independently.

## Controls

Support a D-pad and a keyboard. Accept either A or B to start and retry.
Use Start to pause. Reserve Back plus Start and Right Shift plus Enter to quit.
Support Escape as an alternative. Check both the 640 by 480 handheld layout and a widescreen layout.

The four games that use `studio.lua` map arrows to movement, Z and X to actions, S to the special action and P to pause.
Duel Tanks maps player two to I, J, K and L for movement, N or M for fire and H for reflection.

### Lava Chicken

Use Left and Right to select a world. Press Z to start Wild Worlds, X for Story or S for Arcade.
The gamepad equivalents are A, B and X.

In Wild Worlds, press Z to flap. Hold X to dash. Press Down in the air to slam.
Press C for Lava Roar. The gamepad equivalents are A, B, Down and Y.
Press P or Start to pause.

Dash through the titan's mark or use Lava Roar near it. Two counters earn the titan's help against the guardian.
The chicken revives once per attempt. The game saves each world's best score in `worlds.txt`.

### Norn

Norn is an open realm seen from above. Its first name was Thornkeep. The folder `games/thornkeep`, the scripts, the package and the folder of the saves keep this name, so old saves load. In the story, Thornkeep is the castle of the Hollow King.

To draw the logo of the title screen again, run `luajit scripts/make-norn-logo.lua`. For a larger one, add a file, a width in pixels and `dark` for a dark ground.

Move with the arrows, the D-pad or the left stick.

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Strike, talk, open, gather or travel | Z | A |
| Roll away, gallop in the saddle, stop fishing or close a window | X | B |
| Cast the ready spell | S | X |
| Use the quick item | C | Y |
| Next spell | A | L1 |
| Next quick item | D | R1 |
| Sneak, or get off a steed that flies | Q | L2 |
| Call your steed, or get off it. A steed that flies takes off or lands | E | R2 |
| Menu | P | Start |
| Map | Tab | Back |

Hold the action button to keep fighting, mining or felling. The menu stops the game.
A roll costs 14 stamina. No blow hits the hero during the roll, and a new roll breaks off a swing or a spell. On a mount, the same button only dismounts.
R2 needs a tame beast that can carry a rider and stands within 4 tiles. While the hero rides, a hard hit can throw him from the saddle.
In a window, the D-pad moves, A selects and B closes. L1 and R1 change the tab. On the map, X or Y changes the zoom and the stick moves the view.

At a forge, a bench, a cauldron or a fire, the action button opens the list of goods. The forge sorts its goods into tabs:
`Goods`, `Blades`, `Hafted`, `Spears`, `Bows`, `Staffs`, `Shields` and `Armour`. A tab without a recipe does not show.

| Action at the forge | Keyboard | Gamepad |
| --- | --- | --- |
| Next tab | Left or Right | D-pad left or right |
| Next metal | A or D | L1 or R1 |
| Make one | Z | A |
| Make 5 | S | X |

The metal of the window counts for each recipe with a part of metal. A better metal needs a higher skill, and it gives more damage or armour.
When the hero has the parts, the number beside a recipe shows the chance of success. A failure takes half of the parts. The row `Mend worn gear` in `Goods` uses 1 iron ingot for each worn item.

A new hero has a low or a high voice. The row `Voice` on the first screen changes it and plays a sample.
A skull on the map shows the lair of each lord and boss that the hero knows. It is red while the owner is at home, gold for a goal of the story and grey while the owner is away.
The map then shows the days until the return. The nearest zoom also names the owner.
A creature with a ring of silver or gold is a champion. It has twice the health and one more deed, and it drops a good item. Its ring burns bright before the deed.
A boss and each of the six lords show their health at the top of the screen. A fallen boss comes back to its lair after 3 days, which is 48 minutes of play. The journal lists the bosses below `Great foes`. A boss that cannot reach the hero goes home and heals.
The gold lines of a weapon or a shield name its properties. For example, an axe breaks armour, and a toothed blade opens a wound.
The signs beside the bar of a foe show poison, a wound and broken armour. A bandage closes your own wound.
A blow that takes a tenth of the health of the hero is a hard blow. Each hard blow of a lord or a boss during the work halves what the bandage heals. The blows of other creatures do not change it. `G.binding()` returns this number, and `G.HARD` is the part of the health.
Stars, thorns or a skull on a figure show that it is stunned, held or in fear.
Each of the six lords leaves a weapon that nobody can make. It stays with you when you die.
The menu shows the hero as he stands in the realm, with all his gear. The portrait beside the bars is painted for a hero in plain mail or plate. In all other clothes it shows the live figure. In the Worn tab, the button for the ready spell turns him by 45 degrees.
The Worn tab has places for hands, legs and feet. A place for the armour of a steed shows when you have a beast to ride.
A small diamond beside the name of an item stands for one magic mark. An item shows at most four diamonds.
A place `Over` holds a tabard, a surcoat, a sash or an apron above the other clothes. Clothes protect little, but each piece has a use: mana, stealth, better prices, more weight to carry or help with a trade.
Brew a pot of dye from three herbs at a cauldron. A weaver in Rowanmere, Saltmarket, Gullhaven or Dustwall puts it on your gear for 15 gold. She also gives one piece the look of another piece for 100 gold. The weaver of Lindenhall takes a leaf for a new colour.
Press `L2` on the Worn tab to save two outfits, and press `R2` there to change to the other one. You cannot change your clothes in a fight.
A guard calls a hero in a black hood. Talk to him and show your face, or take the hood off. A hero who walks away loses honour.
Five sets of armour have four pieces each: a helm, a plate, gauntlets and greaves. Two worn pieces give a small bonus, and four pieces give the full bonus. The details of a piece show its set, the worn pieces and the next bonus.
The Warden of Rowanmere gives you one piece of her own set for each seal from the second to the fifth. An older save gets these gifts when you talk to her.
A messenger in Whitepike has a letter for you. It lets you sail to Alvey, the Elf Isle, from the pier on the north coast of Frostmark. Without the letter, the mist turns your boat or your ship back. With the letter, a gold mark on the maps shows the pier, and later the hall of the elder.
The Star Pool on the isle restores your health and your mana, and it saves the game. The arch of the isle knows you when you are a Guest of the elves and talk to the elder.
The elves take no gold. Their money is the Linden Leaf, and only their jobs pay it. Each leaf that you spend raises your favour by one.
Favour has four levels: Stranger, Guest at 10, Friend at 40 and Kin at 100. A higher level lowers the prices, opens doors and adds goods. The row `The elves of Alvey` in the journal shows it.
The board on the square and the elves with a note above the head have seven jobs. To fell a linden or to hit an elf lowers your favour.
Three creatures of the west wood have one rule each. A Blight Beetle that runs against a tree lies on its back. The wounds of a Rotten Treant close in the dark. The Dark Stag hears you, but it does not see you. A blow of the Leaf Blade makes no sound, but the stag kicks around itself after it.
The Book of Names in the library tells the sign and the weakness of a creature. After a victory you can write a page, and then you read another page without a price.
An ogre, an ettin or a troll cannot pass a jar of strong wine. An imp or a gloamling runs from red beans. Both stand in the quick items.
Kin can raise a young hippogriff in the stable on three days. It needs a cooked fish, a brush and a walk to the Nest Cliff.
The herd of the centaurs has a camp in the south-east of the Bonewind Steppe. A hero who strikes nobody is a guest there. He can trade, race against Swift Ylva, run against the chief and look for a lost foal.
A centaur scrapes the ground three times before its charge, and it cannot turn. An open jar of strong wine pulls the whole group. Then they hit harder, but they guard nothing.
Hyenas wait until you are weak. A herd of bison or antelopes runs in one direction. The sting of the queen at the Quiet Well sticks in the ground when it hits nobody.
A winged tiger leaps at the head. Roll below it, and its back is open for two seconds. You can tame it, and it carries you through the air.
Medusa lives on the isle south-west of the steppe. When all her snakes point at you, turn away from her. Who looks into her light is stone after two seconds. A shield of silver, a Mirror Shield and the still pool show her own face to her.
Three drops of her blood wake three people of stone. After that they stand at the landing of the Long Land, and one of them trades.
A door below the great linden of Alvey leads to The Hollow Root, a cave with three levels. The elder opens it for a Friend of the elves.
Light opens the curtains of roots in the first level. In the second level, golden sap heals you, but it holds your feet when you stand still. Two boats of bark go with the sap.
Nidhogg eats the root in the last level. Hide from his breath behind a wall of roots, and let him run into one. When he eats, he heals. Stop him with fire in a basin of sap or with two blows on the last part of his tail.
After his fall, the linden blooms and the elves call you Kin. The dead trees of the west wood become green over three days. His seed grows beside your house.
The hydra sleeps as a hill of reeds in the swamp Lantern Mire. Two heads grow from a cut neck after five seconds, unless fire touches it. Wick Fenn waits on the shore with a torch and helps you. No blade hurts the gold head. Lure it under a hanging rock and cut the rope.
The Serpent with Eight Heads sleeps as a hill behind the gate with eight knots on Redgate Isle. Mother Osa opens the gate after you put out the lights of the mountain. Pour strong wine into the barrels. A head that drinks falls asleep, and only a head that sleeps takes the full blow.
A head of the serpent that you cut off stays off for three days, also when you leave the valley. A sword without a name lies in its tail, and you choose the name.
Each region has one rare creature with a sign of its own, such as roses that grew over night. The people in the towns tell its story in three rumours, and the third one tells its rule.
The first victory over a rare creature gives an item with a name. The creature comes back after 90 minutes of play. The row `The long hunt` in the journal opens a list of all that you know.
Old Scree sleeps as a hill in Copper Pass. Knock on the rock to wake him. His plates stop a blade, but after his great blow he kneels.
Hrym of the Ice stands on a lake in Frostmark. His shield stops each blow from the front. Break it with fire, or go around him.
The Drowned Queen sings at night in Night Fen. In the dark she is mist, and in the light she has a body. Light the four braziers around her pool again when she puts one out.
Three people of the region come and help against each of these foes. A post beside the place tells the rule.
The thunder ox comes out of the sea to the Gull Shore in heavy rain. Roll through the rings of each landing. After three leaps it stands still for a moment. Its hide makes a drum that stuns the foes around you.
Eldorm leaves an egg. Warm it beside lava, at a fire in the snow, at the hearth of a house or in the sun on a ship. The place decides the colour and the breath of the dragon. It opens after two days of the realm.
The young dragon follows you. Each of six foods teaches it a trick. With food on five more days it grows two times. The large dragon is a steed that flies. A dragon without health flies home and rests for one day.
The first page of the Book of Deeds lists all pages. Button A opens a page, and button Y goes back to the list. A full page gives a title, a pot of dye or a banner. Button Y on the first page changes your title.
The bowyer makes heads and small statues of foes that you defeated. The sign of your house gives each piece a place on the walls.
The first plain job on each notice board is the hunt of the day. The map shows the place.
The game saves each 90 seconds when no foe is near, after a rest and on exit. It stores the realm of the first hero in `realm.sav` and the previous save in `realm.bak`.
The row `Extreme test` on the title screen measures the device. The test has five acts, and it takes about 75 seconds. In the last act, more foes come until three seconds in a row are slow, or until the horde has 480 creatures.
The numbers on the picture show the speed, the processor, the graphics chip and the memory. A card with the results comes at the end, and the file `extreme.txt` in the save folder keeps them. The test never writes a save. Button X hides the numbers, and B stops the test.
To run it on a device over SSH and get the time of each frame, use `./scripts/stress-thornkeep.sh user@host`.
On the Mali graphics chip, the driver tells its busy time only after `echo 1 > /sys/class/drm/card*/device/profiling`. The test leaves out each number that the device does not tell.

The title screen lists up to 8 heroes. Each hero has a realm of his own. The files of the second hero are `realm2.sav` and `realm2.bak`. The file `realm2.card` holds what the list shows.
Button X in the list deletes a hero after a question. The last deleted save stays in the folder as `gone.sav`. To bring this hero back, give the file the name of a free number.
A new hero has a name of your own with up to 14 letters. Write it with the sheet of letters or with a keyboard.
The screen of a new hero has 11 faces, 8 colours of eyes, 20 cuts and 10 beards. The hair and the first clothes can have each of 95 dyes, 55 of them bright.
A weaver dyes clothes, armour, shields and weapons. The first row of the page `Dye` changes your cut, your beard and the colour of your hair. The six rare dyes work on hair too.
Each mage sells blank runes and Rune Books. A workbench makes them too. Use a blank rune to mark the place where you stand, and give the place a name.
A Rune Book holds 16 marked runes and 10 charges. A travel costs one charge, and a gate costs three. One Moonbell and one Bone Dust fill one charge.
A gate stays open for 40 seconds. You walk through it in both directions, and your beasts follow you. The spells `Homeward` and `World Gate` do the same for mana and herbs.
Runes and books are blessed, so they stay with you when you die. The realm map shows each marked place in blue. Button Y opens the book when you choose it as the quick item.
The System tab sets the sound, the music and the frame rate. Choose 30 frames per second to save power.
The switch `Frame meter` in this tab shows six numbers in a corner. It is off by default.

- `Frame` is the time from one picture to the next in ms, and `Work` is the time that the game needs for a picture.
- `Late` counts the late frames of the last 600. A late frame takes more than 1.25 times its normal time.
- `Quads` counts the parts of the scene, `Pictures` counts the figures that get a new picture, and `Shapes` counts the parts of these figures. These three numbers are for one frame.

The switch `Developer mode` in this tab adds the row `Cheats` below it. It is off by default.

- `All five gifts` gives the next five rows at the same time.
- `10 million gold` puts the gold into your purse.
- `Full skills` sets all skills to 100 and teaches each spell.
- `Flying dragon` gives a large dragon that is your steed. A small dragon that you have already grows.
- `Warrior armour` puts the full Firstfire set and the Bale Sword on the hero. The old gear goes to the bank.
- `Weapons in the bank` adds the best weapons and shields of the realm to your bank.
- `No damage` and `Endless mana and stamina` are switches. They count for each realm until you turn them off.

A save keeps the gifts. The file `games/thornkeep/cheats.lua` holds the list, so a new gift or a new switch goes there.

A heavy blow marks its place on the ground first. Leave the mark before it is full, or roll at the moment of the blow.
An arrow in a mark shows the direction of a charge. A creature that runs into a wall is stunned for a moment.
A tree that hides a mark becomes thin until the blow. Its trunk still blocks the way.

A beast that is almost beaten kneels for 12 seconds. The hero needs 10 Taming, and more for a strong beast. Press the action button beside it to tame it, or hold the button to strike on.
The label shows the chance. Each bad try raises it, and the twelfth try never fails. To stop the kneel, turn off `Beaten beasts kneel` in the journal below `Your beasts`.
Your pets share 3 places, and a strong pet takes 2 or 3 of them. A stable keeps the others.

A beast that can carry you is a steed. It needs no place and it does not fight. Your chosen steed comes when you call it, on land and in caves. It does not come on the water, into a house or near most of the bosses.
A gallop lasts about one second and costs stamina. The first blow after a run hurts half as much again. A hard blow throws you from the saddle.
A steed that loses all its health rests for one day, which is 16 minutes of play. A stable sells the horse and the cloths for the saddle.
The Book of Deeds is a tab of the menu. It shows each mount as a dark shape with a hint, until you own it.

A gryphon flies. Hild Skarrow keeps the roost at the east gate of Rowanmere. Fly her trial through twelve rings in 50 seconds, and she sells you a gryphon for 2500 gold. A time below 22 seconds wins her ring.
She also flies you to the door of each cave that you found. The price is 60 to 240 gold.
In the air, the arrows give the direction, B gives a burst for stamina, and without a direction the gryphon glides on. R2 lands, and a second press breaks the landing off.
The ring on the ground is green when you can land there. A small ring shows the place of the touch. A red ring with a cross means that you cannot land there.
The sky of a land opens with its arch. At a closed border the gryphon turns back. The Blight opens after the fall of the Hollow King.
A bow and spells work from the saddle. Without a bow, A starts a dive with the claws. No blow from the ground reaches you, but archers, mages, ballistas, harpies and gargoyles do. Turn away from them when they aim.
In a storm, leave the ring before the lightning strikes. Below 20 percent of your health, the gryphon sinks to the closest free ground.
Eight high nests stand on rocks that only a flyer reaches. The page `The Sky` in the Book of Deeds lists them.
A wild gryphon attacks only a visitor who comes close to its eggs. Bring a stolen egg back to its nest in Frostmark, and a White Gryphon is yours without a trial.
A save in the air loads on the ground.

A dragon is dangerous in four places. The breath reaches the front, the wings strike both sides, the tail sweeps the ground behind, and the claws reach a hero beside the head. Brenna Ashcloak in Copperholt teaches these places, and she pays once for each kind that you defeat.
At 60 and at 30 percent of its health, a dragon takes off and circles twice. Then it burns a line or falls on a mark. Arrows, bolts and spells reach it in the air. After each landing its head hangs low for 1.5 seconds or more, so strike then.
The breath of Vetra leaves ice, and you slide on it. A roll does not slide, and fire melts the ice. The breath of a Bog Drake stays as a cloud of poison.
Four dragons sleep on gold: Old Hraun, Ember Fang, Vetra and Eldorm. Each bed shows one thing that is certain. Sneak to it and take it, or defeat the dragon. Each step on the gold makes a sound, and a dragon that wakes roars first.
Pull the copper wire in Copper Pass to call a storm for two minutes. It works once in a game day, and it brings the Squall Drake to its rock.
A Drake, a Frost Drake and a Squall Drake can carry you through the air. They need 84, 88 and 92 Taming. A drake that gives up in the air flies down and kneels, so land beside it. In the saddle, A gives the breath of the drake every 8 seconds. A scale below the bars is dim until the next breath is ready. The Drake lights the night, the Frost Drake crosses water on ice, and the Squall Drake is faster in a storm.
A smith makes a coat, a helm and a shield from the scales of each kind. Each set protects from the breath of its dragon. A dragon tooth makes the best spear, and an Elder Horn makes the best bow.
From 45 fame on, a drake can visit a town, at most once in 4 game days. Its shadow passes 8 seconds before it lands. The guards fight beside you, and the town pays for the victory. For a hero with less than 112 health, the drake only flies past.
The arrows go from picture to picture. At the left or right edge, they change the tab.

Three scripts generate the art, the marks and the map. The art scripts need ImageMagick.

```sh
luajit scripts/make-thornkeep-art.lua
luajit scripts/make-thornkeep-marks.lua
luajit scripts/make-thornkeep-world.lua
luajit scripts/test-thornkeep.lua
luajit scripts/test-thornkeep-world.lua
```

#### Add a content pack

A content pack is one file in `games/thornkeep/more/`. It adds creatures, items, places and rules without a change in the other files.
This example adds a boss with a lair in the hills.

1. Write the rows and the rules in `games/thornkeep/more/tusker.lua`:

   ```lua
   local P={}
   function P.data(X,kit)
     -- Health, damage low and high, armour, speed, swing time, reach, sight, gold, side.
     kit.mob('old_tusk','Old Tusk',420,12,22,8,3.8,1.3,1.6,7,40,'foe',{look='war_boar',size=3,voice='boar',xp=140,
       boss={days=2,title='Terror of the hills'},drops={{'horn',2,2},{'hide',6,9}},
       deeds={{id='charge',act='charge',form='line',r=8,half=.7,charge=12,time=.95,rest=1.1,wait=7,near=2,far=8,dmg=2.6,push=2,throw=true,sound='growl'}}})
     X.rumours[#X.rumours+1]='A boar with a broken tusk rules the hills in the north.'
   end
   function P.game(G)
     G.on('kill',function(m,_,mine) if mine and m.mob=='old_tusk' then G.say('The hills are quiet.','ffda48') end end)
   end
   return P
   ```

2. Put the lair on the map and test the pack in `scripts/thornkeep/tusker.lua`:

   ```lua
   local T={}
   function T.world(kit) kit.spawn('old_tusk',243,97,1,{lord=true,r=1}) end
   function T.test(kit)
     local G,h=kit.G,kit.new()
     kit.strong() kit.clean()
     local m=G.spawn('old_tusk',h.x+3,h.y)
     kit.check('Old Tusk is a boss',m.boss and m.boss.days==2)
     G.hurt(m,m.hp*9,h) kit.check('he leaves his lair for 2 days',h.bosses.old_tusk.n==1 and not G.bossReady('old_tusk'))
   end
   return T
   ```

3. Add `'tusker'` to the end of `M.names` in `games/thornkeep/more.lua`. A save holds numbers of mounts, caves and arches, so the order of the old packs must stay.
4. Build the art and the map, and run the tests:

   ```sh
   luajit scripts/make-thornkeep-art.lua
   luajit scripts/make-thornkeep-world.lua
   luajit scripts/test-thornkeep.lua
   luajit scripts/test-thornkeep-world.lua
   ```

The boss now has its bar, its row in the journal, its music and its skull on the map. The rules test plays each new creature, deed and recipe without more work.

Each module calls one function of a pack, when its own tables are ready. A pack needs only the functions that it uses:

| Function of the pack | What it adds |
| --- | --- |
| `defs(D,kit)` | Things, floors and walls |
| `data(X,kit)` | Items, recipes, spells, creatures and talk, with `kit.mob`, `kit.weapon`, `kit.armour`, `kit.supply`, `kit.make` and `kit.spell` |
| `voices(specs,families)` | Sounds and voices |
| `music(themes,lands)` | Pieces of music, as `score.lua` explains them. `like='boss'` takes each absent field from the piece `boss`. The field `tune` of a boss names its own piece in place of `boss` |
| `models(M,kit)` | Body plans |
| `cast(add,C)` | Figures and their colours |
| `motion(T)` | Movements with a name |
| `sky(S,lands,towns)` | Weather and light of a land |
| `game(G,kit)` | Rules of the fight and of creatures |
| `deeds(M,kit)` | Rules outside the fight, and fields of the save in `kit.keep` |
| `ui(U,kit)` | Windows |
| `trial(T)` | A scene for the frame meter |

The file in `scripts/thornkeep/` can have these functions: `art`, `ground`, `floors`, `walls` and `roofs` for the art, `world` for the map, and `test` and `limits` for the rules test.

`G.on(name,fn)` calls a function at a moment of the game. The moments are `new`, `load`, `save`, `update`, `scene`, `visit`, `focus`, `spawn`, `boss`, `champion`, `deed`, `phase` and `kill`.
The moments `update` and `scene` come in each frame. A pack that has nothing to do in most frames gives a third value, the number of seconds that it can rest:

```lua
G.on('scene',function(scene,draw)
  if not nest or not draw.close(nest.x,nest.y,90) then return end
  draw.push(nest)
end,.2)
```

The game calls this function again after about 0.2 seconds. A function for `scene` stays awake while it adds something to the scene. A function for `update` stays awake while it returns `true`. Its first value is the time since its last call.
A jump of the hero to another place wakes all functions.
A new weapon also needs a shape in `arms.lua`. A phase of a boss needs a deed that opens it. The test names what is absent.

A content pack adds new places to the map. It calls the tools in `scripts/thornkeep/builder.lua`, such as `kit.town`, `kit.dungeon` and `kit.isle`.
The comment at the top of that file has an example. `scripts/test-thornkeep-world.lua` builds a trial map with these tools and plays on it.
A place draws its random numbers from its name. So a change in another place does not change its houses or its levels.

A save holds coordinates, so the old ground must stay the same. A new place names the ground that it changes in the list `late` of `places.lua`.
To compare the map with the map of a release, run these commands. The script fails when a tile changed outside that list.

```sh
mkdir /tmp/old
git archive v0.6.0 games/thornkeep | tar x -C /tmp/old
luajit scripts/compare-thornkeep-world.lua /tmp/old
```

The rules test runs its parts at the same time: `base`, `limits`, one part for each file in `scripts/thornkeep/rules/` and one for each content pack.
The files in `rules` test the figures and the marks: `people`, `beasts`, `crawlers`, `dragons`, `arms`, `plates`, `marks` and `moves`. To add a part, add a file there and its name to `blocks` in `scripts/test-thornkeep.lua`.
To run one part, add its name, as in `luajit scripts/test-thornkeep.lua people`.
To run a part with other chance numbers, add a seed, as in `TK_SEED=7 luajit scripts/test-thornkeep.lua people`.

`scripts/thornkeep/balance.lua` plays fights without pictures and counts the victories. The rules test does not load it.
The hero wears what a player has at that place, and he misses one mark in four.

```bash
luajit scripts/thornkeep/balance.lua list                  # The foes with the gear that fits
luajit scripts/thornkeep/balance.lua fight minotaur 50     # 50 fights with one foe
TK_HP=1.2 TK_BLOW=1.1 luajit scripts/thornkeep/balance.lua fight minotaur 50   # The same fights with other numbers
luajit scripts/thornkeep/balance.lua tune minotaur 40      # Look for the health and the blows that give the wanted victories
luajit scripts/thornkeep/balance.lua blows                 # The part of the health that each blow takes
luajit scripts/thornkeep/balance/money.lua trades          # What each recipe costs and brings
```

Run `fight` after each change of health or damage. A normal blow takes at most half of the health of a fitting hero, and a marked blow at most 80 percent.
`G.peril(m)` returns 1 or 2 for a foe that is too strong for the hero, and the name of the foe then has another colour.
A body with more than one place, such as a head on the ground, sets `m.limbs=function(m,x,y)`. It returns the place and the radius of the closest part.
The content pack `more/alvey.lua` holds the Elf Isle and its town Lindenhall. Its folder has the rules, the scene and the texts.
Another pack can use the same fields for a land or a town of its own. The world script writes these fields into the rows of `places.lua`:

- `veil` in the row of a region or a town names a flag of the hero. Mist hides the place on both maps until the hero has the flag. Then call `U.unveil()`.
- `calm=true` in the row of a region keeps the creatures of the night away from it.
- `locked` in the row of an arch names a flag of the hero, and the arch knows him only after that. `hidden=true` leaves the arch out of the list until then.
- `skin` in the row of a building means that the pack draws the closed house itself.

The content pack `more/elves.lua` holds the people of Lindenhall, their favour, their jobs and the Book of Names. Its parts are in the folder `more/elves`.
Other packs can use these points:

- `hero.rep` holds the favour of each people. A row in `G.reps` gives a people its levels, and `G.rep(key)`, `G.addRep(key,n,why)`, `G.raiseRep(key,least)` and `G.repLevel(key)` read and change it. The moment `rep` comes after each change.
- `word` in a row of `G.reps` replaces the word `favour` in the text above the hero. The Ashkai have the word `trust`.
- A table in `X.names` adds a page to the Book of Names. The comment at the top of `more/elves/names.lua` lists the fields of a row.
- `G.knowsName(id)` tells if the hero knows the name of a creature, and `G.learnName(id,name)` teaches it.
- `drinks=true` in the row of a creature sends it to a jar of strong wine. `beans=true` makes it run from red beans.
- `G.on('fell',function(thing,x,y) end)` runs when the hero fells a tree.
- The property `leafy` of a cloak hides the hero between trees, and `mute` makes the blow of a weapon silent. `G.wooded()` is true between trees.

This row in the function `data` of a pack adds a page about one creature:

```lua
X.names=X.names or {}
X.names[#X.names+1]={id='hills',name='Tales of the Hills',rows={
  {id='old_tusk',name='Old Tusk',look='war_boar',text='It broke a tusk on a gate, and it still looks for the gate.',
    sign='A furrow in the turf',against='A rock behind you.'}}}
```

The content pack `more/plains.lua` holds the herd, the animals of the steppe and Medusa. Its parts are in the folder `more/plains`. Other packs can use these points:

- `G.rep 'herd'` is the favour of the herd, and `require('more.plains').herd.feud()` is true during a feud.
- `bright=true` in the row of a shield throws the gaze of Medusa back. `stare` holds the seconds that a block turns a foe to stone.
- `gallop` in the row of a weapon adds a part to its blows from the saddle, in percent.
- `require('more.plains').medusa.looks(m,h)` tells if the gaze of `m` reaches the hero `h`.

The content pack `more/reedfolk.lua` holds the Ashkai of the Drum Isle, their trust and the animals of the Lantern Mire. Its parts are in the folder `more/reedfolk`.
Other packs can use these points:

- `C.offer(label,run)` in `more/reedfolk/core.lua` makes a row for button A. A function in `C.offers` puts the row near the hero, and the row makes no new table in a frame.
- `C.useThing(use,run,label)` gives a thing with the field `use` its action.
- `h.meek` above zero means that nobody attacks the hero. The race with lizards sets it, and the end of the race clears it.
- The field `quarry=true` marks a beast of the daily hunt.
- `B.sinks(e,dt)` in `more/reedfolk/beasts.lua` lets a figure of `ridge_lizard` wade. It sets `e.extra` from 0 to 1 for the depth of the water.
- `Q.pace` in `more/reedfolk/games.lua` is the speed of the first rival in the race, in tiles for each second.
- The seconds of the peace sign are `WAIT`, `FLY`, `HALT` and `GRACE` at the top of `more/reedfolk/trust.lua`.

The content pack `more/longhunt.lua` holds the rare creatures, three great foes, the thunder ox, the dragon of the hero, the trophies and the daily hunt. Its parts are in the folder `more/longhunt`.
Other packs can use these points:

- A new creature gets its row in the Book of Deeds by itself, from its place on the map. A row in `X.names` puts it on the page `Old Tales`.
- `V.rewards` in `more/longhunt/ledger.lua` holds the gift of a full page: `title`, `dye` or `banner`. The key is the `id` of the page.
- A row in `V.list` of `more/longhunt/trophies.lua` adds a head, a statue or a banner. Its picture is the sprite `lh_` with the name of the row.
- `hero.longhunt.kills[id]` counts the victories over each creature.
- A page of `X.book` can draw itself with `draw(w,list,x,y,width,height)`. `press(b,w,p)` takes its buttons, and `sum(p)` gives the number at its top.
- The field `item` of a row in the Book shows the icon with the dye or the metal of this item.

To find new places for the rare creatures and the arenas, run `luajit scripts/make-thornkeep-world.lua`. The script `scripts/thornkeep/longhunt/world.lua` holds the rules for the places.

These lists take the look and the light of a land:

- `D.tints` holds the colour of a new ground on the maps. `D.raised` holds the height of a floor above its corners.
- `S.tones` holds the light of a land: red, green and blue for the day, and then for the night.
- `S.falls` holds the functions that draw what falls from the sky. The field `fall` of a kind of weather names one, and `sign` names an older sign for it.
- `stir` in the row of a thing names a function in `R.stirs` that moves the thing. `bend` is its bend in the wind, and `shadow` is its kind of shadow.
- With little time, a frame can keep the light map of the last one. `scene.hold` is true then, and `draw.lamp` does nothing.
  A listener that only collects lamps returns at once when `scene.hold` is true.
- `draw.orb` gives a small entry with only the fields of a ball. Other fields of an entry have no effect on it.
- The calm ground lies in a mesh that stays on the graphics chip. A tile is calm when it never covers anything behind it.
  So a change of the ground must go through `World.set` or `World.refresh`, and then the mesh fills again.
- `scene.glows` holds functions that draw lights with `R.sprite` and `R.rect`. The night does not dim these lights. The list is empty at the start of each frame, and all packs together have 600 quads.

`X.roles` gives the work of an old role to a new one. With this line, the smith of the elves has the shop of a smith:

```lua
X.roles.elf_smith='smith'
```

`G.fighters` lists the roles that fight. `G.lookUp` lets the camera look up from the hero, and its unit is one pixel.

The rules test runs its parts at the same time: `base`, `limits` and one part for each content pack.
To run one part, add its name, as in `luajit scripts/test-thornkeep.lua giants`.

`data.lua` holds the items, recipes, spells and creatures. `game.lua` holds combat and creature behaviour. `deeds.lua` holds gathering, crafts, trade, jobs, houses and saves.

`riding.lua` holds the steeds, the call, the saddle and the gallop. `taming.lua` holds the kneel and the places of the pets. The comment at the top of each file lists its functions.
`book.lua` draws the Book of Deeds. A content pack adds a page or a row to the list `X.book`.

The content pack `more/wings.lua` holds the flight. The comment at its top lists the parts in the folder `more/wings`, the functions and the moments.
A mount flies when its row in `X.mounts` has the table `fly` and `air=true`:

```lua
{id='storm_drake',name='Storm Drake',speed=1.6,air=true,fly={speed=12,burst=18,glide=4,turn=3.3,cost=14,claws=1}}
```

- `speed`, `burst` and `glide` are tiles in one second. `turn` is in radians in one second, and `cost` is the stamina of a burst.
- `strike(hero,wings)` in this table gives button A a blow of its own, such as a breath of fire.
- The body needs the movements `takeoff` and `land`. It can have `dive` and `claw`.
- `hero.wings` is the state of a flight, and `hero.air` is the height above the ground in pixels. Both are nil on the ground.
- `G.aloft(body)` is true above 20 pixels. Then no blade, no charge and no mark on the ground reaches the body.
- `G.mark(form,x,y,{sky=true})` makes a mark in the sky. It shows on top of trees and roofs, and it reaches only what flies.
- `skyward=true` in the row of a creature says that it can fight a hero in the air.
- `air.skies[region]=function(hero) return open,text end` closes the sky of a land. The text tells the reason.

The scenes `flight` and `dragonflight` of the frame meter fly over the Elder Weald and over Cloudstair. The scenes `dragons` and `dragonfoot` show Eldorm from the air and Vetra on foot.
A rider on a steed that flies can have 372 shapes. All other riders have at most 340.
The field `m.face` of a look counts the shapes of a face above seven. These shapes cover one to six pixels each, so the limits do not count them.
The test of the flight uses the same luck in each run. To play it with other luck, run `WINGS_SEED=7 luajit scripts/test-thornkeep.lua wings`.

The blows that a creature shows first are its deeds. They stand in `data.lua`, one line for each deed.

- `blows.lua` holds the deeds and the end of a mark. A comment there explains each field of a deed.
- `marks.lua` holds the kinds and the forms of the marks. The rule for the damage and the picture use the same numbers. Over a gorge in a cave, a mark has no picture.
- `markart.lua` holds the pixel shader for the marks and the places on `marks.png`.
- `markmap.lua` draws the marks into a small picture of the view, and the scene shows it on the ground. On a Linux device with an ARM64 processor, this picture has one pixel for each pixel of the ground. The light map lies in the same picture. `lamps.lua` draws all lamps of it with one mesh.

To add a deed to a creature, add a table to its line `deeds` in `data.lua`. Then run `scripts/test-thornkeep.lua`.
The test checks that a hero who reacts after a quarter of a second can leave the mark by foot.

`ship.lua` holds the rules of the large ships, and `fleet.lua` draws them. The pack `more/ship.lua` holds their shapes, sounds and deeds, such as the wheel, the chest and the bed.
A content pack launches a ship with the names of its crew:

```lua
local Ship=require 'ship'
local pirate=Ship.new('pirate',396,470,{name='Black Thorn',crew={'bandit','bandit','bandit'}})
Ship.course(pirate,'patrol')
G.on('ship_sunk',function(ship,source) if ship==pirate then G.say('The sea is quiet again.') end end)
```

The kinds are `cutter`, `brig`, `pirate`, `trader`, `royal`, `ghost` and `own`. The comment at the top of `ship.lua` lists the options, the functions and the moments.
`crew` and `Ship.hire` accept the name of a creature, the plain data of a person or the result of `G.person`. One of the crew stands at the wheel, and the people speak the lines of `X.talk.sailor`. The field `talk` in the data of a person names other lines.
People in the crew of a foe are enemies of the hero. `Ship.take` gives a ship to the hero, and its living crew joins the hero too.
`keep=true` puts the ship of a pack into the save with its crew, its goods and its plan. The option `style` gives a ship the look of another kind. A new row in `styles` of `more/ship.lua` makes a new look.

The field `k` is the size of a ship. A cutter with `k=.72` has the same deck as a large ship, and each unit of its deck is .72 tiles long. Use `Ship.world` and `Ship.localOf` for a place on a deck.

At the wheel, the pad steers and L1 and R1 fire the cannons of one side. While the player holds X, the crew fires the side that shows to a foe. L2 and R2 choose the shot. A moors the ship near a shore and throws the hooks beside a foe.
`Ship.shots` holds the kinds of shot: `iron` breaks the hull, `chain` tears the sails, `grape` hits the crew and `fire` burns. `ship.rig` is the state of the sails from 1 to 0. Below `Ship.BROKEN` a ship is slow, and hooks hold it.
The balls hit ships, hostile creatures in the sea and foes on the shore.

A pack can also change how the game draws and steers. Each of these fields of `G` holds one function or one place, so a second pack must call the function that it replaces.

- `G.carry(e)` returns true when the pack draws the figure `e` as a part of something larger.
- `G.button(name,hero)` returns true when a button has another meaning, for example at the wheel.
- `G.eye` is a place with `x`, `y` and `z` that the camera follows in place of the hero.

The content pack `more/captain.lua` holds the pirates of Pearl Cay: the raid on Gullhaven, the hideout Marrow Cove, Red Orla Marr, the ship Black Gull with its crew, and the treasure of the islets.
The tables at its top hold all places. `scripts/thornkeep/captain.lua` builds the land from the same tables, so change a place there and then run `scripts/make-thornkeep-world.lua`.
A raid starts when the hero is near the harbour, at most one time in 3 days of the realm. After the victory over Red Orla Marr, 8 days pass between two raids. To see one at once, call `P.raid` beside the pier:

```lua
local Pirates=require 'more.captain'
Pirates.raid()                       -- The Salt Wolf comes to the pier of Gullhaven, and two boats row to the shore.
Pirates.letter()                     -- The letter of the bosun with the first part of the map.
Pirates.chart()                      -- A chart to one of the 8 places that only pirates know.
Pirates.masked()                     -- True when the hero wears a tricorn and a red sash, and no pirate knows better.
Pirates.salvage()                    -- Raise the sunk Black Gull of the hero with her name, her sail and her crew.
```

A Black Gull that sinks is not lost. The flag `captain_sunk` stays in the save, and the shipwright of Gullhaven raises the ship for 600 gold.
When the hero sinks her before the duel, Red Orla Marr swims ashore. The ship is back at her pier after 2 days.

The content pack `more/sails.lua` holds Black Sails: the patrols on the sea ways, trade, contracts, the named ships, the kraken, the black head of the sea and the wreck of the Drowned Queen.
Its parts are in the folder `more/sails`, and `scripts/thornkeep/sails` holds the art, the land and the test. To see one part at once, stand on the deck of your ship and call its function:

```lua
local Sails=require 'more.sails'
local Way,Deep,Wares=Sails.part 'seaways',Sails.part 'deep',Sails.part 'wares'
local ship=G.hero.ship
Way.raise(Way.patrol.widow,ship.x+12,ship.y,math.pi)   -- The Red Widow comes 12 tiles east of the ship.
Way.call()                                             -- The Pale Lantern comes in fog.
Deep.omen(ship)                                        -- The water turns dark, and the kraken comes after 9 seconds.
Deep.still(ship)                                       -- The sea is silent for 3 seconds, and the black head rises.
Wares.stow(ship,'silk',4)                              -- Put 4 loads of silk into the hold.
```

Other packs can use these points:

- `Sails.empty=true` keeps the sea free of patrols, escorts and monsters. The rules test sets it for the parts of other packs.
- `Way.patrols` lists the ships on the ways. A new row with `id`, `kind`, `at`, `pace` and `first` adds a patrol. `at` holds places in deep water.
- `N.news` in `more/sails/words.lua` lists what the harbour masters tell. A row can teach the true name of a creature.
- `Ship.keeps` lists tables with the functions `save(ship,row)` and `load(ship,row)`. With them, a pack adds its own values to a ship in the save.
- `Wares.ALONE` is the distance that the crew sails alone with loads on board. From a greater distance, `hail` opens the window `sails_hail`. The field `empty` of the offer skips this window.
- `Wares.giveUp(contract)` ends a contract. The hero loses 6 honour, and a trader without an escort sails away.
- `G.hush` is a time of the game. Until then, the sounds of the air and the music are silent.
- `R.dark` is a table with `x`, `y`, `r`, `k` and `t`. The painter darkens the sea tiles in this circle.
- `gills=1` in the row of an item lets the hero breathe in the wreck while he wears it.

People and creatures have no sprites. The game draws each pose from shapes, so a movement has no fixed frames.

- `cast.lua` lists the figures and their colours.
- `models.lua` gives each kind of figure its shapes and joints.
- `faces.lua` holds the faces of people and the colours of their eyes. `hair.lua` holds the cuts and the beards. Put a new face or cut at the end of its list, because a save holds its number.
- `stress.lua` holds the extreme test with its acts, its numbers and its cards. `probe.lua` reads the load of the device from the files of Linux. A thread reads these files, so no frame waits for them.
- `order.lua` sorts the entries of a scene by their depth. `entry.lua` gives all temporary entries one layout, so the compiled code finds each field at the same place. A pack can use other fields too.
- `shapes.lua` holds the small shaders for plain limbs, balls and flat pieces. `stage.lua` holds the shader for all other shapes.
- `pen.lua` holds the sheet of letters. `Pen.open` starts it with a title, a text and a function that gets the name. The names of heroes and runes use it.
- `lobby.lua` holds the title screen with the list of the heroes, the screen of a new hero and the sheet of letters. `board.lua` draws the board of colours for this screen and for the weaver.
- `arms.lua` holds the shape of each weapon, shield and arrow. The figures, the shots, the dropped weapons and the icons use it. A content pack adds a shape with `kit.Arms.weapon` or `kit.Arms.shield` in its function `models(M,kit)`.
- `plates.lua` holds the shapes of the armour: the forms for the body, the head, the hands, the shins, the feet and a steed. The figures, the dropped armour and the icons use it.
- `motion.lua` turns the state of a creature into a pose.
- `M.gestures` in `models.lua` holds one function with key poses for each movement of a person. A pack wraps such a function in `models(M,kit)` for a person with gear of its own. `more/captain.lua` does this for `throw`, so a gunner aims and shoots, and nobody holds a stone.
- `stage.lua` draws the poses on the GPU. `sculpt.lua` draws them on the processor when the GPU has no instancing.
- When a frame has little free time, `stage.lua` gets the new pictures in one frame of two. `Stage.off` is true in the other frame. That frame draws the map of the marks and of the light, and the frame with the new pictures shows the last map again.
- `worker.lua` turns the poses into shapes on a second core of the processor.

The stage sends each pose to the worker and draws its shapes in the next frame. Until then, the figure keeps its last picture.
The hero gets the picture of his pose in the same frame. A figure that comes into view gets its first picture at once.
In a large crowd with little free time, a pose rests for one frame while the worker draws the last one. The place of each figure never rests.
When the worker is late, the game takes the work back. When the worker stops, or when the computer has no threads, the game does all the work itself.
Only `love.load` starts the worker. The rules test and the art scripts trace each figure at once.

The worker loads the same content packs and records each look from the same options, so a pack needs no code for it.
A new body plan must follow these rules:

- The shapes follow from the look, the angle and the pose alone. A plan does not read the state of the game, and it sets each node that it uses.
- A plan can keep a state in a field of the pose, such as the last movement of a body that dies. A state is a number, a string or a boolean. The worker sends it back, so the next picture knows it. A state in the look or in a local variable does not reach the other core.
- A plan does not keep a state in a field that `motion.lua` writes. `M.writes` in this file has the names. A new field of `motion.lua` needs its name there.
- The options and the pose hold only numbers, strings, booleans, lists of numbers and tables of these. A function in the options must stand in `cast.lua` or in the cast of a pack. The game traces a figure with other values itself.
- `M.own` in `models.lua` names the fields that `M.trace` sets before each picture. They do not go to the worker, and they do not come back. A table that `M.trace` puts into the pose must stand there.
- A figure that must not be one frame late, such as a part of a long body, calls `Stage.show(q,'soon')`.

This test draws each figure one time only in the worker and one time only in the game, and it compares the pictures:

```sh
luajit scripts/test-thornkeep.lua worker
```

A mount is an animal of the plan `beast` in the list `mounts` of `cast.lua`. The content pack `more/mounts.lua` holds the wolf, the boar, the nightmare, the white bear, the great wolf, the great stag and the unicorn.

- `saddle` is the colour of the leather. It adds the saddle, the girth, the stirrups and the reins with 12 shapes. `cloth` and `trim` are the colours of the blanket and of its edge.
- `iron` adds iron plates in this colour, and `fire` holds the three colours of the flames of a nightmare.
- `barding` is an armour from `plates.lua`. The coat leaves out the shapes that the plates cover.
- The game finds the place of the legs on each back. A new mount needs no numbers for its rider.

A rider knows the movements `mount` and `dismount`, and a person on foot knows `thrown`. Give them 0.45, 0.35 and 0.9 seconds.
`goal={forward,left}` of the rider names the place on the ground where `dismount` ends, in tiles. Without it, the rider gets off on the side that the player sees.
To see a hero on a mount without the game, run the sheet tool:

```sh
luajit scripts/make-figure-sheet.lua out/rider.png hero:robe+staff+mount.unicorn angles,gallop,mount@/.45
```

The content pack `more/sea.lua` holds the monsters that rise from the water: `kraken_arm`, `sea_horror`, `black_head`, `kraken_head` and `water_horse_head`.
Each arm of the kraken is a creature of its own. A row of `data.lua` uses such a body with its name in `look` and with `swim=true`.
`G.sea` moves these bodies. A body can hide, rise, warn, strike, hold and sink, and each of these functions has a comment in the pack.

```lua
G.sea.hide(m)                        -- The body waits below the water, and nobody can hit it.
G.sea.rise(m,1.5,{ship=s})           -- It comes up in 1.5 seconds and holds the ship s.
G.sea.raise(m)                       -- A hand goes up and stays there, so the player sees the blow before it falls.
G.sea.strike(m,1.5,.7)               -- The hand falls on the deck after .7 seconds.
G.sea.sink(m)                        -- The body goes down, hides and forgets the ship.
```

Without `ship`, a blow meets the water. With it, the body knows the ship until it hides, also when the ship moves and turns.
Its hands hold the rail, its blows reach the deck, and the hull hides the parts behind it.
The body does not follow the ship, so the pack keeps it in reach. A good way from the middle line of the ship is 2.4 tiles for an arm,
3.7 tiles for the black head and 4.3 tiles for the kraken.

A new body plan can use the water too. A model with `s.m.wet=true` ends at the water.
`Rig.wave` draws a ring of foam, `Rig.pool` draws the dark water below it, and `s.tide` is their clock.
`Rig.wall` tells the painter where the side of a ship is. The ship then hides the part of a body behind it, and no foam lies on its hull.

The content pack `more/daemons.lua` holds the bodies of the daemons.
`fiends.lua` has `balewing`, `grimbrand` and `rime_fiend`. `gloomkin.lua` has `gloam_daemon`, `gloam_seer` and `gloamling`. `hound.lua` has `cinder_hound`.
A row of `data.lua` uses such a body with its name in `look`. `poses.lua` blends their key poses, and it moves their flames, smoke and mist.

The three bodies of shadow can hide in the ground. Only a dark place stays there.

```lua
G.act(m,'fade',1.1) m.hold='fade'    -- The body falls into the ground as smoke and stays there.
G.act(m,'rise',1.6) m.hold=nil       -- It comes out of the ground again.
```

The content pack `more/firstflame.lua` holds the court of the First Fire: `surtar`, `surtar_sword`, `surtar_chain`, `works_chain`, `bale_guard`,
`gloam_lord`, `ash_priest`, `captive`, `captive_woman` and `captive_elder`. Each file in `more/firstflame` lists the times of its movements
above its last functions. `e.extra` of Surtar is the number of broken plate levels, from 0 to 3, and 4 more while the sword is away.
The movements `reach`, `taut`, `lash` and `work` go to `e.goal`, which can be up to 12 tiles away. A movement and a hold read `e.goal` at their start only.

```lua
G.act(m,'throw',2,1)                  -- Surtar throws the sword. The blow is after one second.
m.extra=m.extra+4                     -- Do this at the blow. The hand is empty until the movement call.
G.act(m,'rise2',3,1.4) m.extra=1      -- The plates of the first level break at the blow.
```

`wings.lua` holds wings for each body that stands upright. A row of `cast.lua` with the plan `human` gets them from these options:

- `wings` is the colour of the skin or of the long feathers. A person without it has no wings.
- `wingKind` is `bat`, `torn`, `stone` or `feather`. The normal kind is `bat`.
- `wingSpan` is the size of the wings. The normal size is 1.
- `wingBone` is the colour of the bones or of the small feathers.

Such a person also has the movements `wing`, `takeoff`, `land`, `dive` and `shake`.
In a new body plan, `Wings.build` and `Wings.place` do the same work.

Two more tools help a new body plan:

- `s.m.lamps={{node,x,y,z,radius,{r,g,b}}}` lists the places that light the night. Without a colour, a lamp has the light of a fire.
  The function `move` sets their power in `s.fire`, and 0 is no light. With `act='snuff'` in this table, they burn in that movement only.
- `Rig.mist` draws a soft spot. Spots of one figure join into one cloud, such as the mist around the feet of the Rime Fiend.

When a creature with a `light` in `data.lua` dies, this light goes out during its fall.

The game has no audio files. A background thread writes each sound and each piece of music from numbers.

- `voices.lua` holds the voices in families, such as `wolf`. A voice has the parts `call`, `hurt`, `blow` and `fall`. The file also holds the sounds of feet, wings, burning blades and marks on the ground.
- `foley.lua` holds the everyday sounds: steps, blows, spells, crafts, doors and gear.
- `life.lua` chooses the quiet sounds around the hero, such as birds and crickets.
- `synth.lua` turns the numbers into sound. It explains the kinds of layers.
- `score.lua` holds the music as notes that you can read and change. Its head explains the fields of a piece.
- `instruments.lua` builds the lute, the harp, the fiddle, the horn and the other instruments.
- `band.lua` reads a piece and plays it.
- `soundthread.lua` is the program of the background thread.
- `audio.lua` plays the sounds and chooses the music.

A piece has a tune, a second voice, a bass, chords and sections. The thread sends it in parts of 93 ms, and the game puts these parts in a row behind each other. The row holds about one second, so a slow frame does not change the time of a note.
The music follows the place of the hero. The table `towns` in `score.lua` gives a town its own piece, and an inn has the piece `tavern`. A land, a cave or a lord of a pack has a piece in the file of that pack. When the hero comes to another land, the old piece fades and the new one starts after 2.5 seconds. A fight starts at once.
After a piece, the land is silent for the seconds in its field `rest`. After a fight, the piece of the land goes on at the section where it stopped.

The rules call a sound by its plain name, and the game chooses the version that fits:

- `step` and `hoof` follow the ground. The table `ground` in `foley.lua` has a row for each floor and terrain. The steps of a hero in mail or plate also clink.
- `equip` follows the piece that changed: cloth, leather, metal, a blade or wood.
- `Synth.foley.blow(m,o,d)` returns the sound of a blow on the creature `m`. It looks at the armour and the body of the creature, the element of the blow and the weapon.
- `Synth.foley.cast` holds the sound of a spell while the hero speaks. A bolt has the sound with the name of its picture, such as `bolt_fire`.

The field `takes` gives a sound more than one version, and no version plays twice in a row. The list `core` names the sounds that are always in the memory.
The thread builds each other sound when the game asks for it the first time. The sound then plays a few frames later.

The land around the hero has a quiet life. `life.lua` looks at the tiles up to 10 steps away, one row in each frame:

- Birds sing by day and most in the morning. A forest, a meadow, a fen, a sea and burnt land have different birds. They are silent in the rain and in a fight.
- Crickets and an owl sing at night. Frogs call from mud and small water.
- The sea has waves and gulls. A river and a fountain run, and each fire crackles. These sounds come from the side of their place.
- The guests of an inn talk and laugh, most in the evening. In a town, a smith works by day, a cock crows in the morning and a dog barks in the evening.

The table `loops` in `foley.lua` holds the long sounds. The thread builds a loop when the hero comes near its place, and the game releases it after 20 silent seconds.

The hero has the families `hero_low` and `hero_high` with the parts `blow`, `hurt`, `roll`, `fall` and `low`. `G.cry` plays them, at most one in one second. Only the fall does not wait.
Below the ground, each sound has an echo, a far wind blows, and drops of water fall in each cave without lava. OpenAL makes the echo in a thread of its own.
The piece `boss` starts when a lord or a boss sees the hero. In his last phase it is faster and two half tones higher, and the parts with `fierce=true` join. It slows down and fades after the fight.

The field `voice` of a creature in `data.lua` names its family. A larger body sounds lower, and the field `pitch` changes the voice of one creature.
A content pack adds families with its function `voices(specs,families)`. A family can use a sound of another family. A layer can use a row of overtones of `foley.lua` by its name, such as `modes='wood'`.
The game holds at most 3 MB of sounds, without the music. The thread keeps the recordings of the last pieces, at most 3.5 MB. When the packs bring more, the family that was not in use for the longest time makes room.
The thread builds that family again when such a creature appears.

The check script measures all sounds without a speaker and compares them with the limits for loudness, memory and time. It also tests the ground of the steps, the sound of a blow on each kind of body and the life around the hero.
With a folder and a name, it also writes WAV files and draws the wave and the spectrum of one family.

```sh
luajit scripts/check-thornkeep-sounds.lua
luajit scripts/check-thornkeep-sounds.lua out/sounds dragon
```

A second script reads the music. It finds a bar with a wrong length, a note that an instrument does not have, a note that does not belong to its chord, and two voices that move in octaves. It also plays each piece and measures its length, its loudness and its work.

```sh
luajit scripts/check-thornkeep-music.lua
luajit scripts/check-thornkeep-music.lua out/music town,vale
```

`sky.lua` holds the clock, the light and the weather. One day takes 16 minutes and one year has 48 days.
The sun is up for 16 hours in summer and for 10 hours in winter. The weather of a land comes from the list `lands`.
`render.lua` draws the rain, the mist and the small movements of fires, lamps, banners and trees. They follow the clock, so they need no state.

A row of `data.lua` can describe a great foe:

- `body` is its radius in tiles, up to 1.6. Such a foe looks for a way that is wide enough, pushes smaller creatures and breaks trees.
- `boss={days=3,title='...'}` gives it the bar, the place in the journal and the time of its return.
- `phases={.66,.33}` sets the limits of health at which `G.on('phase',fn)` calls a function. The bar shows them as gold marks.

The content pack `more/hoard.lua` holds The Gold Road below Copper Pass and Redgate Isle with The Hundred Lamps. Its parts are in the folder `more/hoard`.
Other packs can use these points:

- `dark=true` in the row of a creature tells the rules test that the creature fights at night only.
- `World.places.eight_valley` holds the corners, the middle, the gate and the 8 barrels of a closed valley. Its floor is flat and has 24 by 24 tiles.
- `require('more.hoard.core').valley(true)` opens the gate of this valley, and `valley(false)` closes it. A save does not keep this state.
- `C.sun(x,y)` in `core.lua` tells if the sun reaches a place, also below a hole in a roof. `C.light(x,y)` gives the light there from 0 to 1.
- `C.dazzle(x,y)` tells if a light blinds a dwarf there. Below the ground, only the sun and a light of the hero can do that.
- `G.wyrm.lie(m,true)` rolls a wyrm to its side, so its belly shows. `G.wyrm.lie(m,nil)` lets it stand up. Hold the wyrm in its place with `m.stun`.

The content pack `more/winterway.lua` holds The Winterway, a road with five levels between Copper Pass and Frostmark. Its parts are in the folder `more/winterway`.
Other packs can use these points:

- `clan='silk'` in the row of a creature gives it a people. Each people fights the creatures of every other clan, whatever the hero does.
- A creature with a clan and the side `calm` leaves the hero alone, and its marks do not hurt him. The side `foe` makes it an enemy of the hero too.
- The fighters of a clan stay on the whole level of a cave, because their war goes on away from the hero.
- At most three fighters of the war hunt the hero as a rule, and `W.PACK` in `more/winterway/war.lua` holds this number. A fighter that he hit stays on him. The others fight each other at a distance from him.
- A blow of the hero does not land on a neutral fighter while an enemy is within 6 tiles. In a quiet place, the first blow is a warning and the second one counts.
- The murder of a friend makes his people an enemy until the second sunrise. This also counts after the peace and for a hero who carries the first egg.
- `hero.rep` holds the favour of each people, with one key for each. The Winterway uses `rep.silk` and `rep.coil`.
- `require('more.winterway.core').mood('silk')` returns `war`, `truce`, `friend` or `peace`. The moment `winterway` comes after each change.
- `World.places.winterway` holds the levels, the doors, the bridge, the nest, the copper rods and the two camps in tiles of the map.
- `sleep={pose='kneel',part=1,text='...'}` in the row of a creature lets it sleep until the hero comes close. `more/giants.lua` holds this rule.
- `lace=40` in the row of a bow gives each arrow a chance of 40 percent to slow its target.
- The item `ember_2` is the second of the three embers of The First Fire.

The content pack `more/norse.lua` holds the old tales of the north: the draugr, the night dwarfs of Copper Pass, the rime giant, the troll with three heads
and the water horse. Its parts are in the folder `more/norse`. Other packs can use these points:

- `G.learnName(id,name)` saves a name that the hero learned. `G.knowsName(id)` tells if he knows it. The pack elves has the same functions, and its flag is `elves_name_` with the id.
- `troll=true` in the row of a creature makes it hold its ears at the sound of a bell. `require('more.norse.troll').ring(x,y)` rings one.
- `X.names` holds the pages of the Book of Names. A page has the form of a page of `X.book`. Its rows also have `sign` and `against`.
- `on='norse_pass1'` in the row of a spawn sets the number of the pass. A troll of that pass who fights until dawn leaves his stone there.
- The troll forgets the time after 20 seconds of fight, or when he lost a tenth of his health. Before that, he goes home at dawn.
- `wet=true` in the options of a mount ends the picture of the mount and its rider at the water. `h.extra` from 1 to 3 pulls the water horse and its rider below it.

The content pack `more/firstfire.lua` holds The First Fire, six levels below The Ember Stair. Its parts are in the folder `more/firstfire`, and `scripts/thornkeep/firstfire` builds the map, the things and the rules test.
Other packs can use these points:

- The stair opens with the items `ember_1`, `ember_2` and `ember_3` after the fall of the Hollow King. A save from after the old end can start the part.
- All flags of the part start with `firstfire_` in `hero.flags`. `firstfire_won` means that Surtar fell, and `firstfire_feast` holds the last day of the feast.
- `G.on('ff_level',fn)` calls a function when the hero enters a level of the cave. `fn` gets the number of the level.
- A platform, a stone in the lava, a ferry and a span of light are floats. `require('more.firstfire.core')` moves them, and each body on a float moves with it.
- Three wheels start platforms: two in The Chain Works, and one in The Hall of Wings for the way to the steed. `firstfire_wheel1` to `firstfire_wheel3` hold them.
- The field `stir` in the row of a thing names a function in `render.stirs`. It draws the moving part of the thing.
- The row `gryphon_ash` of `X.mounts` has the field `hall=true`. This steed flies in The Hall of Wings and The Hearth only.
- `hero.deep` holds the height of a rider above the gorge in pixels. The lamp and the blade of the hero shine from that height.
- The field `needs` in the row of a cave in `places.lua` names the flag of the hero that opens its door.
- `World.places.firstfire` holds the levels, the wheels, the winches, the ballistas, the pillars and the way up in tiles of the map.
- `N.friends` in `more/firstfire/dawn.lua` lists the guests of the feast in Rowanmere. At most `N.most` guests come. A row with `act` is a dancer or a musician.
- The trial scene `surtar` shows the third phase of the last fight with all effects.

The content pack `more/root.lua` holds The Hollow Root, Nidhogg, the hydra and the serpent with eight heads. Its parts are in the folder `more/root`.
Other packs can use these points:

- `require('more.root').rules` holds the parts: `cellar`, `nidhogg`, `after`, `hydra`, `serpent` and `gear`.
- `G.bloom` is a number from 0 to 1. It puts flowers on the crown of the great linden.
- The flags `root_nid`, `root_hydra` and `root_eight` of the hero tell which of the three is beaten.
- `D.wet` lists the grounds that carry a boat. The field `hull` of a boat in `G.boats` names its picture.
- `e.root` holds the feet of a body, and `e.bind` shows with what. It is a number of the list `shapes.bind` in `main.lua` or the name of a sprite.
- `def.harm(m,amount,source,o)` can return a place after the amount: `return amount,x,y`. The blood and the number then show there.
- `m.secret=true` hides the bar of a boss, for example while it sleeps as a hill.
- `G.necks.place(m,i)` is the place in front of a head on the ground, and `G.necks.bed(m,i)` is the place of this head.
- `G.cold(x,y)` tells if the air is cold. The breath of a wolf shows only there.
- The plan `larva` draws a grub with seven rings.

A save has a version, and the game reads the versions 1 and 2. An item, a creature or a spell that the game does not know goes away with a line. The rest of the save stays.

The field `form` in the row of an armour names its form in `plates.lua`. The colour of the piece is its metal, unless the form has colours of its own.
A pack adds a form with `P.form` in its function for the models. The draw function gets a pen with the shapes, the nodes and the colours of the piece:

```lua
require'plates'.form('hands','elk',function(p)
  p.pair(function(y,i) p.on(p.FORE+i) p.bar(2,0,0,5.6,0,0,2.3,1.6) p.on(p.HAND+i) p.ball(p.s,0,0,0,2,p.u) end)
end,{c=0x9a6438})
```

A body, a helm, gauntlets and greaves with the same name are a full set. The option `aura` of the body gives the set something that moves, such as `aura='frost'`.
To see each form on the hero and on a steed without the game, run the sheet tool. The comment at its top explains the names and the rows:

```sh
luajit scripts/make-figure-sheet.lua out/rime.png hero:set.rime+runeblade,hero:set.rime+steed.rime+mount.horse angles,walk,blow,roll
```

The content pack `more/arsenal.lua` holds weapons and shields with their recipes, shops and finds. A property is a key in the row of an item, such as `bleed=3`.
`X.traits` in `data.lua` holds its line of text. The section `Properties of weapons and shields` in `game.lua` holds its rule.
To add a weapon, add a row to the pack. Then run `scripts/test-thornkeep.lua`. The test checks its blow, its price and its recipe.

The content pack `more/armoury.lua` holds the armour for the hands, the legs and the feet. It also holds the sets, the armour of a steed and the deep metals.
`data.lua` has a list for each part of the rules, and a pack adds rows to these lists:

- `X.slots` holds the places for gear. The numbers of the hero, the wear, the repair, the saves and the Worn tab read it.
- `X.powers` holds the properties that count from each worn piece. A value of the kind `sum` adds up. A value of the kind `part` takes a percentage away. `hero.worn` holds the result.
- `X.proofs` names the property that lowers a kind of damage, such as `fire='fireproof'`.
- `X.sets` holds the sets. The row of a set lists its pieces, and its fields `[2]` and `[4]` hold the properties for that many worn pieces. `hero.sets` counts the worn pieces. With `show='frost'`, a mark of frost rises around the hero when he wears the last piece.
- `X.gifts` holds the gifts of the Warden and the number of seals for each one.
- `X.metals` holds the metals. The forge shows a metal with `rare=true` after the hero has held its ore or its ingot.

This row in the function `data` of a pack adds a set of two pieces that stops 30 percent of the cold:

```lua
X.sets[#X.sets+1]={id='elk',name='Elk',pieces={'elk_helm','elk_plate'},[2]={frostproof=30}}
```

`G.on` tells a pack about the gear: `gear(slot,item)` after a change, `hit(source,amount,o)` after a blow on the hero, and `strike(target,amount,o)` after a blow of his weapon.

The content pack `more/silk.lua` holds The Silk Deeps, a cave with four levels, and its rules. It uses these fields and moments, and each other pack can use them too:

- `web=true` in the row of a thing makes it a web. `fire=function(tx,ty,source)` runs when a fire reaches the thing.
- `far` in the row of a thing is the distance at which the action button finds it.
- `moves='brazier'` in the row of a thing gives it the small movement of another thing.
- `D.wall(name,window,light,v,cave)` makes a wall with `v` pictures. The place in the map chooses the picture. With `cave=true`, the wall has no door.
- `secret='silk_door'` in the row of a cave hides its name until the hero has the flag `silk_door`.
- `on='silk_weaver'` in the row of a person or of a place of creatures shows it only while `G.gates.silk_weaver()` is true.
- `m.under=true` puts a creature out of reach and out of sight, such as a spider on the roof.
- `M.roles.silk_weaver=function(m)` runs when the hero talks to a person with this role.
- `G.on('swing',fn)`, `G.on('shoot',fn)` and `G.on('fire',fn)` tell of a blow, an arrow and the end of a fire.
- `views` in the table `silk` of the cave holds places with a view. The camera moves up or down while the hero stands there.

The content pack `more/weaver.lua` holds 24 clothes, 4 sets of cloth, the pots of dye, the weavers, the loom and the two outfits. Its parts are in the folder `more/weaver`.
An item with the field `dye` has a colour, and `guise` names the item that it looks like. `suit` is 1, 2 or 3 and tells to which outfits the item belongs. A save keeps the three fields.
Other packs can use these lists, fields and moments:

- `sewn=true` in the row of an item makes it cloth. The loom shows it below Clothes, Hats or Cloaks, and a weaver can sell it with a colour.
- `X.helps` names the property of the clothes that helps a skill, such as `X.helps.locks='picks'`. `M.points(skill)` returns the skill with this help.
- `X.family[id]` returns the row of a family of dyes, and `X.potOf[dye]` returns the item that holds a dye.
- `pages={'Dye','Look'}` in the row of a shop adds pages after Buy, Sell and Train. `U.pages.Dye` holds `rows(w)`, `act(row,button,w,mob)`, `hints` and `empty`.
- `dye='madder'` in a job of the kind `bring` asks for a colour of this family. `M.gathered(job)` counts the goods that fit.
- `from='Flax'` in a recipe names its main part in the list, when two recipes make the same item.
- `G.copy(item,n)` returns a new item with the same metal, marks, dye and form. Use it when a trader takes or gives one piece of a stack.
- `G.on('treasure',fn)` gets the items of a chest that the hero digs up, and `G.on('stock',fn)` gets the role and the new stock of a shop. Both can add to the list.
- `U.dressing(button,window)` gets the buttons `l2` and `r2` of the Worn tab.
- `no=function()` in the window `say` runs when the player answers a question with No.

This row in the function `data` of a pack adds a shirt with a use, and the loom makes it:

```lua
kit.armour('smock','Smock','tunic','body',40,2,2,{form='tunic',sewn=true,craft=2})
kit.make('smock',1,'weave','carpentry',10,{{'fabric',3}})
```

The property `hide` makes a hero who sneaks harder to see. It also raises the limit of this rule by up to 9 percent, so it helps a hero with 100 points in Stealth.
A rare dye comes from a creature that returns, because its fourth try must be possible. The field `of` in the list `rare` names this creature.

The picture beside the bars shows the painted portrait only for a hero in mail or plate. A plain dye colours it. All other clothes show the live figure.

The content packs `more/wyrm.lua` and `more/wyrms.lua` hold the wyrms. The first pack has the long body, and the second one has the four wyrms, The Wyrm Stair and Wyrmscale.
A wyrm has 17 links, and each link is solid. A blow, an arrow, a spell and a mark hit the link that is closest. A pack leads a wyrm with these functions of `G.wyrm`:

- `near(m,x,y)` returns the closest link, its distance, its place and its radius.
- `ring(m,x,y,r,o)` leads the wyrm onto a circle. A second call with another radius makes the ring smaller or larger.
- `dig(m,x,y,o)` sends the wyrm below the ground to a place, and `burst(m,x,y,o)` brings it up again. `bury(m)` puts it below the ground at once.
- `free(m)` ends a ring or a pose.

`o.link` in the call of `G.hurt` names the link that a blow hit. The body gives way to a hero who stands in a mark of the same wyrm, so no body holds him there.
The body of a wyrm sets the fields `wedged` and `passes` of the hero and of each creature that it presses. A pack must not use these two names for its own values.
`D.soils` names the ground that a wyrm throws up from a floor, such as `D.soils.blackice='snow'`.
`breath=true` in a blow lets the property `breathproof` lower its damage. Each deed with a `mouth` has this field.
`places.wyrms` holds the places of the cave and the nine beds of the land. A bed has a trail, and `L.bed(id)` in `more/wyrms/lair.lua` returns the bed of a wyrm for this day.

The content pack `more/greek.lua` holds the sown men, the cyclops, the minotaur and the headless dancer. Its places are The Sunken Court with three levels, The Shepherd's Hollow, The Rock of the Harpies, The Camp of One Eye and The Drum Ring.
Other packs can use these fields and functions:

- `nomap='A text'` in the row of a cave level turns off both maps there. The window of the map shows the text. `World.nomap(x,y)` returns it. The world script writes the field into `places.dungeons[n].levels[l]`.
- `q.thrown` in a mark with `cast='rock'` is a list of 8 pictures. They replace the usual rock in the air. The function `start` of a deed can set it.
- `drinks=36` in the row of a creature is the time in seconds that a jar of strong wine lets it sleep. The value `true` gives a normal time. A pack that sets `update` after the pack `greek` calls `G.thirst(m,dt)` there. It returns true while the wine leads the creature. The ogre, the ettin and the troll have this field.
- `G.noise(x,y,r,kind)` tells that a place made a sound. `r` is how far it carries in tiles. The hero makes such a sound with each step, but not while he sneaks.
- `G.listen(m,since)` returns the last sound that a creature could hear after a time: `x`, `y`, the time and the kind.
- `G.on('stone',fn)` tells where a stone from the hand of the hero falls. Set `s.used=true` in the third value to keep the stone from doing damage.
- `X.names` holds the pages of the Book of Names. A row has `id`, `name`, `look`, `text`, `sign`, `against`, `source` and the function `have`.

```lua
X.creatures.my_giant.drinks=20
```

The map keeps a thing in two bytes. The game can have at most 1023 things, and `D.MOST` in `defs.lua` sets this limit. A table with a row for each thing has the size `D.MOST`.

The art script packs all sprites into `atlas.png`, which is 4096 pixels wide and can have at most 4096 rows. Each row costs 16 KB of memory on the GPU.
A floor or a wall of a pack can ask for fine pixels with the density 2. Such a floor needs 4 times the room.

On ARM64, LÖVE 11 turns the JIT compiler off. `conf.lua` turns it on again.
`main.lua` collects garbage and prepares new figures in the time that a frame leaves free.
The title screen ends the pass of the garbage collector after its other work, so a fight does not start with an old pass.
On Wayland, `love.run` starts each frame a fixed time before the display takes the picture. This keeps the time between a press and its picture short.
On a Linux device with an ARM64 processor, one finished picture waits in reserve, so a single long frame does not show. A press then shows one frame later. `pulse.lua` works out which refresh takes each picture.

A raid with 32 creatures needs about 0.7 ms for the rules of one frame on a laptop. These rules keep it there:

- `crowd.lua` holds the place and the size of each body in arrays. To find the bodies near a place, a new rule adds a function there.
  A loop over `G.mobs` for each creature is slow.
- Each creature starts as a copy of one table. A field that many creatures use goes into `C.fields`, and a field of a row in `X.creatures` goes into `C.traits`.
- `ways.lua` finds the way to the hero.
- `warm.lua` plays short fights without a picture on the title screen, so that the compiler knows the rules before the first real fight.
  In each third step, it also builds and draws the scene without a picture on the display, so that the compiler knows the drawing of a crowd.
  A new way to fight can get a creature in `W.parts`. The trial fight leaves no body, no sound and no change of the map.
- `G.tell` gives at most 5 values to its listeners.
- `math.random` belongs to the rules. A sound takes its random numbers from `love.math.random`, because real time decides when it plays.
- A piece that a blow knocks loose is a block of numbers. `p.form` is 0 for a plain particle, `p.down` is 1 for a piece on the ground, and `p.slim` is 0 for a normal leaf.
- The code of one frame makes no table, no string and no function. The rules test measures this in the part `pace`.

Trial scenes measure the speed of the game. Each run of a scene shows the same frames, so you can compare two versions of the game.

```sh
./scripts/measure-thornkeep.sh town raid                 # On this computer, without a window
./scripts/measure-thornkeep.sh romakase@romakase.local   # All scenes on a device
```

The script prints the frame times, the late frames, the work of each part of the game, the longest time of the rules, the load of a frame and the broken limits.
When other programs use more than 10 percent of the processor, the script says that the times do not count. Measure again when the computer is quiet.
On a device, it copies the game to a new folder in `/tmp` and uses a save folder of its own. It does not change the installed game or the saves.
To compare with an older run, set `AGAINST` to its folder. A low clock of the processor makes all times longer.
The script names the scenes that do not compare for this reason. `./scripts/measure-thornkeep.sh --help` shows all settings.

`trial.lua` holds the scenes. A content pack adds a scene with a function `trial(T)`. Normal play never loads this file.

The rules test also checks the limits for the speed: the shapes and the picture of each figure in each movement, and the quads of one frame.
`scripts/thornkeep/limits.lua` holds these limits. It also lists the figures that are above them, so that these figures cannot grow.
The test of a content pack can set a limit for its own figures in `kit.limits`.
A function in `kit.dense` adds what the pack shows at once in a fight, so that the test counts these quads too.
