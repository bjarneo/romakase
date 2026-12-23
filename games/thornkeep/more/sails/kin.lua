-- The people and the monsters of the sea ways: captains, orcs with an anchor, sailors who drowned, the arms of the kraken and the black head.
-- This file also has the weapons, the figureheads and the looks of the named ships.
local K={}
local sin,cos,pi,min,max,abs=math.sin,math.cos,math.pi,math.min,math.max,math.abs

-- Weapons ------------------------------------------------------------------------------
function K.arms(Arms)
  -- The trident from the hold of the Drowned Queen: three wide prongs of pale coral on a shaft with a cord of weed.
  Arms.weapon('tidefork','spear',24,{15,0,22,0},function(p)
    local coral,gold,weed=0xf2b8a0,0xe8c060,0x3f8a6a
    p.rod(-10,14.4,.9,.9,0x2f5f74) p.rod(-9.8,-12,.95,.1,gold) p.ring(-9.4,1.4,.6,gold)
    for i=0,4 do p.ring(-3+i*1.9,1.15,.45,i%2==0 and weed or 0x5cb08a) end
    p.ring(13.8,1.7,.9,gold) p.ball(p.s,15.4,0,0,1.5,0x9af4ff,true)
    p.rod(15,21,1.05,.75,p.c) p.tri(p.s,{20,0,1.8},{20,0,-1.8},{25,0,0},p.e,.3,true)
    for k=-1,1,2 do
      p.bar(14.6,k*.5,16.2,k*4.2,1.15,1,coral) p.bar(16.2,k*4.2,19.4,k*4.4,1,.7,p.c)
      p.tri(p.s,{18.8,0,k*3},{18.6,0,k*5.9},{23,0,k*4.5},p.e,.3,true)
      -- A barb looks back on each side.
      p.tri(p.s,{17.4,0,k*5},{19,0,k*5},{16.2,0,k*7},coral,0,true)
    end
  end,{streak=0x8ff0ff,sign={8,0,14,0}})
  -- The skin of the kraken over a round frame. Two rows of suckers look at the foe, and the rim is a ring of beak.
  Arms.shield('kraken_hide',0x8a3f38,function(q)
    local s,egg,limb=q.s,q.egg,q.limb
    egg(s,-.4,0,0,.6,6.6,7.2,0x4a2a26) egg(s,.1,0,0,1,8.2,8.8,0xd8bc84) egg(s,.7,0,0,1.1,7,7.6,q.c) egg(s,1.5,0,0,.9,4.6,5.2,0x5c2428)
    for i=0,7 do local a=i*pi/4 egg(s,1.9,cos(a)*5.4,sin(a)*6,.5,1.35,1.35,0xf0d4b4) end
    -- The yellow eye in the middle.
    egg(s,2.3,0,0,.8,2.9,2.2,0xf2dc6a,true) egg(s,3,0,0,.4,2.2,.6,0x1a1020)
    for k=-1,1,2 do limb(s,1.2,k*2.4,7.4,1.6,k*.8,10.6,1.1,.3,0xd8bc84) end
  end,{ring={7.6,8,0}})
end

