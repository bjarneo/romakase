-- The gold under Copper Pass and the lights on the mountain. This file holds the rows of the pack. The rules are in the folder hoard:
--   road.lua    The Gold Road: the sun and the dwarfs of stone, the smith, the carts, the thieves and the hidden things.
--   fafnir.lua  The wyrm of the hoard: its plates, its way to the water, the trench and the helmet that hums.
--   isle.lua    Redgate Isle: the Omukade, its walk to the village, the pillars and the hidden things.
--   words.lua   What the people say.
--   show.lua    What the scene draws: large pictures, tracks, light, carts and marks on plates.
--   sound.lua   The voices and the sounds at rest.
local P={}
local pi,min=math.pi,math.min
local function part(name) return require('more.hoard.'..name) end

-- Large pictures ------------------------------------------------------------------
-- The size in pixels. left and up lead from the corner of the picture to the upper corner of the tile x,y. foot is the box of closed tiles.
-- free(i,j) keeps a tile of the foot open. flat lies on the ground, and lip stands in front of a hero in it.
local function between(a,b) return function(i,j) local k=i+j return k>a and k<b end end
P.big={
  dwarfking={w=112,h=184,up=128,left=56,foot={0,0,2,2},free=function(i,j) return i+j>3 end},
  dwarffallen={w=160,h=112,up=48,left=64,foot={0,0,4,2},free=function(i,j) return j==2 and i>2 end},
  redgate_x={w=112,h=120,up=72,left=80,foot={0,0,0,3},free=between(0,3)},
  redgate_y={w=112,h=120,up=72,left=32,foot={0,0,3,0},free=between(0,3)},
  shrine={w=80,h=96,up=60,left=40,foot={0,0,1,1},light={255,204,120,96},lampUp=18},
  bellpost={w=64,h=88,up=66,left=32,foot={0,0,0,0}},
  dryboat={w=112,h=88,up=40,left=32,foot={0,0,3,0}},
  valegate={w=112,h=112,up=64,left=80,foot={0,0,0,3}},
  greatscale={w=96,h=112,up=78,left=32,foot={0,0,2,0},frames=2,still=true},
  goldpile={w=144,h=128,up=58,left=72,foot={0,0,3,3},free=function(i,j) return i+j>5 end,light={255,196,84,150},lampUp=20},
  railstop={w=48,h=48,up=26,left=24,foot={0,0,0,0}},
  lever={w=48,h=56,up=36,left=24,foot={0,0,0,0},frames=2,still=true},
  knockstone={w=64,h=72,up=46,left=32,foot={0,0,0,0}},
  pit={w=128,h=80,up=8,left=88,foot={0,0,1,4},flat=true}}

