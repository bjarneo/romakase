-- The old tales of the north: the draugr and his chief, the stone dwarfs, the rime giant and the troll with three heads.
-- Each of them has a file of its own in the folder northfolk. This file joins them to the game.
local floor=math.floor
local P={}
function P.models(M,kit)
  local K=require 'more.northfolk.kit'(M,kit)
  require('stone').models(M)
  require 'more.northfolk.draugr'(M,kit,K)
  require 'more.northfolk.dwarf'(M,kit,K)
  require 'more.northfolk.giant'(M,kit,K)
  require 'more.northfolk.troll'(M,kit,K)
  -- The slow clock gives a figure at rest or in a pose that stays only 2 to 4 pictures in one second. The hammer of a smith,
  -- a giant who pushes a pillar and three heads that look around need more. s.quick gives the number of pictures in one unit of
  -- the clock for the name of a pose. The field all counts for each other pose of the look. Each number is a multiple of 8.
  local motion=require 'motion'
  local update=motion.update
  function motion.update(e,look,now,detail)
    local a=update(e,look,now,detail)
    local quick=look.quick
    local n=quick and not e.body and (quick[a.pose.act] or quick.all)
    if n then
      local step=floor(a.time*n)
      a.pose.time=step/n
      if a.key~=a.plain or step~=a.quick then a.plain,a.quick,a.drawn=a.key,step,a.drawn+1 end
      a.key=-a.drawn
    end
    return a
  end
end
function P.cast(add,C)
  local Stone=require 'stone'
  add('draugr','draugr',{skin=0x6f8ba6,mail=0x5d6472,rings=0x454b58,cloth=0x3f3844,wrap=0x6d5c4a,boots=0x40312c,belt=0x4a2e22,gold=0xe9b93c,hair=0xb9bdb4,eye=0xf4ffff,metal=0xa09c92,
    shield=0x8a3a32,plank=0xc09a5c,iron=0x6a6f7c,cloak=0x5c2a30,cloak2=0x4a2028,sockets=true,k=1.14},56,56)
  add('draugr_chief','draugr',{skin=0x6a86a4,mail=0x3a3c48,rings=0x282a34,cloth=0x2c2834,wrap=0x4a3c34,boots=0x30242a,belt=0x4a2e22,gold=0xf0b93a,hair=0xb9bdb4,eye=0xf4ffff,metal=0xa8b0bc,
    axe=true,shaft=0x5a3a26,iron=0x5a6070,helm=0x5e6474,crest=0xb8323a,fur=0x4a3a34,fur2=0x5e4c40,cloak=0x28405c,cloak2=0x203450,sockets=true,k=1.36},72,72)
  add('stone_dwarf','stone_dwarf',{weapon='long',skin=0xdccbbb,nose=0xd99a86,hair=0xb4502a,cloth=0x35606a,legs=0x4a4038,leather=0x7a4e30,belt=0x4a2c1c,boots=0x553a28,cuff=0xa88a62,
    iron=0x8791a4,iron2=0x6b7488,gold=0xf0b93a,bracer=0x7a4e30,cap=0x7a4e30,shaft=0x6b4428},48,44)
  add('stone_dwarf_guard','stone_dwarf',{weapon='axe',skin=0xdccbbb,nose=0xd99a86,hair=0xcfc8bc,cloth=0x6b7488,legs=0x3c3844,leather=0x8a2f38,belt=0x3c2820,boots=0x3e342e,cuff=0x6b7488,
    iron=0x97a2b6,iron2=0x6b7488,gold=0xf0b93a,bracer=0x97a2b6,shaft=0x6b4428,shield=0x8a2f38,sign=0xb8bdca,eye=0xffc84a},48,46)
  add('stone_dwarf_smith','stone_dwarf',{weapon='short',skin=0xcdb8a6,nose=0xd48a74,hair=0x3a3036,cloth=0x9a8a70,legs=0x453c3a,leather=0x6b4428,belt=0x33241e,boots=0x40322a,cuff=0x6b4428,
    iron=0x6f7686,iron2=0x565c6c,gold=0xd8862a,bracer=0x5c3a26,apron=0x8a5630,cap=0x54382a,shaft=0x7a5230},48,44)
  add('rime_giant','rime_giant',{skin=0x7c9fc4,pale=0x9dbcd8,nose=0x8b93cc,fur=0x7a655a,fur2=0x5f4d48,locks={0x8c7566,0x6e5a50,0x57464a},ice=0x8fdcf8,ice2=0xe2f9ff,belt=0x4a3028,gold=0xe0a83a,bark=0x5c4a48,
    stone=0x9a948c,stone2=0xb4aca0,tusk=true,lean=1.4,k=1.8},120,120)
  add('three_troll','three_troll',{skin=0x9b8560,pale=0xbca578,dark=0x7b684a,nose=0xb27a52,moss=0x7aa83c,moss2=0x5c8a34,beard=0x94b45c,beard2=0x749a48,pine=0x35784c,pine2=0x2a6240,
    bark=0x6b4a34,root=0x8a6444,earth=0x5a4232,stem=0xeadfc4,cap=0xd8482e,cap2=0xd8a24e,hair=0x5e3f2a,hide=0x7a5238,hide2=0x5f4030,rope=0xb89a62,eye=0xffd84a,
    stone=0x8f8a84,stone2=0xa8a29a,dust=0x8a7250,tusk=true,lean=2,k=2.1},150,150)
  for _,id in ipairs{'stone_dwarf','stone_dwarf_guard','stone_dwarf_smith','three_troll'} do Stone.look(add,id..'_stone',C[id]) end
  -- The shadow and the rings follow the hips of these bodies, also when one of them lies on the ground. The stone looks stay still.
  local trunks=require'models'.trunks
  if trunks then for _,plan in ipairs{'draugr','stone_dwarf','rime_giant','three_troll'} do trunks[plan]=1 end end
end
function P.motion(T)
  T.clocks.draugr,T.clocks.stone_dwarf,T.clocks.rime_giant,T.clocks.three_troll=.35,.45,.25,.5
  -- A body of stone never moves, so one picture is enough for it.
  T.clocks.stone=0
end
return P