-- Figureheads ----------------------------------------------------------------------------
-- x and z are the end of the stem, as in more/ship.lua.
function K.heads(H)
  -- A woman with a red veil and a lantern in her hand.
  function H.widow(s,x,z,o,Rig)
    local c,v=0x3a1a24,0xc8283a
    Rig.limb(s,x-4,0,z-6,x+.6,0,z+3,2.6,2.1,c) Rig.egg(s,x+2.6,0,z+6.6,2.3,2.1,2.7,0xe8d8c4) Rig.egg(s,x+.8,0,z+7.8,3.1,3,3.1,v)
    for d=-1,1,2 do Rig.limb(s,x-.4,d*2,z+7,x-10,d*4.6,z+1,1.9,.5,v) Rig.limb(s,x+.4,d*1.7,z+2,x+6.4,d*1.2,z-1.6,1,.7,c) Rig.dot(s,x+4.7,d*.9,z+7,0x1a1026,1.5,1,1) end
    Rig.ball(s,x+8,0,z-3.6,2.2,0xffa04a,true) Rig.limb(s,x+6.6,0,z-1.4,x+8,0,z-1.2,.5,.5,0x4a4650)
  end
  -- An open jaw of iron with teeth of whales.
  function H.jaw(s,x,z,o,Rig)
    local iron,bone=0x5a5e6c,0xeadfc0
    Rig.limb(s,x-5,0,z+2,x+8,0,z+7,3.6,2.4,iron) Rig.limb(s,x-5,0,z-3,x+7,0,z-5,3.2,2.2,iron)
    for d=-1,1,2 do
      for i=0,2 do Rig.limb(s,x+1+i*3,d*2.2,z+4.4+i,x+1.6+i*3,d*2.2,z+.4+i*.8,.9,.15,bone) Rig.limb(s,x+1+i*2.8,d*2,z-2.4-i*.5,x+1.8+i*2.8,d*2,z+.8-i*.4,.8,.15,bone) end
      Rig.egg(s,x-1,d*3.2,z+6,1.5,1,1.3,0xff7a3a,true) Rig.limb(s,x-3,d*3,z+7,x-6,d*5.6,z+12,1.4,.3,bone)
    end
  end
  -- The head of the kraken, with four short arms that curl.
  function H.kraken(s,x,z,o,Rig)
    local c,b=0x9a4a40,0x6a2c2c
    Rig.egg(s,x-1,0,z+7,5.4,4.4,6.4,c) Rig.egg(s,x-3,0,z+11,3.6,3.2,3.6,b)
    for d=-1,1,2 do
      Rig.egg(s,x+2.6,d*3,z+5.4,1.3,1.1,1.3,0xf2dc6a,true) Rig.dot(s,x+3.8,d*3.2,z+5.4,0x1a1020,1.4,1,2)
      Rig.limb(s,x+2,d*2.4,z+1.4,x+7,d*4,z-2,1.7,1.2,c) Rig.limb(s,x+7,d*4,z-2,x+9.4,d*2.6,z+1.2,1.2,.6,c)
      Rig.limb(s,x+1,d*3,z,x+1.6,d*6,z-4.6,1.6,1.1,b) Rig.limb(s,x+1.6,d*6,z-4.6,x+4.6,d*7.2,z-4,1.1,.4,b)
    end
    Rig.limb(s,x+3,0,z+2.6,x+6,0,z+1,1.3,.3,0xd8bc84)
  end
end
-- Signs on a sail.
function K.marks(M)
  -- A torn heart with a flame.
  function M.widow(s,c,Rig,c2)
    for d=-1,1,2 do Rig.egg(s,.2,d*3.6,2.6,1.5,4.3,4.4,c,true) Rig.limb(s,.2,d*5.4,.4,.2,d*.6,-9,2.8,.8,c,true) end
    Rig.egg(s,.6,0,-1.6,1.4,3.4,4.4,c,true)
    Rig.limb(s,1.8,0,-4.4,1.8,0,1,1.9,1.5,c2 or c,true) Rig.limb(s,1.8,0,1,1.8,1.4,6.6,1.5,.2,c2 or c,true)
  end
  -- Two rows of teeth.
  function M.jaw(s,c,Rig,c2)
    for d=-1,1,2 do
      Rig.limb(s,0,-10,d*7,0,10,d*7,1.6,1.6,c,true)
      for k=-2,2 do Rig.limb(s,.4,k*4.2,d*6.2,.4,k*4.2+(d>0 and 0 or 1.6),d*.9,1.9,.2,c,true) end
    end
    Rig.dot(s,1.6,0,0,c2 or c,2,3,3)
  end
  -- A lantern with four rays.
  function M.lamp(s,c,Rig,c2)
    Rig.limb(s,0,-3.4,6.4,0,3.4,6.4,1.1,1.1,c,true) Rig.limb(s,0,-3.8,-6,0,3.8,-6,1.3,1.3,c,true)
    for d=-1,1,2 do Rig.limb(s,0,d*3.6,6,0,d*4.4,-5.6,.9,.9,c,true) Rig.limb(s,0,d*7,0,0,d*12,0,1,.2,c,true) Rig.limb(s,0,d*6.4,5,0,d*10,9,1,.2,c,true) end
    Rig.limb(s,0,0,7,0,0,10.6,.9,.9,c,true) Rig.egg(s,.6,0,-.4,1.2,2.2,3.4,c2 or c,true)
  end
