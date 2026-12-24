-- The developer mode: each gift, each switch and the save after them.
return function(kit)
  local G,M,X,P,check,run,new,clean=kit.G,kit.M,kit.X,kit.P,kit.check,kit.run,kit.new,kit.clean
  local C=require 'cheats'
  local V=require 'more.longhunt.dragon'
  local function names(l) local t={} for _,it in ipairs(l) do t[it.id]=(t[it.id] or 0)+1 end return t end
  local function again()
    local text=M.pack()
    M.unpack(assert(M.parse(text)))
    return G.hero
  end
  -- The switches do nothing until the developer mode is on.
  check('the developer mode is off at first',not C.on and not C.safe and not C.endless and not G.safe and C.text()=='0 0 0')
  C.read('','','') check('an older options file',C.text()=='0 0 0')
  C.read('0','1','1') check('a switch without the mode',not G.safe)
  for i=1,#X.callings do
    local h=new(i) clean()
    local gold,bank,old=h.gold,#h.bank,{}
    for slot,it in pairs(h.gear) do old[#old+1]=it end
    check('the gold',C.give('gold') and h.gold==gold+1e7,h.gold)
    check('the skills',C.give('skills') and G.skillTotal()==100*#X.skills and h.hp==h.max and h.base.might>=100)
    for _,s in ipairs(X.spells) do check('each spell',h.spells[s.id],s.id) end
    check('the armour',C.give('kit'))
    for _,id in ipairs(C.kit) do check('a piece of the armour',h.gear[X.items[id].slot].id==id,id) end
    check('the armour is one set',h.sets.firstfire==4 and h.ar>60 and h.stat.might>=X.items.bale_sword.might,h.ar)
    local pack=names(h.bank) for _,it in ipairs(h.pack) do pack[it.id]=1 end for _,it in pairs(h.gear) do pack[it.id]=1 end
    for _,it in ipairs(old) do check('the old gear stays',pack[it.id],it.id) end
    local n=#h.bank
    C.give('kit') check('the armour comes one time',#h.bank==n)
    check('the weapons',C.give('arms'))
    local list=names(h.bank)
    for _,id in ipairs(C.arms()) do check('a weapon in the bank',(list[id] or 0)==1 or h.gear.weapon.id==id,id) end
    check('the bank has room',#h.bank<100 and #h.bank>=40,#h.bank)
    n=#h.bank
    C.give('arms') check('the weapons come one time',#h.bank==n)
    check('no story of a lord is over',not (h.named and next(h.named)))
    -- The dragon carries the hero, and he flies.
    check('the dragon',C.give('dragon') and V.state().stage==3 and h.steed=='dragon_mount_fire' and h.steeds.dragon_mount_fire and X.mounts[X.creatures.dragon_mount_fire.ride].fly)
    run(1)
    local m=V.body() check('the dragon is here',m and m.steed and not m.dead)
    G.callSteed(m.pet) run(4) if not h.mount then G.callSteed(m.pet) run(4) end
    check('the hero rides the dragon',h.mount and X.mounts[h.mount].id=='dragon_mount_fire')
    C.give('dragon') check('one dragon only',V.record() and h.mountPet==V.record())
    h=again()
    check('the save keeps the gifts',h.gold==gold+1e7 and G.skillTotal()==100*#X.skills and h.gear.body.id=='firstfire_plate' and #h.bank==n and V.state().stage==3 and h.steeds.dragon_mount_fire,#h.bank)
  end
  -- A small dragon grows, and it keeps its kind and its name.
  for _,kind in ipairs(V.kinds) do for stage=0,3 do
    local h=new() clean()
    h.longhunt={dragon={kind=kind,stage=stage,open=1e9,fed=0,tricks={},name='Pip'}}
    if stage==0 then G.give('warm_egg_'..kind,1) else V.join() end
    C.give('dragon') run(1)
    check('it grows',V.state().stage==3 and V.state().name=='Pip' and h.steeds['dragon_mount_'..kind] and G.count('warm_egg_'..kind)==0 and G.count('dragon_shell')==1,kind..stage)
    local bodies=0 for _,m in ipairs(G.mobs) do if V.of[m.mob] and not m.dead then bodies=bodies+1 end end
    check('one body',bodies==1 and #h.pets==0,bodies)
  end end
  -- The switches.
  local h=new() clean()
  C.read('1','0','0')
  check('a blow hurts',G.hurt(h,9,nil,{pure=true})>0 and h.hp<h.max)
  C.turn('safe') check('no blow hurts',G.safe and G.hurt(h,1e6)==0) run(.1) check('the health is full',h.hp==h.max and C.text()=='1 1 0')
  h.poison,h.poisonT=5,9 run(1) check('no poison',h.hp==h.max and not h.poison)
  C.turn('endless') h.mana,h.stam=0,0 run(.1) check('mana and stamina',h.mana==h.maxMana and h.stam==h.maxStam and C.text()=='1 1 1')
  C.turn('on') check('the mode ends the switches',not G.safe and G.hurt(h,9,nil,{pure=true})>0)
  C.read('0','0','0')
  -- A shade gets nothing, and the gold has a limit.
  h.gold=C.MOST-5 C.give('gold') check('the most gold',h.gold==C.MOST)
  h.shade=true check('a shade gets nothing',not C.give('skills')) h.shade=nil
end
