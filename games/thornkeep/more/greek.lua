-- Old Tales of the dry land: the sown men, the cyclops, the minotaur in his maze, and the giant without a head.
-- This file holds the rows of the pack. The rules are in the folder greek:
--   core.lua      Flags, finds, the sounds that a creature hears, the stone in the hand and the jar of strong wine.
--   sown.lua      The rows of teeth, the line of shields, the quarrel and the bag of teeth.
--   cyclops.lua   The shepherds with one eye, the rock at the door and the ride below the ram.
--   minotaur.lua  The maze, the run of the bull, the thread and the horn.
--   giant.lua     The dance on the steppe.
--   words.lua     What the people, the stones and the books say.
--   show.lua      What the scene draws. sound.lua: the voices and the sounds at rest.
local P={}
local function part(name) return require('more.greek.'..name) end

-- Large pictures ------------------------------------------------------------------
-- The size in pixels. left and up lead from the corner of the picture to the upper corner of the tile x,y. foot is the box of closed tiles.
-- free(i,j) keeps a tile of the foot open. hoard/show.lua has the same rows.
P.big={
  bullgate={w=176,h=176,up=112,left=48,foot={0,0,4,0},free=function(i) return i>0 and i<4 end},
  greatdrum={w=112,h=112,up=68,left=56,foot={0,0,1,1}}}