end
-- The looks of the named ships. more/ship.lua explains the fields.
K.styles={
  widow={c=0x3c2226,c2=0x4a282c,wale=0x1c1216,keel=0x241a1e,band=0xa8222e,lid=0xc8283a,trim=0xe0a040,deck=0x9a7450,seam=0x5c4430,rail=0x6a2a2c,glass=0xff9a4a,metal=0x3a3640,
    sail=0xa8222e,sail2=0x5c1420,sail3=0xb4303a,ink=0xf4d8b0,ink2=0xffb04a,flag=0x1c1218,flagink=0xf4d8b0,mark='widow',head='widow',masts=2,guns=3,size=.9,brass=0xe0a040},
  tooth={c=0x4a4234,c2=0x5a503e,wale=0x24221e,keel=0x24241f,band=0x5a5e6c,lid=0x3a3e4a,trim=0xb0a680,deck=0x8a7a58,seam=0x524833,rail=0x3e3a30,glass=0xffa04a,metal=0x2e3038,
    sail=0x7a6e50,sail2=0x4a4436,sail3=0x867a5a,ink=0xe8dcb8,ink2=0xd8542a,flag=0x3a3228,flagink=0xe8dcb8,mark='jaw',head='jaw',masts=2,guns=4,size=1.01,plates=0x4e525e,beak=0x6a6e7c},
  lantern={c=0x4a5c68,c2=0x566a76,wale=0x263440,keel=0x263038,band=0x3c6a7a,lid=0x34525e,trim=0x9ac4c8,deck=0x78909a,seam=0x465a64,rail=0x64808c,glass=0xc8ffe8,metal=0x3c4a54,
    sail=0xb8d0d4,sail2=0x8aa8b0,sail3=0xa8c2c8,ink=0x4e7c86,ink2=0xd8fff0,flag=0x8aa8b0,flagink=0x2a4450,mark='lamp',head='maid',masts=3,torn=true,box=0x5e747e,frame=0x42545e,sack=0x7a909a},
}

