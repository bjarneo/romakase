-- Terrain, floors and things. The world script and the game share these tables.
local D={}
D.W,D.H=768,1024         -- The land fills the first 512 rows. The columns from 512 on are sea until a pack raises land there.
D.LAND=512               -- The rows below the land hold cave levels, 12 in a row and 8 rows.
D.SLOT=64                -- The side of the square place of one cave level.
D.HEIGHT=2               -- One height step is 2 pixels.
D.RIM=24                 -- The height of the ground around a gorge in a cave. The corners of the gorge have the height 0.
-- Terrain sits on tile corners. Later rows cover earlier rows at a border.
D.terrain={'water','murk','lava','ice','cobble','dirt','sand','mud','rock','ash','blight','dry','grass','forest','snow'}
-- Floors fill whole tiles.
D.floors={'planks','flag','carpet','marble','dungeon','cave','crypt','frost','basalt','dock','field','mire','lavapool','waterpool','keep'}
D.wet={water=true,murk=true,lava=true}
-- A deck is a floor above the ground, on posts or on ropes. The layer deck of the map holds the heights of its corners, and the ground
-- below keeps its own. A row names the picture of its near sides in face and of its rails in rail. open=true shows the ground below it.
D.decks={}
-- A steep tile of these grounds shows layers of rock from the picture cliff_<name>. top is the height at the upper edge of the picture,
-- and least is the smallest drop of such a tile. lip is the colour of the plants that hang over its edge.
D.cliffs={}
D.tints={}               -- The colour of a new ground on the maps: red, green and blue.
D.things={}
local function T(name,o)
  o=o or {}
  o.name,o.id=name,#D.things+1
  D.things[o.id],D.things[name]=o,o
end
local function solid(o) o.solid=true return o end
-- Trees.
for _,t in ipairs({{'oak',4},{'birch',3},{'pine',3},{'snowpine',2},{'deadtree',2},{'palm',2},{'willow',2},{'blightthorn',3},{'ashtree',2}}) do
  T(t[1],solid{v=t[2],tall=true,use='chop'})
end
T('cactus',solid{v=2}) T('giantcap',solid{v=2,tall=true,light={120,200,255,44}}) T('stump')
-- Stone.
T('boulder',solid{v=3,use='mine',ore='stone'}) T('snowrock',solid{v=2,use='mine',ore='stone'})
T('copper_rock',solid{use='mine',ore='copper_ore'}) T('iron_rock',solid{use='mine',ore='iron_ore'}) T('silver_rock',solid{use='mine',ore='silver_ore'})
T('ember_rock',solid{use='mine',ore='ember_ore',light={255,130,50,34}}) T('frost_rock',solid{use='mine',ore='frost_ore',light={120,200,255,34}})
T('crystal',solid{v=2,light={150,120,255,50}})
-- Plants.
T('bush',{v=3}) T('berries',{use='pick',gives='berries'}) T('flowers',{v=4}) T('fern',{v=2}) T('reeds',{v=2}) T('tallgrass',{v=2})
T('redcap',{use='pick',gives='redcap'}) T('moonbell',{use='pick',gives='moonbell',light={170,150,255,26}})
T('frostfern',{use='pick',gives='frostfern'}) T('emberbloom',{use='pick',gives='emberbloom',light={255,140,60,26}})
T('wheat',{v=2,use='pick',gives='grain'}) T('cabbage',{use='pick',gives='cabbage'})
-- Town and camp.
T('well',solid{}) T('fountain',solid{light={120,200,255,40}}) T('lamp',solid{light={255,200,110,92}}) T('barrel',solid{}) T('crate',solid{})
T('stall',solid{v=3}) T('table',solid{}) T('chair') T('bed',{use='bed'}) T('shelf',solid{v=2}) T('counter',solid{over=true}) T('hearth',solid{light={255,160,70,84,fire=true},use='cook'})
T('forge',solid{light={255,120,50,84,fire=true},use='forge'}) T('anvil',solid{use='forge'}) T('bench',solid{use='bench'}) T('cauldron',solid{light={120,255,140,50},use='brew'})
T('chest',solid{use='chest'}) T('chest_open',solid{}) T('strongbox',solid{use='bank'}) T('hay',solid{}) T('fence_x',solid{low=true}) T('fence_y',solid{low=true}) T('grave',solid{v=3})
T('statue',solid{tall=true}) T('banner',solid{v=2}) T('campfire',solid{light={255,150,60,100,fire=true},use='cook'}) T('tent',solid{}) T('cart',solid{}) T('dummy',solid{use='train'})
T('altar',solid{light={255,220,140,80},use='altar'}) T('board',solid{use='board'})
for _,s in ipairs({'smith','bow','mage','heal','inn','bank','stable','goods'}) do T('sign_'..s,solid{}) end
T('bones') T('web',{v=2}) T('candles',{light={255,190,90,60,fire=true}}) T('pillar',solid{tall=true}) T('rubble',{v=2}) T('sarcophagus',solid{}) T('brazier',solid{light={255,140,50,96,fire=true}})
T('throne',solid{}) T('arch',solid{gate=true,light={255,180,80,90},use='arch'}) T('cavemouth',solid{use='enter',light={255,150,70,72,fire=true}}) T('down',{use='enter'}) T('up',{use='enter',light={200,210,255,70}})
T('mound',{use='dig'}) T('pedestal',solid{light={255,220,120,60},use='seal'}) T('boat',solid{}) T('trough',solid{}) T('logs',solid{}) T('ghostlamp',solid{light={120,255,190,80}}) T('houseplot',solid{use='sign'})
-- Walls. A wall has a tall form and a low form.
D.walls={}
-- Add a wall and its door. window adds a wall with a window, and light is the light behind the glass. v is the number of its pictures.
-- With cave, the wall has no door. The map keeps a thing in one byte, so each thing that nobody uses takes a number from the others.
local lit={255,190,100,30}
function D.wall(name,window,light,v,cave)
  local i=#D.walls+1
  D.walls[i]=name
  T('wall_'..name,solid{wall=i,v=v}) if window then T('win_'..name,solid{wall=i,light=light,win=true}) end
  if not cave then T('door_'..name,{wall=i,door=true}) end
end
for i,w in ipairs({'timber','stone','log','sand','frostwall','brick','cavewall','cryptwall','basaltwall','mirewall','keepwall','palisade'}) do D.wall(w,i<=5 or i==11,i<=5 and lit or nil) end
-- Caves. A shaft shows its rope after the hero climbed it from below.
T('rope',{use='rope',light={200,210,255,66}}) T('shaft',solid{use='rope'}) T('shaft_open',solid{use='rope'})
T('stalagmite',solid{v=2}) T('icespike',solid{v=2,light={140,205,255,36}}) T('roots',solid{v=2})
D.roofs={'thatch','tile','slate','snowroof','adobe','dark'}
D.WALL=30                -- The wall height in pixels.
D.PITCH=9                -- The roof rise for one tile in pixels.
D.pitch={}               -- The rise of a roof that is steeper or flatter than the others.
D.raised={dock=2}        -- The height of a floor above its corners in pixels. A deck lies above the water.
-- The packs add their rows after the rows of the game, so the numbers in the map stay the same.
require('more').each('defs',D,{thing=T,solid=solid,lit=lit})
D.t,D.f={},{}
for i,n in ipairs(D.terrain) do D.t[n]=i end
D.lift={[0]=0}
for i,n in ipairs(D.floors) do D.f[n]=i D.lift[i]=D.raised[n] or 0 end
assert(#D.things<256)
return D