-- Things --------------------------------------------------------------------------
function P.defs(D,kit)
  local T,solid,lit=kit.thing,kit.solid,kit.lit
  for _,name in ipairs{'delve','delvegold','rail_x','rail_y','rail_es','rail_ws','rail_en','rail_wn'} do D.floors[#D.floors+1]=name end
  if not D.things.blocker then P.blocker=true T('blocker',solid{low=true}) end
  T('gold',{v=4}) T('goldheap',solid{v=3,low=true}) T('coffer',solid{v=2,low=true}) T('tub',solid{}) T('netrack',solid{v=2})
  T('redpine',solid{v=3,tall=true,use='chop'}) T('fireflower',{v=2}) T('shedskin',{v=3}) T('oldpillar',solid{tall=true})
  T('vowlamp',{v=2,light={255,194,112,62}}) T('tornlamp',{v=2})
  D.wall('delvewall',false,lit)
end

-- Data ----------------------------------------------------------------------------
function P.data(X,kit)
  local add,supply=kit.add,kit.supply
  local function good(id,name,value,w,text,o) o=o or {} o.kind,o.text='good',text supply(id,name,id,value,w,o) end
  good('hoard_band','Hoard Band',210,.2,'An arm band from the hoard. A dwarf left his mark on the inside.')
  good('red_plate','Red Plate',160,2,'A plate of the Omukade. It turns the point of a knife.')
  good('moon_pearl','Moon Pearl',390,.2,'It shines a little, but only when nobody looks.')
  supply('oil_rag','Oil Rag','oil_rag',9,.2,{text='Wind it around your arrows. The next 6 arrows burn.'})
  supply('dried_fish','Dried Fish','dried_fish',5,.2,{food=26,text='Hard, salty and good for a long way.'})
  supply('wyrm_blood','Wyrm Blood','wyrm_blood',520,.5,{text='One taste. Who drank it before heard more than he wanted.'})
  X.items.oil_rag.use=function()
    local G,I=require 'game',part 'isle'
    G.take('oil_rag',1) I.soak(I.OIL)
    G.sound('equip') G.say('Oil runs down the shafts. Your next '..I.OIL..' arrows burn.','ffb060')
    return true
  end
  X.items.wyrm_blood.use=function(_,h)
    local G,C=require 'game',part 'core'
    G.take('wyrm_blood',1) G.sound('drink')
    h.boost={stat='might',n=12,t=600} G.recalc() G.heal(60)
    if C.flag 'birds' then G.say('It burns on the way down. Your arms feel twice as thick.','ffda48') return true end
    C.set('birds',true)
    G.say('It burns. Then a bird above you says something about your hat.','ffda48') G.sound('triumph')
    return true
  end
  kit.weapon('lamplight_bow','Lamplight Bow','lamplight_bow',1650,20,30,1.3,10.5,'archery',{style='bow',hands=2,ammo=true,ranged=true,might=36,flight=21,fire=4,thirds=70,named=true,fixed={crit=8,grace=6,luck=15},text='Five fishers used it. The lamp at its grip never went out.'})
  kit.armour('crawling_shield','Crawling Shield','crawling_shield','shield',1500,9,9,{block=.29,might=36,wall=true,spikes=8,named=true,fixed={ward=6,hp=22,regen=2},text='The pattern moves when you do not look at it.'})
  local function jewel(id,name,slot,value,fixed,text,o) o=o or {} o.slot,o.named,o.fixed,o.text=slot,true,fixed,text add(id,name,id,'jewel',value,.1,o) end
  jewel('last_ring','The Last Ring','ring',2400,{might=12,power=16,luck=35,regen=3},'The strongest ring of the hoard. Gold draws thieves.',{thieves=true})
  jewel('gate_charm','Seven Gates','charm',460,{luck=20,ward=4,hp=14},'A small gate of red wood. It is always a little warm.')
  X.traits[#X.traits+1]={'thirds','Each third arrow on one foe: +%d%% damage, and it goes on','ffb060'}
  X.traits[#X.traits+1]={'thieves','Thieves come to its wearer','ff6a7a'}
  part 'road'.data(X,kit) part 'fafnir'.data(X,kit) part 'isle'.data(X,kit) part 'words'.data(X)
end

-- Figures -------------------------------------------------------------------------
-- The pack northfolk has the true dwarfs. Without it, people with a beard stand in for them.
local GREY=0x8c8a88
local stands={
  stone_dwarf={skin=0xb08a74,shirt=0x5a4a44,sleeve=0x7a6a5c,legs=0x3a3440,beard=0xc8643a,helm='cap',helmc=0x4a4452,belt=0x8a5a2a,weapon='hammer',shape='mace',metal=0xe0603a,wide=1.3,k=.8},
  stone_dwarf_guard={skin=0xb08a74,shirt=0x4a5a74,sleeve=0x7a6a5c,legs=0x3a3440,beard=0x5a4438,helm='horned',helmc=0x8a92a6,chest=0x8a92a6,weapon='hammer',metal=0x9aa4b8,wide=1.4,k=.88},
  stone_dwarf_smith={skin=0xb08a74,shirt=0x7a4a34,sleeve=0xb08a74,legs=0x3a3440,beard=0xe8d8b0,belt=0x8a5a2a,weapon='hammer',shape='mace',metal=0xe0603a,wide=1.3,k=.8}}
function P.cast(add,C)
  local function have(name) for _,c in ipairs(C) do if c.name==name then return true end end return C[name]~=nil end
  for _,name in ipairs{'stone_dwarf','stone_dwarf_guard','stone_dwarf_smith'} do
    if not have(name) then
      P.stand=true
      local grey={}
      for k,v in pairs(stands[name]) do grey[k]=type(v)=='number' and v>255 and GREY or v end
      add(name,'human',stands[name]) add(name..'_stone','human',grey)
    end
  end
  add('ring_thief','human',{skin=0xd8a884,shirt=0x3a3246,sleeve=0x2c2638,legs=0x241f2c,helm='hood',helmc=0x4a2a3c,belt=0xd8a02c,weapon='knife',shape='dagger',metal=0xd8dce4})
  add('red_crab','spider',{c=0xd8482c,leg=0xe8703c,knee=0xf09a5a,tip=0x7a2418,mark=0xf4b070,face=0xc83c24,claws=true,shell=0xe05030,eye=0x181018,k=.62})
end
-- The bow of the fishers and the shell of the Omukade. The colours of the shell run around, so the pattern crawls.
function P.models()
  local A=require 'arms'
  local cos,sin=math.cos,math.sin
  A.weapon('lamplight_bow','bow',13,{2.6,-9,2.6,9},function(p)
    local s=p.s
    local wood,dark,red=0xa8683a,0x4a2c22,0xc8322a
    p.bar(2.4,-2,2.4,2,1.25,1.25,dark) p.both(2.4,2,3.5,5.6,1.2,1,wood) p.both(3.5,5.6,.8,9.6,1,.7,wood) p.both(.8,9.6,-1.6,12,.7,.2,red)
    for k=-1,1,2 do p.ball(s,3,0,k*3.6,1.3,red) p.ball(s,2.6,0,k*7.4,1.1,red) end
    -- A lamp of paper hangs before the grip.
    p.egg(s,5.2,0,-1.6,1.9,1.9,2.4,0xffd488,true) p.egg(s,5.2,0,.7,1.3,1.3,.5,dark) p.egg(s,5.2,0,-3.9,1.2,1.2,.5,dark)
  end,{deep=2,string=9.8,stuff=0xffa040,streak=0xffa040})
  A.shield('crawling_shield',0x8a2a1a,function(p)
    local s=p.s
    p.egg(s,-.35,0,0,.6,5.6,7.4,0x3a1a1c) p.egg(s,.2,0,0,1,6.4,8.2,0x4a1c18)
    -- Her body lies on the shell in two bends, and her head looks over the edge.
    local first=#s.eggs+1
    for i=0,8 do local u=i/8 p.egg(s,1.5+sin(u*pi)*.7,sin(u*pi*2.1)*3.1,6.4-u*12.6,.95,2.15-u*.5,1.25,0xc8401c) end
    s.m.crawl,s.m.crawlEnd=first-1,#s.eggs-1
    for k=-1,1,2 do p.limb(s,2,1.2+k*.9,7.4,2.6,1.2+k*2.3,9.6,.55,.12,0xf0b040) p.limb(s,.9,k*5.4,3,1.2,k*7.6,4.4,.6,.15,0xf09a44) p.limb(s,.9,k*5.6,-3,1.2,k*7.6,-4.6,.6,.15,0xf09a44) end
  end,{ring={6.4,8.2,0}})
  local move=A.move
  function A.move(rec,p)
    move(rec,p)
    local m=rec.m
    if m.crawl then
      for i=m.crawl,m.crawlEnd do
        local q=rec.eggs[i]
        local v=.5+.5*sin(p.time*6.2832*1.5-(i-m.crawl)*1.25)
        q.r,q.g,q.b=96+148*v,26+96*v*v,24+34*v*v
      end
    end
  end
end

-- Rules ---------------------------------------------------------------------------
function P.game(G,kit)
  if not require('world').places.hoard then return end
  local C=part 'core'
  C.game(G,kit)
  local road,fafnir,isle,words,sound=part 'road',part 'fafnir',part 'isle',part 'words',part 'sound'
  C.finds()
  road.game(G,kit) fafnir.game(G,kit) isle.game(G,kit)
  local function fresh() road.fresh() fafnir.fresh() isle.fresh() words.fresh() end
  G.on('new',fresh) G.on('load',fresh)
  G.on('update',function(dt) if G.hero.shade then return end sound.rest(C,dt) words.listen(dt) end)
  part 'show'.game(G,P.big)
  P.on=true
end
function P.deeds(M,kit)
  if not P.on then return end
  local C=part 'core'
  local G=C.G
  part 'words'.deeds(M) part 'road'.deeds(M,kit) part 'fafnir'.deeds(M,kit) part 'isle'.deeds(M,kit)
  M.do_.hoard=function(f) local q=f.find q.act.use(G.hero,q) G.focusT=0 end
  local list=C.list
  G.on('focus',function(h,offer)
    if h.shade then return end
    for i=1,#list do
      local q=list[i]
      local a=q.act
      local dx,dy=q.x+.5-h.x,q.y+.5-h.y
      local d=dx*dx+dy*dy
      if d<a.r*a.r and (not a.able or a.able(h,q)) then offer(math.max(.1,math.sqrt(d)-(a.wide or .3)),q.x+.5,q.y+.5,q.offer) end
    end
  end)
end
function P.ui(U,kit) if P.on then part 'words'.ui(U,kit) end end

-- Sound and sky -------------------------------------------------------------------
function P.voices(specs,families) part 'sound'.voices(specs,families) end
function P.music(themes,lands) part 'sound'.music(themes,lands) end
-- Mist lies on the red isle in the evening, and its nights are clear, so that the lights on the mountain show from the sea.
function P.sky(S,lands,towns)
  local ok,places=pcall(require,'places')
  local i=ok and places.hoard and places.hoard.region
  if not i or lands[i] then return end
  lands[i]={'clear',6,'cloudy',2,'mist',2,'rain',1}
  if S.tones and not S.tones[i] then S.tones[i]={1.04,.98,.95,.94,.9,1.14} end
end

-- Speed ---------------------------------------------------------------------------
-- The heaviest fight of the pack: Fafnir with his helmet and hot gold, and three dwarfs in his hall.
function P.trial(T)
  local places=require 'places'
  T.scene('hoard','Fafnir with his helmet and hot gold, and three dwarfs in his hall',function()
    local G=require 'game'
    local q=places.hoard
    T.cave('The Gold Road',4) T.go(q.trench.x-3,q.trench.y+4) T.alone()
    T.creatures('fafnir') T.creatures('stone_dwarf',2) T.creatures('stone_dwarf_guard')
    local h,m=G.hero,G.mobs[1]
    local fight=T.fight()
    local F=part 'fafnir'
    local at,i=2,0
    if not m.faf then F.begin(m) end
    m.faf.stage,m.faf.thirst='fight',1e9
    m.phase=2
    return function(t)
      fight(t)
      if t<at then return end
      i,at=i+1,at+3.2
      local row=m.def.deeds[({5,6,4,3})[i%4+1]]
      if not m.deed and G.startDeed then G.startDeed(m,row,h,2) end
    end
  end)
end

return P