-- Figures ----------------------------------------------------------------------------------
function K.cast(add,C)
  local skins={0xf0c49a,0xe0a878,0xb97a4c,0xffdcc0,0x8a5636}
  local function other(name,as,o)
    local c=C[name]
    for k,v in pairs(c.o) do if o[k]==nil then o[k]=v end end
    for k,v in pairs(o) do if v==0 then o[k]=nil end end
    add(as,c.model,o,c.w,c.h)
    c.others=c.others or {} c.others[#c.others+1]=as
  end
  -- A captain of the pirates: a long coat, a hat with three corners and a sabre.
  add('sea_captain','human',{skin=skins[2],shirt=0xf0e6d0,chest=0x2f3f66,sleeve=0x2f3f66,coat=0x2f3f66,cuff=0xd8a040,rim=0xd8a040,legs=0x3a3440,boots=0x2a2024,cocked=0x201c2c,beard=0x3a2a22,stache=0x3a2a22,girdle=0xb8323a,weapon='sword',shape='cutlass',pistol=true,k=1.06,wide=1.08},56,58)
  other('sea_captain','sea_captain_2',{skin=skins[5],chest=0x5a2a4a,sleeve=0x5a2a4a,coat=0x5a2a4a,cuff=0xe8d8b0,rim=0xe8d8b0,cocked=0x2a1a2a,beard=0,stache=0,hair=0x1c1418,mane=0x1c1418,patch=true,plume=0xd8544a,girdle=0xe0b040})
  other('sea_captain','sea_captain_3',{skin=skins[1],chest=0x3f5a3a,sleeve=0x3f5a3a,coat=0x3f5a3a,cuff=0x2a2a2a,rim=0xb0b8c0,cocked=0x30382c,beard=0xb8b0a8,stache=0xb8b0a8,peg=true,girdle=0x7a4a2a,wide=1.2})
  -- The harbour master: a long blue coat, a flat hat, a grey beard and a book under the arm.
  add('harbour_master','human',{skin=skins[4],shirt=0xe8dcc0,chest=0x2f4a5f,sleeve=0x2f4a5f,coat=0x2f4a5f,cuff=0xc89a4a,legs=0x4a4238,boots=0x2f2622,cocked=0x26303c,rim=0xc89a4a,beard=0xc8c4bc,stache=0xc8c4bc,girdle=0x8a5a34,k=1.02,wide=1.1},52,56)
  other('harbour_master','harbour_master_2',{skin=skins[1],chest=0x6a4a2f,sleeve=0x6a4a2f,coat=0x6a4a2f,beard=0,stache=0,hair=0xb89a6a,mane=0xb89a6a,patch=true,girdle=0x3f6a5a})
  -- The captain of the Red Widow: a red veil below a black hat.
  add('widow_captain','human',{skin=skins[3],shirt=0x2a1a22,chest=0x2a1a22,sleeve=0x2a1a22,coat=0x2a1a22,cuff=0xc8283a,rim=0xc8283a,legs=0x1e161c,boots=0x1c1418,hair=0x181014,mane=0x181014,cocked=0x181218,plume=0xc8283a,girdle=0xc8283a,ragc=0xc8283a,weapon='sword',shape='cutlass',metal=0xffc890,pistol=true,ring=true,k=1.08},56,58)
  local orc=C.orc.o
  local o={weapon='mace',shape='chain_hook',girdle=0x7a2a24,cocked=0x3a3a34,rim=0xb0a680,peg=true,k=(orc.k or 1.1)*1.2}
  for k,v in pairs(orc) do if o[k]==nil and k~='shield' and k~='shieldShape' and k~='helm' then o[k]=v end end
  add('tooth_captain',C.orc.model,o,64,66)
  -- The crew of the ghost ship. Its captain still holds the anchor that pulled him down.
  add('pale_captain','sailor',{kind='anchor',k=1.42,skin=0x9ab8c0,pale=0xd0e4e4,shirt=0xc8d4cc,stripe=0x4a6a78,coat=0x24465a,legs=0x2a3c4a},92,92)
  -- The keeper of the goods in the hold of the Drowned Queen.
  add('drowned_purser','sailor',{kind='harpoon',k=1.5,skin=0x7a9c8a,pale=0xb0ccb0,shirt=0xd8c48a,stripe=0xa8862e,coat=0x5a2a4a,legs=0x2a2a3a},96,96)
end

-- Creatures ----------------------------------------------------------------------------------
-- A slow deed of a captain is a mark on the planks, and the hero has time to leave it.
function K.data(X,kit)
  local C,mob=X.creatures,kit.mob
  local function bang(m) local G=K.G if G then G.sound('captain_shot',m,1,nil,18) G.burst(m.x+m.fx*.6,m.y+m.fy*.6,m.z+17,10,226,220,214,1.4,{up=16,life=.8,fall=-12}) end end
  mob('sea_captain','Pirate Captain',240,12,22,8,3.2,1.1,1.8,11,120,'foe',{folk=true,drops={{'tricorn',1,1,.4},{'lead_shot',4,10,.6},{'pearl',1,1,.25}},gear=.6,xp=90,carries={'cutlass','hand_cannon'},
    deeds={{id='lunge',act='heavy',form='line',r=3.8,half=.42,charge=13,time=.95,rest=.8,wait=6,near=1.5,far=3.8,dmg=2,push=.7,words={'My ship!','Off my deck!','You bleed on my planks!'}},
      {id='shot',act='throw',form='line',r=8,half=.32,time=1.4,rest=.9,wait=7,near=2,far=8,dmg=2,push=.9,shape=false,streak='shot_ball',life=.5,sound='captain_cock',land=bang},
      {id='fan',act='sweep',form='cone',r=2.3,half=1.1,time=1.02,rest=.6,wait=5,far=2.2,cut=2,shape=false,dmg=1.5,push=.5}}})
  mob('widow_captain','Vessa Crane',560,17,28,10,3.8,1,1.8,12,260,'foe',{folk=true,drops={{'ruby',1,1},{'ember',1,2}},gear=1,gifts=1,xp=320,phases={.5,sound='woman_call',words={[2]='Vessa Crane lights three bottles at once.'}},boss={days=5,title='Captain of the Red Widow'},carries={'cutlass'},
    deeds={{id='bottle',act='throw',form='circle',from='target',r=1.35,kind='fire',time=1.25,rest=.7,wait=5,near=1.6,far=8,dmg=1.6,hit={ignite=3},shape=false,sound='flame_ignite',words={'Burn with me!','A light for your grave!'}},
      {id='rain',act='throw',opens=2,phase=2,form='circle',from='target',n=3,spread=1.6,each=.2,r=1.15,kind='fire',time=1.4,rest=1,wait=9,near=1,far=9,dmg=1.5,sound='flame_ignite'},
      {id='rush',act='heavy',form='line',r=4.2,half=.42,charge=14,time=.9,rest=.8,wait=6,near=1.6,far=4.2,dmg=1.9,push=.8},
      {id='fan',act='sweep',form='cone',r=2.4,half=1.1,time=1.02,rest=.6,wait=5,far=2.3,cut=2,shape=false,dmg=1.6,push=.5}}})
  mob('tooth_captain','Gnarl Keelbiter',720,20,34,14,2.9,1.45,2.1,12,280,'foe',{folk=true,size=3,drops={{'silver',2,4},{'strong_wine',1,2,.7}},gear=1,gifts=1,xp=360,drinks=true,phases={.5,words={[2]='Gnarl Keelbiter tears the anchor chain from the rail.'}},boss={days=5,title='Captain of the Hungry Tooth'},carries={'boarding_axe'},
    deeds={{id='slam',act='heavy',form='circle',from='ahead',r=1.7,time=1.25,rest=1,wait=5,far=2.8,dmg=1.8,push=1.6},
      {id='hook',act='throw',form='line',r=6.5,half=.45,time=1.25,rest=.9,wait=8,near=2.4,far=6.5,dmg=.6,hit={pull=5,slow=1,push=0},shape=false,streak='shot_hook',life=.6,sound='captain_chain',words={'Come. Be food.','Fish on the hook!'}},
      {id='ring',act='sweep',opens=2,phase=2,form='circle',r=3,time=1.35,rest=1.1,wait=7,far=3,cut=2,shape=false,dmg=1.7,push=1.8,sound='captain_chain'}}})
  mob('pale_sailor','Pale Sailor',84,8,15,4,2.5,1.4,1.7,10,18,'foe',{dead=true,ghost=true,drops={{'bonedust',1,3},{'pearl',1,1,.12}},xp=34,
    deeds={{id='pour',act='grab',form='circle',from='target',r=1.1,kind='water',time=1.15,rest=.7,wait=8,near=1.1,far=4.6,dmg=1.2,hit={slow=2},words={'Cold. So cold.','Drink with us.'}}}})
  mob('pale_captain','The Pale Captain',640,18,30,10,2.8,1.4,2,12,200,'foe',{dead=true,ghost=true,size=3,drops={{'pearl',2,3},{'bonedust',3,6}},gear=1,gifts=1,xp=380,phases={.5,words={[2]='The Pale Captain calls the cold water over the rail.'}},boss={days=6,title='Captain of the Pale Lantern'},
    deeds={{id='anchor',act='heavy',form='line',r=4,half=.6,kind='water',time=1.25,rest=1,wait=5,near=1.2,far=4.4,dmg=1.8,push=1.2},
      {id='wave',act='sweep',form='cone',r=3.4,half=.9,kind='water',time=1.2,rest=.9,wait=6,far=3.2,dmg=1.5,push=2},
      {id='cold',act='grab',opens=2,phase=2,form='circle',from='target',n=3,spread=1.8,each=.25,r=1.2,kind='water',time=1.35,rest=1,wait=8,near=1,far=8,dmg=1.4,hit={root=.8}}}})
  C.pale_sailor.look,C.widow_captain.look='drowned_sailor','widow_captain'
  -- The hold of the wreck. Its dead walk below the water.
  mob('wreck_sailor','Drowned Sailor',150,13,22,8,2.5,1.4,1.7,8,16,'foe',{dead=true,drops={{'bonedust',1,3},{'pearl',1,1,.16},{'silver',1,2,.2}},gear=.12,xp=72,
    deeds={{id='grip',act='grab',form='circle',from='target',r=1.15,kind='water',time=1.1,rest=.7,wait=7,near=1.1,far=4.4,dmg=1.2,hit={root=.9}},
      {id='swing',act='heavy',form='line',r=3,half=.5,time=1.05,rest=.7,wait=6,near=1,far=3,dmg=1.7,push=.8}}})
  C.wreck_sailor.look='drowned_sailor'
  mob('drowned_purser','The Drowned Purser',980,22,36,14,2.8,1.4,2.2,12,420,'foe',{dead=true,size=4,drops={{'pearl',3,5},{'sapphire',1,2},{'silver',3,6}},gear=1,gifts=2,xp=480,phases={.6,.3,words={[2]='The Purser counts his dead. Two of them answer.',[3]='The Purser throws his harpoon at each breath that he hears.'}},boss={days=4,title='He counts what the sea owes'},
    deeds={{id='harpoon',act='heavy',form='line',r=8.5,half=.45,kind='water',time=1.3,rest=.8,wait=5,near=2.2,far=8.5,dmg=1.8,push=1.4},
      {id='count',act='roar',opens=2,phase=2,call='wreck_sailor',n=2,away=4,most=3,time=1,rest=.6,wait=22,sound='sails_bell'},
      {id='swirl',act='sweep',form='ring',r=4.4,r0=1.6,kind='water',time=1.4,rest=1,wait=8,far=4.4,dmg=1.5,push=1.6},
      {id='volley',act='cough',opens=3,phase=3,form='circle',from='target',n=4,spread=2,each=.18,r=1.15,kind='water',time=1.45,rest=1,wait=9,near=1.4,far=9,dmg=1.5,push=1.2},
      {id='chop',act='heavy',form='cone',r=2.7,half=.8,time=1.05,rest=.7,wait=4,far=2.5,cut=2,shape=false,dmg=1.6,push=.9}}})
  -- The monsters of the open sea. more/sails/deep.lua is their mind. Their bodies sink, so the treasure comes up in a chest.
  mob('kraken_limb','Arm of the Kraken',280,18,30,4,0,2,3,30,0,'hunter',{size=5,body=.6,swim=true,xp=70,drops={},lifeless=true,tall=92,voice='coil'})
  C.kraken_limb.look='kraken_arm'
  mob('kraken_head','The Kraken',2300,30,48,8,0,2,3,40,900,'hunter',{size=6,body=2,swim=true,xp=760,drops={},lifeless=true,tall=84,voice='kraken',tune='sails_kraken',boss={days=5,title='The Island that Hungers'}})
  C.kraken_head.look='kraken_head'
  mob('black_head','The Black Head',2200,28,46,6,0,2,3,40,500,'hunter',{size=6,body=1.8,swim=true,xp=560,drops={},lifeless=true,tall=96,voice='blackhead',tune='sails_deep',boss={days=4,title='It Rises when the Sea is Still'}})
  C.black_head.look='black_head'
  for id,p in pairs{sea_captain=.84,tooth_captain=.72,pale_sailor=.9,pale_captain=.62,wreck_sailor=.8,drowned_purser=.6} do C[id].pitch=p end
  C.sea_captain.voice,C.widow_captain.voice,C.tooth_captain.voice,C.pale_sailor.voice,C.pale_captain.voice,C.wreck_sailor.voice,C.drowned_purser.voice='man','woman','orc','ghost','ghost','dead','dead'
  -- An arm and a head do not fight like a beast on land. They have no row of deeds, so their limits come from the marks of deep.lua.
end
return K
