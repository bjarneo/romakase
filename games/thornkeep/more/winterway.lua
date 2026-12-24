-- The Winterway: a road below the mountains with five levels. It joins Copper Pass and Frostmark, and two peoples fight for it.
-- This file holds the rows of the pack. The rules are in the folder winterway:
--   core.lua    What the other files share: the state of the story, the favour of the two peoples and the places on the map.
--   war.lua     The director of the war: who comes, where a fighter walks, and what it does when no hero is near.
--   folk.lua    The camps, their trade, the talks with the two queens and the four ends of the story.
--   beasts.lua  The Deep Eye and its nest, and the rule of each of the four spirits.
--   show.lua    What the scene draws: the waterfall and its mist, the gaze of a Deep Eye and the spark on a copper rod.
--   words.lua   What the people say, the board jobs, the journal and the page in the Book of Deeds.
local P={}
local function part(name) return require('more.winterway.'..name) end

-- Floors, walls and things ----------------------------------------------------------
function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  for _,name in ipairs{'winter_road','winter_bridge','winter_silk','winter_clay','winter_scale'} do D.floors[#D.floors+1]=name end
  for _,name in ipairs{'winter_copper','winter_silkwall','winter_coilwall'} do D.wall(name,nil,nil,3,true) end
  T('winter_door_c',solid{use='enter',far=2.6,light={255,168,90,86}}) T('winter_door_i',solid{use='enter',far=2.6,light={130,210,255,86}})
  -- The gates inside the road. A beam hangs above the way, so a body walks below it.
  T('winter_post_c',solid{tall=true,light={255,176,90,96,fire=true}}) T('winter_post_i',solid{tall=true,light={140,216,255,96}})
  for _,k in ipairs{'c','i'} do T('winter_beam_'..k,{tall=true}) T('winter_crest_'..k,{tall=true}) end
  -- The banner on the bridge names the people that holds the road.
  for _,k in ipairs{'silk','coil','peace'} do T('winter_flag_'..k,solid{tall=true}) end
  T('winter_rail',solid{v=3,low=true}) T('winter_rod',solid{}) T('winter_column',solid{v=2,tall=true,light={130,96,255,44}})
  T('silk_tent',solid{v=2,tall=true,light={255,130,90,50}}) T('silk_rack',solid{}) T('silk_throne',solid{tall=true,light={255,90,120,60}})
  T('coil_house',solid{v=2,tall=true,light={255,160,70,56}}) T('coil_basket',solid{v=2}) T('coil_stone',solid{light={255,200,90,46}})
  T('coil_fire',solid{light={255,140,50,104,fire=true},moves='brazier'}) T('coil_warm',{v=2,light={255,120,50,46}}) T('coil_throne',solid{tall=true,light={120,255,170,60}})
  T('winter_nest',solid{use='winter_nest',light={170,130,255,80}}) T('winter_nest_empty',solid{light={130,96,255,40}})
  for _,k in ipairs{'','_l','_r'} do T('winter_fall'..k,{stir='winter_fall'..k,light={130,190,245,66}}) end
end

-- Creatures, items and texts ----------------------------------------------------------
local pi=math.pi
-- The deeds of the two peoples. A cut goes from the right hand to the left hand, and a negative number turns it around.
local deeds={
  silk_drone={{id='hook',act='heavy',form='line',r=2.1,half=.4,time=.85,rest=.5,wait=5,far=2,dmg=1.8},
    {id='net',act='web',bolts={sprite='web_shot',dmg=.4,hit={web=true}},time=.6,rest=.4,wait=8,near=1.8,far=6}},
  silk_blade={{id='leap',act='leap',form='circle',from='target',track=true,r=1.3,leap=26,time=1.1,rest=.6,wait=6,near=2,far=5.5,dmg=2.2,push=.5},
    {id='circle',act='sweep',form='circle',r=2.3,time=1.05,rest=.7,wait=6,far=2.2,dmg=1.9},
    {id='cross',act='heavy',form='line',r=2.7,half=.5,time=.95,rest=.7,wait=5,far=2.5,dmg=2.2}},
  silk_matron={{id='web',act='web',form='cone',r=5,half=.5,kind='silk',time=1.3,rest=.7,wait=8,near=1.5,far=5.5,dmg=.5,hit={root=1.4}},
    {id='stamp',act='heavy',form='circle',from='ahead',r=1.7,time=1.35,rest=1,wait=7,far=2.8,dmg=2.4,push=1},
    {id='legs',act='sweep',form='cone',r=2.7,half=1,time=1.1,rest=.6,wait=5,far=2.5,cut=2,shape=false,dmg=1.8,push=.8},
    {id='brood',act='roar',call='silk_drone',n=2,most=3,crowd=3,time=1.2,rest=.6,wait=16,far=9,share=2,words={'To me!','Up, my hands!','Drones!'}},
    {id='wrath',act='roar',phase=2,opens=2,call='silk_drone',n=3,most=9,crowd=9,time=1.4,rest=.6,wait=22,far=12,share=2,words='The whole camp, to me!'}},
  coil_spear={{id='stab',act='heavy',form='line',r=3.4,half=.4,time=1,rest=.7,wait=6,near=1,far=3.2,dmg=2.3},
    {id='tail',act='sweep',form='cone',r=2.4,half=1.1,time=1.05,rest=.5,wait=5,far=2.2,cut=-1,shape=false,dmg=1.5,push=1}},
  coil_seer={{id='venom',act='cast',form='circle',from='target',r=1.5,kind='venom',cast='bolt_venom',time=1.2,rest=.6,wait=6,near=2,far=7,dmg=1.5},
    {id='bolt',act='heavy',bolts={sprite='bolt_venom',dmg=1,hit={poison=2}},time=.7,rest=.4,wait=5,near=1.5,far=8}},
  coil_mother={{id='tail',act='sweep',form='cone',r=3,half=1.1,time=1.2,rest=.8,wait=6,far=2.8,cut=-1,shape=false,dmg=1.7,push=1.4},
    {id='spit',act='spit',mouth={1.1,28},form='cone',r=4.4,half=.42,kind='venom',time=1.2,rest=.7,wait=7,near=1.3,far=4.6,dmg=1.8,sound='breath'},
    {id='lash',act='lash',form='line',r=4,half=.45,time=1.2,rest=.9,wait=6,near=1,far=4,dmg=2.2,push=.8},
    {id='heal',act='heal',mend=.35,reach=9,time=1,rest=.8,wait=9,share=3},
    {id='flood',act='cast',phase=2,opens=2,form='circle',n=6,spread=2.7,each=.12,r=1.3,kind='venom',time=1.3,rest=.8,wait=14,near=1,far=9,dmg=1.2,words='The warm water rises for us.'}},
  earth_spirit={{id='stomp',act='heavy',form='circle',r=2.4,time=1.3,rest=1,wait=7,far=2.3,dmg=2.2,push=1.2},
    {id='arm',act='sweep',form='cone',r=2.4,half=1,time=1.1,rest=.6,wait=5,far=2.3,cut=1,shape=false,dmg=1.7,push=1}},
  ice_spirit={{id='claws',act='sweep',form='cone',r=2.2,half=1,kind='frost',time=1,rest=.5,wait=5,far=2.1,cut=3,shape=false,dmg=1.5},
    {id='shards',act='cast',form='circle',from='target',r=1.6,kind='frost',time=1.2,rest=.6,wait=6,near=2,far=7,dmg=1.8}},
  ember_spirit={{id='breath',act='spit',mouth={1.2,8},form='cone',r=4.4,half=.42,kind='fire',time=1.2,rest=.8,wait=7,near=1.3,far=4.8,dmg=2,sound='breath'},
    {id='ring',act='heavy',form='circle',r=2.2,kind='fire',time=1.2,rest=.9,wait=7,far=2.1,dmg=2},
    {id='tail',act='sweep',form='circle',r=2.1,kind='fire',time=1.05,rest=.6,wait=5,far=2,dmg=1.5}},
  storm_spirit={{id='bolt',act='cast',form='circle',from='target',r=1.4,kind='storm',time=1.15,rest=.6,wait=6,near=0,far=8,dmg=2,share=2},
    {id='whirl',act='sweep',form='cone',r=2.3,half=1,kind='storm',time=1,rest=.5,wait=5,far=2.2,cut=1,shape=false,dmg=1.5}}
}
P.rows=deeds
function P.data(X,kit)
  local add,weapon,supply,mob=kit.add,kit.weapon,kit.supply,kit.mob
  add('ember_2','Second Ember','ember_2','key',0,.1,{key=true,text='The second of the three embers of The First Fire. A leg and a snake hold it. It always points down.'})
  add('first_egg','The First Egg','first_egg','key',0,2,{key=true,text='Threads cover one half of the shell, and scales cover the other half. It is warm.'})
  supply('coil_fang','Coil Fang','coil_fang',46,.2,{kind='good',text='A curved tooth of the snake people. It still smells of the warm water.'})
  supply('deep_lens','Lens of the Deep','deep_lens',150,.3,{kind='good',text='It comes from a Deep Eye. Do not look into it for long.'})
  supply('spirit_core','Spirit Core','spirit_core',120,.2,{kind='good',text='A spirit held its element with it. It hums.'})
  weapon('silk_bow','Silk Bow','silk_bow',980,17,26,1.2,10.5,'archery',{style='bow',hands=2,might=30,ammo=true,ranged=true,w=4,lace=40,text='The spider people make one for each friend. They made four in a hundred years.'})
  weapon('fang_spear','Fang Spear','fang_spear',1020,16,25,1.12,2.65,'spears',{style='spear',hands=2,might=30,w=5,brace=true,venom=5,text='Two teeth of a Coil Mother and a pole of black wood. She gave them.'})
  X.traits[#X.traits+1]={'lace','%d%% chance: threads slow the foe','dcd2ff'}

  local folk={{'bread',1,1,.12},{'heal_potion',1,1,.12}}
  local function people(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,clan,o)
    o.clan,o.folk,o.deeds,o.drops=clan,true,deeds[id],o.drops or {} o.drops[#o.drops+1]=folk[1] o.drops[#o.drops+1]=folk[2]
    for i=#o.drops,1,-1 do if not X.items[o.drops[i][1]] then table.remove(o.drops,i) end end
    mob(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,'foe',o)
  end
  people('silk_drone','Silk Drone',60,6,12,2,4,1,1.5,8,16,'silk',{size=2,webwalk=true,sheds={'slime',0xb8c84a},xp=20,drops={{'silk',1,2,.6}}})
  people('silk_blade','Silk Blade',130,9,17,5,4.3,1.05,1.7,8,40,'silk',{size=2,webwalk=true,sheds={'slime',0xb8c84a},gear=.16,xp=44,drops={{'silk',2,4}}})
  people('silk_matron','Silk Matron',460,55,89,8,3.5,1.35,2.2,10,320,'silk',{size=4,body=.62,webwalk=true,sheds={'slime',0xb02c40},gear=.8,gifts=1,xp=190,drops={{'silk',8,12},{'ruby',1,1,.5}},
    phases={.5,words={[2]='The Silk Matron tears the red cloth from her shoulders.'}},boss={days=3,title='Queen of The Silk Camp',away='The Silk Camp has no queen. The snake people take the road.'}})
  people('coil_spear','Coil Spear',140,10,18,5,3.4,1.2,2.1,8,36,'coil',{size=2,sheds={'slime',0x5ac86a},gear=.14,xp=44,drops={{'coil_fang',1,1,.3},{'scale',1,2,.5}}})
  people('coil_seer','Coil Seer',110,8,15,3,3.1,1.7,6.5,8,44,'coil',{size=2,shot='bolt_venom',sheds={'slime',0x5ac86a},gear=.14,xp=46,drops={{'coil_fang',1,1,.3},{'moonbell',1,2,.4}}})
  people('coil_mother','Coil Mother',770,50,85,8,3,1.4,2.3,10,340,'coil',{size=4,body=.62,sheds={'slime',0x7ac8f0},gear=.8,gifts=1,xp=200,drops={{'coil_fang',2,3},{'sapphire',1,1,.5}},
    phases={.5,words={[2]='The Coil Mother rises to her full height.'}},boss={days=3,title='Queen of The Coil Camp',away='The Coil Camp has no queen. The spider people take the road.'}})
  -- The Deep Eye and the four spirits. Each one has one clear rule, and beasts.lua holds it.
  mob('deep_eye','Deep Eye',150,10,17,6,1.7,1.5,1.8,9,0,'foe',{size=3,sheds={'slime',0xb070ff},xp=60,drops={{'deep_lens',1,1}},
    deeds={{id='gaze',act='gaze',form='line',r=7.5,half=.45,kind='shadow',time=1.4,rest=2.3,wait=7,near=.6,far=8,dmg=.4,shape=false,share=2,land=function(m) local B=part 'beasts' B.open(m) end},
      {id='fall',act='heavy',form='circle',r=2,time=1.25,rest=1,wait=8,far=1.9,dmg=2.2,push=1}}})
  local function spirit(id,name,hp,lo,hi,ar,speed,o) o.deeds,o.drops,o.spirit=deeds[id],{{'spirit_core',1,1}},true mob(id,name,hp,lo,hi,ar,speed,1.3,2,8,0,'foe',o) end
  spirit('earth_spirit','Earth Spirit',210,14,24,12,2.4,{size=3,stone=true,sheds={'stone',0x8f8a80},xp=62,sleep={pose='kneel',part=1,chips={150,140,120},text='The stones beside the copper stand up. You woke an Earth Spirit.'}})
  spirit('ice_spirit','Ice Spirit',140,11,19,4,3.2,{size=3,cold=3,sheds={'ice',0xb6e8ff},xp=58})
  spirit('ember_spirit','Ember Spirit',150,12,21,5,3.6,{size=3,fire=3,sheds={'ember',0xff8a3a},xp=60})
  spirit('storm_spirit','Storm Spirit',150,12,20,3,3.9,{size=3,sheds={'light',0xffe25a},xp=62})
  local C=X.creatures
  for id,q in pairs{silk_drone={'bug',1.25},silk_blade={'bug',1},silk_matron={'bug',.72},coil_spear={'snake',.8},coil_seer={'snake',1},coil_mother={'snake',.62},deep_eye={'deepeye',1},
    earth_spirit={'stone',.8},ice_spirit={'ghost',1.2},ember_spirit={'snake',.7},storm_spirit={'ghost',.85}} do C[id].voice,C[id].pitch=q[1],q[2] end
  part 'words'.data(X)
end

-- Rules -------------------------------------------------------------------------------
function P.game(G,kit)
  if not require('world').places.winterway then return end
  part 'core'.game(G,kit) part 'war'.game(G,kit) part 'beasts'.game(G,kit) part 'folk'.game(G,kit) part 'show'.game(G,kit)
  G.on('new',part 'words'.fresh) G.on('load',part 'words'.fresh)
  P.on=true
end
function P.deeds(M,kit) if P.on then part 'folk'.deeds(M,kit) part 'words'.deeds(M,kit) end end
function P.ui(U,kit) if P.on then part 'words'.ui(U,kit) end end
-- A slow tune for the road. A horn calls far away in it.
function P.music(themes)
  themes.winterway={like='hills',key='C min',bpm=72,hall=3,
    A={chords='Cm | Bb | Ab | Gm | Cm | Fm | Gm | Cm',
      tune='C3D E2C2 | D3E F2D2 | C4 E2A2 | G6z2 | E3F G2E2 | A3G F2C2 | D3E D2B,2 | C6z2',
      second='z4 g4 | f4 b4 | a4 c4 | d6z2 | z4 c4 | c4 a4 | b4 g4 | g6z2'},
    B={chords='Eb | Bb | Cm | Gm | Ab | Eb | Fm | G',
      tune='E4 G4 | F4 D4 | G4 E4 | B,6z2 | A,4 C4 | B,4 E4 | F4 A,4 | =B,6z2',
      second='g3f e2B2 | d3e f2b2 | e3d c2G2 | d6z2 | c3d e2a2 | g3a b2g2 | a3g f2c2 | d6z2'},
    C={chords='Cm | Cm | Ab | Ab | Fm | Cm | Gm | Cm',
      tune=false,
      second="c3d e2g2 | c'4 e4 | a3g e2c2 | e6z2 | f3g a2f2 | g3f e2c2 | d2B2 G2B2 | c6z2"}}
end
function P.voices(_,V)
  local cry={0,0,.08,1,.6,.8,1,0}
  -- The voice of a Deep Eye: a wet lid that opens, and two glass tones that lie too close to each other.
  local wet={0,0,.2,1,.7,.8,1,0}
  V.deepeye={size=3,loud=.9,step='step_slime',
    call={rate=11025,len=1.4,tail=.4,{'throat',tones={1,.35,.5,.12},hz={0,118,.4,233,.7,220,1,98},shake={4,.03},bright=.3,env=wet},{'throat',vol=.6,tones={1,.2,.3,0},hz={0,124,.4,247,.7,229,1,102},shake={6,.03},env=wet},{'knock',vol=.5,len=.3,rate={0,30,1,12},hz={260,620},bend=1.8,fall=.02,loose=.6,env={0,1,1,.2}}},
    hurt={rate=11025,len=.4,{'throat',tones={1,.5,.4,.2},hz={0,420,.2,560,1,190},shake={13,.05},bright=.6,env=cry},{'knock',vol=.6,count=3,rate=22,hz={300,700},bend=1.7,fall=.02,loose=.7}},
    blow={rate=11025,len=.6,{'throat',tones={1,.4,.3,.1},hz={0,110,.7,330,1,160},shake={7,.03},bright=.4,env={0,0,.7,1,1,0}},{'air',vol=.5,hz={0,300,.7,1200,1,400},wide=.6,env={0,0,.7,1,1,0}}},
    fall={rate=11025,len=1.4,tail=.3,{'throat',tones={1,.4,.4,.1},hz={0,392,.2,330,1,62},shake={5,{0,.02,1,.09}},bright=.3,env=cry},{'knock',vol=.6,rate={0,24,1,5},hz={180,620},bend=1.8,fall=.035,loose=.8,env={0,1,1,.3}}}}
  V.winter={
    -- The gaze of a Deep Eye: a glass tone that opens, holds and closes.
    gaze={rate=11025,len=2,tail=.3,loud=.75,{'throat',tones={1,.3,.55,.15},hz={0,196,.12,294,.85,277,1,147},shake={7,.025},bright=.3,env={0,0,.08,1,.85,.8,1,0}},{'air',vol=.45,hz={0,900,.2,2900,.8,2500,1,700},wide=.3,flutter={11,.6},env={0,0,.12,1,.85,.7,1,0}}},
    -- A bolt that a copper rod takes.
    rod={rate=16000,len=.9,tail=.3,loud=.95,{'knock',count=1,hz={520,540},bend=.92,fall=.16,over={1,1,2.76,.7,5.4,.5},snap=2},{'air',vol=.9,len=.3,hz={0,5200,1,900},wide=.8,env={0,0,.02,1,.4,.4,1,0}},{'knock',vol=.5,rate={0,60,1,14},hz={1500,3200},fall=.003,snap=1.4,loose=.9,env=cry}}}
end

-- Looks of the two gifts -----------------------------------------------------------------
function P.models()
  local Arms=require 'arms'
  -- A bow of black limbs with red knots. Eight thin legs hold the string away from the wood.
  Arms.weapon('silk_bow','bow',14,{2.4,-9.6,2.4,9.6},function(pen)
    local bar,both,ball,s,c=pen.bar,pen.both,pen.ball,pen.s,pen.c
    local rod,red,silk=0x2c2430,0xc23a48,0xf0e8f4
    bar(2.4,-2.1,2.4,2.1,1.25,1.25,red) both(2.4,1.9,3,3.2,1.6,1.4,c)
    both(3,3.2,4.6,7,1.3,1.05,rod) both(4.6,7,2,11,1.05,.75,rod) both(2,11,-1.4,12.8,.75,.5,rod) both(-1.4,12.8,-.4,15.4,.5,.12,red)
    both(4.4,6,7.6,6.8,.55,.35,rod) both(7.6,6.8,9.4,4.6,.35,.08,rod) both(3.7,9,6.4,11,.5,.3,rod) both(6.4,11,8.6,10.2,.3,.08,rod)
    both(4.6,6.8,4.2,8,1.35,1.35,red) both(2.4,10.4,1.4,11.4,1.05,1.05,red)
    both(3.2,4,2.2,10,.22,.22,silk,true)
    ball(s,3.4,0,0,1.2,0xff9aa8,true)
  end,{deep=1.8,string=12.8,thread=0xf6eefa,stuff=0xf0e8f4,streak=0xffd0dc})
  -- A pole of black wood. Two curved fangs hold the point, and green poison shines between them.
  Arms.weapon('fang_spear','spear',23,{15.4,0,21,0},function(pen)
    local rod,ring,both,ball,leaf,s,c=pen.rod,pen.ring,pen.both,pen.ball,pen.leaf,pen.s,pen.c
    local wood,scale,bone=0x2e2a34,0x3a8a72,0xf4ead0
    rod(-9.5,14,.82,.82,wood) rod(-9.4,-11.8,.8,.1,c)
    for i=0,3 do ring(4+i*1.5,1.12,.62,i%2==0 and scale or 0x58b08c) end
    rod(12,16,1.25,1.15,scale) ring(12.2,1.55,.5,0xe0b040) ring(15.8,1.45,.5,0xe0b040)
    both(15.4,.6,17.6,2.9,1.05,.95,bone) both(17.6,2.9,20.2,2.8,.95,.62,bone) both(20.2,2.8,23.2,1.1,.62,.08,bone)
    leaf(.5,{16,.7,18.4,1.05,21.4})
    ball(s,17.4,0,0,1,0x9aff6a,true)
  end,{sign={3.4,0,12,0}})
end

-- The scene for the measurements -------------------------------------------------------------
function P.trial(T)
  T.scene('war','The battle on The Long Bridge: 14 fighters, the Silk Matron and the Coil Mother between them, and the waterfall',function()
    T.cave('The Winterway',3)
    local G,W,Q=require 'game',part 'war',require('world').places.winterway
    local o=Q.levels[3]
    T.go(o[1]+32,o[2]+26) T.alone() W.arrive(3)
    local x,y=o[1],o[2]
    local n={silk=0,coil=0}
    for _,m in ipairs(G.mobs) do if m.people then
      local k=m.people
      n[k]=n[k]+1 m.x,m.y=G.place(x+(k=='silk' and 29.5 or 34.5)+n[k]%2,y+21+n[k]*.9,.3) m.hx,m.hy=m.x,m.y
    end end
    for k,id in pairs{silk='silk_matron',coil='coil_mother'} do local m=G.spawn(id,G.place(x+(k=='silk' and 28 or 38),y+24.5,.3)) m.people,m.slot,m.stage=k,20,'hold' m.gx,m.gy=k=='silk' and 30 or 35,24 end
    -- Nobody dies, so the battle has the same number of bodies in each second.
    return function() for _,m in ipairs(G.mobs) do if m.people and m.hp<m.max*.4 then m.hp=m.max*.8 end end local h=G.hero h.hp=h.max end
  end)
end
return P