function P.defs(D,kit)
  local T,solid,lit=kit.thing,kit.solid,kit.lit
  for _,name in ipairs{'courtpave','courtband','mazepave','duelring'} do D.floors[#D.floors+1]=name end
  if not D.things.blocker then P.blocker=true T('blocker',solid{low=true}) end
  T('redcolumn',solid{v=2,tall=true}) T('fallencolumn',solid{v=2,low=true}) T('bullstone',solid{low=true}) T('taleslab',solid{low=true})
  T('pithos',solid{v=3}) T('stoneheap',solid{low=true}) T('yarnbasket',solid{low=true}) T('harpynest',solid{low=true})
  T('cheeserack',solid{}) T('ringstone',solid{v=3,tall=true}) T('mazepillar',solid{v=2,tall=true})
  D.wall('frescowall',false,lit) D.wall('mazewall',false,lit)
end

function P.data(X,kit)
  local add,supply=kit.add,kit.supply
  -- The pack elves also has a row for the wine. The rules of the jar are always the ones of this pack.
  if not X.items.strong_wine then supply('strong_wine','Strong Wine','strong_wine',42,2,{text='Put the jar on the ground. No giant walks past it, and it makes him sleep.'}) end
  supply('goat_cheese','Goat Cheese','goat_cheese',9,.5,{food=38,text='A shepherd with one eye made it. He is very proud of it.'})
  supply('sown_tooth','Tooth of a Sown Man','sown_tooth',16,.1,{kind='good',text='It is warm. Do not put it into a flower pot.'})
  add('tooth_bag','Bag of Teeth','tooth_bag','use',1400,.3,{named=true,text='Sow it. Three men in bronze stand up and fight for you for 40 seconds.'})
  add('bull_horn','Horn of the Maze','bull_horn','use',900,1.5,{named=true,text='Blow it. Foes near you run away from the sound.'})
  X.items.strong_wine.use=function(_,h)
    local G,C=require 'game',part 'core'
    if not C.G or h.boat or h.mount or C.ride then G.sound('deny') return false end
    local x,y=h.x+h.fx*.9,h.y+h.fy*.9
    if not C.World.free(x,y) then x,y=h.x,h.y end
    G.take('strong_wine',1) C.jar(x,y) G.act(h,'kneel',.7)
    G.say('You open the jar and put it on the ground. Now walk away from it.','ffda48')
    return true
  end
  X.items.stone.use=function(_,h)
    local G,C=require 'game',part 'core'
    if not C.G or not C.throw() then return false end
    G.take('stone',1)
    return true
  end
  X.items.stone.text=X.items.stone.text or 'Use it to throw it. Some ears turn to the sound.'
  kit.weapon('sown_spear','Sown Spear','sown_spear',210,14,22,1.12,2.6,'spears',{style='spear',hands=2,might=24,metal=true,text='The shaft has small roots.'})
  kit.weapon('maze_axe','Axe of the Maze','maze_axe',2300,31,46,1.5,2.05,'hafted',{style='double',hands=2,might=50,w=10,cleave=true,sunder=3,named=true,fixed={might=8,hp=25,crit=6},text='Two blades. One for the way in and one for the way out.'})
  kit.weapon('headless_axe','Axe of the Fourth Beat','headless_axe',1900,25,38,1.34,2,'hafted',{style='double',hands=2,might=42,w=9,named=true,fixed={haste=10,grace=8,luck=10},text='It wants to turn once around. Let it.'})
  kit.armour('tooth_shield','Shield with the Tooth','tooth_shield','shield',260,7,7,{block=.25,might=28,wall=true,metal=true,text='It wants another shield beside it.'})
  kit.armour('ram_fleece','Fleece of the Great Ram','ram_fleece','cloak',850,6,3,{form='cloak',hue=0xf0e6d0,named=true,fixed={ward=5,hp=18,regen=2},text='It is thick and warm. Dogs like you now.'})
  local function jewel(id,name,slot,value,fixed,text) add(id,name,id,'jewel',value,.1,{slot=slot,named=true,fixed=fixed,text=text}) end
  jewel('thread_ring','Ring of Red Thread','ring',700,{grace=8,luck=15,regen=2},'Old Adna wound it for guest number twelve.')
  jewel('harpy_comb','Comb of the Harpies','charm',620,{grace=6,crit=5,luck=12},'They steal shiny things, and they have a lot of hair.')
  part 'sown'.data(X,kit) part 'minotaur'.data(X,kit) part 'cyclops'.data(X,kit) part 'giant'.data(X,kit)
  -- Each inn sells the wine.
  local inn,sold=X.shops.inn.sell,false
  for _,id in ipairs(inn) do if id=='strong_wine' then sold=true end end
  if not sold then inn[#inn+1]='strong_wine' end
  part 'words'.data(X)
end

-- Old Adna in dark wool with a red shawl, and Teo with ink on his sleeves.
function P.cast(add)
  -- The men from the bag have a green field on the shield, so the player knows them in a fight.
  add('greek_helper','sown',{k=1.06,field=0x2f8a52},60,64)
  add('greek_spinner','human',{skin=0xd8a888,shirt=0x4a3a4c,robe=0x4a3a4c,trim=0xb83230,hair=0xe4e0da,style='tied',woman=true,legs=0x3a2e3c,cloak=0xb02c2c,belt=0xd8a03a,k=.93,lean=.5})
  add('greek_reader','human',{skin=0xb07a54,shirt=0xd8c49a,sleeve=0xd8c49a,legs=0x6a5238,hair=0x3a2a22,style='curls',beard=0x3a2a22,helm='cap',helmc=0xa8743c,belt=0x5a3a24,cloak=0x4a6a6c})
end
-- The arms lie in the hand as they do in the hands of their owners in southfolk.
function P.models()
  local A=require 'arms'
  local shine,bronze=0xffe6a0,0xc88838
  A.weapon('sown_spear','spear',19,{12.4,0,18,0},function(p)
    local s=p.s
    p.rod(-13,12.6,.72,.66,0x8d6840) p.rod(-15.6,-13,.2,.85,p.d)
    p.leaf(.7,{12,.9,14.4,1.9,19.4}) p.ring(11.6,1.3,.7,p.f) p.ring(-1,1.05,1.6,0x5a3626)
  end,{shaft=true,deep=1.4})
  A.weapon('maze_axe','double',19,{12,6.4,12,-6.4},function(p)
    local s=p.s
    p.rod(-8,15.4,1,1,0x5c3e2c) p.rod(-3,2,1.3,1.3,0x8a2a2a) p.ball(s,-8.4,0,0,1.5,bronze)
    p.rod(9.6,14.4,1.8,1.8,p.f) p.rod(15.4,19,1.1,.2,p.e)
    for d=-1,1,2 do
      p.quad(s,{10.4,0,d*.8},{12.8,0,d},{12.8,0,d*7.2},{7.4,0,d*6.6},0xd08c3c,.6) p.quad(s,{12.8,0,d},{14.6,0,d*.8},{17.4,0,d*6.6},{12.8,0,d*7.2},0xb8742e,.6)
      p.limb(s,6.8,0,d*5.8,9.8,0,d*7.6,.5,.8,shine) p.limb(s,9.8,0,d*7.6,15,0,d*7.6,.8,.8,0xfff0b8) p.limb(s,15,0,d*7.6,18.2,0,d*5.8,.8,.5,shine)
    end
  end,{fat=1.6,streak=0xffd070,stuff=0xe0a040})
  A.weapon('headless_axe','double',18,{12,8,12,2},function(p)
    local s=p.s
    p.rod(-11,14,.95,.95,0x6a3a2c) p.ball(s,-11.6,0,0,1.4,0xe8b23c) p.rod(-3,2,1.25,1.25,0xa82c30)
    p.rod(8.6,14.6,1.6,1.6,0xd8a040) p.ball(s,15.4,0,0,1.4,shine)
    p.quad(s,{9,0,1},{11.6,0,1.2},{11.6,0,8.4},{5.2,0,7.2},0xc08a3c,.6) p.quad(s,{11.6,0,1.2},{14.2,0,1},{18,0,7.2},{11.6,0,8.4},0xa4702e,.6)
    p.limb(s,4.8,0,6.8,8,0,8.4,.55,.8,shine) p.limb(s,8,0,8.4,15.2,0,8.4,.8,.8,0xfff0b8) p.limb(s,15.2,0,8.4,18.4,0,6.8,.8,.55,shine)
    p.rod(11,12.2,.1,.1,0) p.limb(s,11.6,0,-1.4,11.6,0,-3.4,1,.5,0xe8b23c)
    p.limb(s,8,0,-1,6.4,0,-3.6,.6,1,0xd83a40) p.limb(s,6.4,0,-3.6,5.6,0,-6,1,1.3,0xd83a40)
  end,{fat=1.4,streak=0xffb060,stuff=0xe0a040})
  A.shield('tooth_shield',0x8a2a2a,function(p)
    local s=p.s
    p.egg(s,-.4,0,0,.8,6.2,6.2,0x4a3222) p.egg(s,0,0,0,1,7.2,7.2,p.c) p.egg(s,.55,0,0,1.05,6.1,6.1,p.p)
    p.egg(s,1.6,0,1.7,.7,3,1.9,0xf4ead0)
    for d=-1,1,2 do p.egg(s,1.6,d*1.5,2.7,.7,1.6,1.3,0xf4ead0) p.limb(s,1.85,d*1.6,.9,1.5,d*2.1,-3.6,1.2,.4,0xf4ead0) end
    for i=0,7 do local a=i*math.pi/4 p.dot(s,.95,math.cos(a)*6.7,math.sin(a)*6.7,p.e,1.4,1.5,1.5) end
  end,{ring={6.4,6.4,0}})
end

-- Rules ---------------------------------------------------------------------------
function P.game(G,kit)
  if not require('world').places.greek then return end
  local C=part 'core'
  C.game(G,kit)
  local sown,cyclops,minotaur,giant,words=part 'sown',part 'cyclops',part 'minotaur',part 'giant',part 'words'
  sown.game(G,kit) minotaur.game(G,kit) cyclops.game(G,kit) giant.game(G,kit) words.game(G,kit)
  C.finds()
  local function fresh() C.fresh() sown.fresh() cyclops.fresh() minotaur.fresh() giant.fresh() end
  G.on('new',fresh) G.on('load',fresh)
  local sound=part 'sound'
  G.on('update',function(dt) if not G.hero.shade then sound.rest(C,dt) end end)
  part 'show'.game(G,P.big)
  P.on=true
end
function P.deeds(M,kit)
  if not P.on then return end
  part 'core'.deeds(M,kit)
  local has={} for _,id in ipairs(M.quickList) do has[id]=true end
  for _,id in ipairs{'stone','strong_wine','tooth_bag','bull_horn'} do if not has[id] then M.quickList[#M.quickList+1]=id end end
end
function P.ui(U,kit) if P.on then part 'words'.ui(U,kit) end end
function P.voices(specs,families) part 'sound'.voices(specs,families) end
function P.music(themes,lands) part 'sound'.music(themes,lands) end

-- Speed ---------------------------------------------------------------------------
-- The heaviest fight of the pack is seven sown men in their line. The maze has a thread with a piece on each tile.
function P.trial(T)
  local places=require 'places'
  T.scene('sown','Seven sown men with a captain below The Sunken Court',function()
    local G=require 'game'
    local S=part 'sown'
    local r
    for _,q in ipairs(S.rows) do if q.n==7 then r=q end end
    T.cave('The Sunken Court',2) T.go(r.x+r.fx*3,r.y+r.fy*3) T.alone()
    S.sprout(r)
    return T.fight()
  end)
  T.scene('maze','The Minotaur in his hall, with a long red thread',function()
    local G=require 'game'
    local M=part 'minotaur'
    local q=places.greek.maze
    T.cave('The Sunken Court',3) T.go(q.up[1]+1.5,q.up[2]+1.5) T.alone()
    M.give() M.lay(G.hero.x,G.hero.y) M.lay(q.hall[1],q.hall[2])
    T.go(q.hall[1],q.hall[2]) T.alone()
    G.spawn('minotaur',q.boss[1],q.boss[2],{met=true})
    return T.fight()
  end)
end
return P
