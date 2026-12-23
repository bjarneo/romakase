-- The signs of the arsenal pack and the rules test of the new weapons and shields.
local T={}

-- The signs beside a bar and on a figure.
function T.art(kit)
  local S,icon,thing=kit.S,kit.icon,kit.thing
  local limb,ball,egg=S.limb,S.ball,S.egg
  icon('bleed',function(s)
    S.face(s,0)
    limb(s,0,0,-3,0,0,7.4,4.5,.3,0xd21f30)
    limb(s,3.4,-2,-3.4,3.2,-1.7,-1,.95,.6,0xffa8a0,true)
  end)
  icon('sunder',function(s)
    -- A shield with a rim of steel. A crack parts it, and the right half hangs lower.
    local function half(y) return y<-13 and 0 or y<-1 and 12.5 or y<15 and 12.5*(1-((y+1)/16)^1.8) or 0 end
    for y=-16,20 do for x=-16,17 do
      local crack=math.abs((y+16)%9-4.5)*1.3-3
      local side=x>crack and 1 or 0
      local u,v=x-side*2.5,y-side*3
      local w=half(v)
      if w>0 and math.abs(u)<=w and math.abs(x-crack)>1.7 then
        local rim=math.abs(u)>w-2.6 or v<-10.6
        local light=u+v*.6<-6 and 1.14 or u+v*.6>7 and .74 or 1
        kit.put(s,26+x,26+y,kit.mul(rim and 0xc4d0e4 or 0x5a78b4,light))
      end
    end end
  end)
  -- A star of a stunned head, and the skull of a foe in fear.
  thing('state_star',14,14,function(s)
    for i=0,4 do local a=math.pi/2+i*math.pi*.4 limb(s,0,0,0,0,math.cos(a)*3.1,math.sin(a)*3.1,1.5,.35,0xffd23c,true) end
    ball(s,1,0,0,1.3,0xfff6c0,true)
  end,{density=2,face=0,foot=7})
  thing('state_fear',14,16,function(s)
    egg(s,0,0,2,2.6,3.3,3,0xb58cff) egg(s,.6,0,-1.4,1.8,1.9,1.5,0xa77cf2)
    for k=-1,1,2 do ball(s,2.6,k*1.35,1.7,.92,0x1c0c30) limb(s,2.2,k*.7,-1.4,2.2,k*.7,-2.6,.32,.32,0x2a1444) end
  end,{density=2,face=0,foot=7})
end

function T.test(kit)
  local G,M,X,check,run=kit.G,kit.M,kit.X,kit.check,kit.run
  local max,min,floor,sqrt=math.max,math.min,math.floor,math.sqrt
  local pack=require 'more.arsenal'
  local h
  local recipe={} for _,r in ipairs(X.recipes) do recipe[r.id]=r end
  local all,new={},{} for _,l in ipairs{pack.weapons,pack.named,pack.shields} do for _,r in ipairs(l) do local d=X.items[r[1]] all[#all+1],new[r[1]]=d,true end end
  -- The recipes of the base game and of this pack. A later pack is free to add others.
  local crafts,last={},0
  for i,r in ipairs(X.recipes) do if new[r.id] then last=i end end
  for i=1,last do crafts[i]=X.recipes[i] end
  -- The blows on creatures and on the hero go through this list.
  local hits,heard,hurt,sound={},{},G.hurt,G.sound
  G.sound=function(id) heard[id]=true end
  G.hurt=function(t,n,source,o) local e={t=t,n=n,o=o or {}} hits[#hits+1]=e e.done=hurt(t,n,source,o) return e.done end
  local function start() kit.new() kit.strong() kit.clean() h=kit.hero() h.fx,h.fy=1,0 hits={} end
  -- A foe that stands still and does nothing. o changes its row.
  local function foe(id,dx,dy,o)
    o=o or {} o.regen=0
    local m=G.spawn(id,h.x+dx,h.y+(dy or 0))
    m.def=setmetatable(o,{__index=X.creatures[id]})
    m.hp,m.max,m.cool,m.root,m.fx,m.fy=1e6,1e6,1e9,1e9,-1,0
    return m
  end
  local function wear(weapon,shield)
    h.gear.weapon=weapon and G.item(weapon,1,{mat='iron'}) or nil h.gear.shield=shield and G.item(shield,1,{mat='iron'}) or nil
    h.dirty=true G.recalc() h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
  end
  -- Strike once and stop in the frame of the first hit.
  local function blow() hits={} h.cool,h.swingT,h.want,h.stam=0,nil,nil,h.maxStam h.fx,h.fy=1,0 G.attack() for _=1,(h.swingT+.6)*30 do if hits[1] then break end run(1/30) end end
  local function near(a,b) return math.abs(a-b)<.001 end
  local function said(word) for _,f in ipairs(G.floats) do if f.s==word then return true end end end

  -- Each property of an item has a line of text.
  do
    local plain={} for k in ('id name icon kind slot value weight w lo hi time reach skill style shape hands might block ar metal ammo ranged named fixed text slow'):gmatch('%S+') do plain[k]=true end
    for _,t in ipairs(X.traits) do plain[t[1]]=true check('text of '..t[1],#t[2]:format(0)>3) end
    for _,d in ipairs(all) do
      local some for k in pairs(d) do check('a rule for '..k..' of '..d.id,plain[k]) end
      for _,t in ipairs(X.traits) do some=some or d[t[1]] end check('a property of '..d.id,some)
    end
  end
  -- Balance: in each kind, a harder recipe gives more damage in a second and a higher price.
  do
    local function rate(d) return (d.lo+d.hi)/2/d.time end
    local function kind(d) return d.slot=='shield' and 'shield' or d.ranged and 'bow' or (d.style=='staff' or d.style=='spear') and d.style or d.hands or 1 end
    local n=0
    for _,a in ipairs(all) do if not a.named then for _,q in ipairs(crafts) do
      local b=X.items[q.id]
      if a~=b and b.slot==a.slot and kind(a)==kind(b) and recipe[a.id].diff~=q.diff then
        local up=recipe[a.id].diff>q.diff
        n=n+1
        if a.slot=='weapon' then check(('damage of %s and %s'):format(a.id,b.id),up==(rate(a)>rate(b))) end
        check(('price of %s and %s'):format(a.id,b.id),up==(a.value>b.value))
      end
    end end end
    check('all pairs',n>250)
    -- The damage in one second of a long fight, for a strong hero with a skill of 80. ar is the armour of the foe.
    local function force(it,ar)
      local d,marks=X.items[it.id],it.marks or {}
      local metal=it.mat and X.metal[it.mat] or {}
      local lo,hi=G.damage(it)
      local might,grace=70+(marks.might or 0),50+(marks.grace or 0)
      ar=max(0,ar-(d.sunder or 0)*5)*(d.pierce and .5 or 1)
      local hit=(lo+hi)/2*1.3*(1+(d.skill=='spears' and (might+grace)/2 or might)*.004)*(1.0832+(marks.crit or 0)*.008)*46/(46+ar*1.6)
      for _,q in ipairs{'fire','cold'} do hit=hit+(metal[q] or 0)+(marks[q] or 0) end
      return hit/(d.time*(1-grace*.0022-(marks.haste or 0)/100))+(d.bleed or 0)+(d.venom or 0)
    end
    -- A lord weapon is 15 percent better than the best forged weapon with the same hold: the mean for light and for heavy armour.
    for _,l in ipairs(X.lords) do
      local a,sum,top=X.items[l.weapon],0,0
      for _,ar in ipairs{3,12} do
        local best=0
        for _,q in ipairs(crafts) do local b=X.items[q.id] if b.style==a.style then for _,mat in ipairs{'ember','frost'} do local it=G.item(b.id,1,{mat=mat,q=2}) best=max(best,force(it,ar)) local x,y=G.damage(it) top=max(top,(x+y)/2/b.time) end end end
        sum=sum+force(G.relic(a.id),ar)/best/2
      end
      check(a.name..' is 15 percent better',math.abs(sum-1.15)<.015,sum) check('the plain damage of '..a.name,rate(a)>top*.99)
      local n=0 for k,v in pairs(a.fixed) do n=n+1 check('mark of '..a.name,X.mark[k] and v>=X.mark[k][3] and v<=X.mark[k][4]) end check('three marks of '..a.name,n==3)
    end
  end

  -- Each weapon hits with its own property.
  start()
  for id,d in pairs(X.items) do if d.kind=='weapon' then
    kit.clean() wear(id) G.give(d.shoots and d.shoots.ammo or 'arrow',5)
    local m=foe('orc',1.1)
    blow()
    local o=hits[1] and hits[1].o or {}
    check(id..' hits',#hits>=1 and m.hp<m.max)
    check('wound of '..id,m.bleed==d.bleed and (d.bleed==nil or m.bleedT>4)) check('broken armour of '..id,m.sunder==d.sunder)
    check('point of '..id,o.pierce==d.pierce and (o.fire or 0)==(d.fire or 0))
    if d.venom or d.stun then
      local venom,stun
      for _=1,300 do m.stun,m.x,m.y=0,h.x+1.1,h.y if d.ammo then G.give(d.shoots and d.shoots.ammo or 'arrow',1) end blow() venom,stun=venom or (m.poison or 0)==d.venom,stun or m.stun>0 if (venom or not d.venom) and (stun or not d.stun) then break end end
      check('venom of '..id,venom or not d.venom) check('stun of '..id,stun or not d.stun)
    end
    if d.guard then check('guard of '..id,near(h.block,d.guard/100)) end
    if d.power then check('power of '..id,h.sum.power==d.power) end
    if d.mana then local mana=h.maxMana wear('staff') check('mana of '..id,mana==h.maxMana+d.mana) end
  end end
  do -- The guard of a weapon has its own chance. The skill Shields does not change it.
    start() wear('winged_spear') h.skills.shields=100 local m,n=foe('orc',1.1),0
    for _=1,4000 do h.hp,h.cool,hits=h.max,0,{} G.kit.hitBy(m,h) if said('Block') then n=n+1 end G.floats={} end
    check('the guard of the winged spear',n>4000*.06 and n<4000*.1,n)
  end
  -- A wound: 5 seconds, one number in each second, and the same sum at 30 and at 60 frames per second.
  for _,fps in ipairs{30,60} do
    start() local m=foe('orc',9)
    G.wound(m,3) local ticks=0
    for _=1,fps*6 do local hp=m.hp G.update(1/fps,0,0) if m.hp<hp then ticks=ticks+1 end end
    check('a wound at '..fps,ticks==5 and near(m.max-m.hp,15) and not m.bleed and not m.bleedT)
    G.wound(m,2) run(3) G.wound(m,4) G.wound(m,1) check('the deepest wound stays',m.bleed==4 and m.bleedT==5) run(6) check('the wound closes',not m.bleed)
  end
  start()
  for _,id in ipairs{'skeleton','wraith','golem','slime','treant'} do local m=foe(id,3) G.wound(m,3) check('no blood in '..id,not m.bleed) end
  do -- The numbers tell the real loss. A ward and a roll prevent the loss, and a poison shows in the same way.
    start() G.wound(h,2) h.wardT,h.wardHP=60,1e3 run(1.1) check('a ward stops a wound',not said('2') and h.wardHP<1e3) h.wardT=nil run(1) check('the number of a wound',said('2'))
    G.floats={} h.roll=9 local hp=h.hp run(1.1) check('a roll stops a wound',not said('2') and h.hp>=hp) h.roll=0
    local m=foe('orc',3) m.poison,m.poisonT=3,9 G.floats={} m.flash=0 run(1.1) check('the poison of a foe shows',said('3') and near(m.max-m.hp,3) and m.flash==0)
    -- The hint comes once in a minute.
    local function hints() local n=0 for _,l in ipairs(G.log) do if l[1]:find('A bandage closes it') then n=n+1 end end return n end
    start() G.log={} for _=1,3 do h.bleed=nil G.wound(h,1) run(.5) end check('one hint',hints()==1) G.time=G.time+60 h.bleed=nil G.wound(h,1) check('a second hint',hints()==2)
  end
  do -- A blow that kills opens no wound and breaks no armour.
    start() local m=foe('orc',1.1) heard={} G.hurt(m,1e9,h,{bleed=3,sunder=2,poison=3,pure=true}) check('a dead body has no wound',m.dead and not m.bleed and not m.sunder and not m.poison and not heard.wound and not heard.crack)
    m=foe('orc',1.1) G.log={} h.hintT=nil h.hp=1 G.hurt(h,1e3,m,{bleed=3,sunder=2}) check('the last blow on the hero',h.shade and not h.bleed and not h.sunder and not G.log[1][1]:find('wound')) G.revive(1)
  end
  do -- A foe can die from its wound, and the kill counts for the hero.
    local kills,m=h.kills,foe('orc',5) m.hp=4 G.hurt(m,1,h,{bleed=5,pure=true}) run(2) check('death by a wound',m.dead and h.kills==kills+1)
  end
  -- Pierce and sunder: the formula of the armour, at most five steps, and 8 seconds.
  do
    local m=foe('golem',3) local ar=m.def.ar
    local function of(a) return 100*46/(46+a*1.6) end
    check('armour',near(G.hurt(m,100,nil,{}),of(ar))) check('pierce',near(G.hurt(m,100,nil,{pierce=true}),of(ar/2)))
    for k=1,7 do G.dent(m,2) check('step '..k..' of broken armour',m.sunder==min(10,k*2)) end
    check('damage on broken armour',near(G.hurt(m,100,nil,{}),of(ar-10)))
    run(7.5) check('the armour stays broken',m.sunder==10) G.dent(m,2) run(7.5) check('a new blow starts the time again',m.sunder==10) run(1) check('the armour is whole again',not m.sunder and near(G.hurt(m,100,nil,{}),of(ar)))
    local soft=foe('rat',3) for _=1,9 do G.dent(soft,2) end check('no armour below zero',near(G.hurt(soft,100,nil,{}),100))
  end
  -- Cleave: 5 foes with full damage. Without it, the others take a part of the blow.
  for id,d in pairs(X.items) do if d.kind=='weapon' and not d.ranged then
    start() wear(id)
    for k=-3,3 do local a=k*.4 foe('orc',math.cos(a)*1.3,math.sin(a)*1.3) end
    blow()
    local least=d.lo*(.7+h.skills[d.skill]*.0075)*(1+(d.skill=='spears' and (h.stat.might+h.stat.grace)/2 or h.stat.might)*.004)*.99
    local full=0 for _,e in ipairs(hits) do if e.n>=least then full=full+1 end end
    check('foes in the swing of '..id,#hits==(d.cleave and 5 or d.hands==2 and 4 or 2),#hits)
    if d.cleave then check('full force of '..id,full==5) end
  end end
  do -- A target that steps out of reach takes no place in the swing.
    start() wear('broadsword') local far=foe('orc',1.3) foe('orc',1.2,.3) foe('orc',1.2,-.3) h.cool=0 G.target=far h.fx,h.fy=1,0 G.attack() G.target=far far.x=h.x+3
    hits={} for _=1,40 do if hits[1] then break end run(1/30) end check('two foes beside an empty place',#hits==2,#hits)
  end
  -- Brace: double damage only for a foe that runs at the hero.
  for id,d in pairs(X.items) do if d.brace then
    local function strike(running)
      start() wear(id) local m=foe('orc',1.6)
      m.target=h h.stat.grace=0
      if running then m.root=0 m.x=h.x+d.reach+.4 end
      math.randomseed(77) hits={} h.cool=0 G.attack()
      for _=1,40 do m.cool=1e9 if running and not h.struck then m.x,m.moving,m.path=max(h.x+1.6,m.x-.06),1,nil end G.updateHero(1/30,0,0) if h.struck then break end end
      return hits[1] and hits[1].n,hits[1] and hits[1].o.crit,said('Braced')
    end
    local a,_,word=strike(false) local b,crit,call=strike(true)
    check('brace of '..id,a and b and near(b,a*2) and crit and call and not word,tostring(a)..' '..tostring(b))
  end end
  do -- A real charge: the foe runs, and the hero strikes in time.
    start() wear('halberd') local m=foe('orc',5) m.root,m.target,m.alert=0,h,60 h.fx,h.fy=1,0
    local ran for _=1,120 do m.cool=1 run(1/30) if G.dist(m,h)<3.1 and h.cool<=0 then G.attack() end if hits[1] then ran=said('Braced') break end end check('a charge ends on the halberd',ran)
    m.root,m.moving=1e9,0 check('a foe that stands is safe',not G.rushes(m))
  end
  -- A bolt of the arbalest goes through one foe and stops in the second.
  for _,id in ipairs{'arbalest','crossbow'} do
    start() wear(id) G.give('arrow',3) local a,b,c=foe('orc',2),foe('orc',3.4),foe('orc',4.8)
    blow() run(1)
    check('a bolt of '..id,a.hp<a.max and (b.hp<b.max)==(id=='arbalest') and c.hp==c.max and #hits==(id=='arbalest' and 2 or 1) and #G.shots==0)
  end
  do -- A kill feeds the hero.
    start() wear('skull_staff') local m=foe('orc',1.1) h.mana=5 G.hurt(m,1e9,h,{pure=true}) check('drain',near(h.mana,7))
    m=foe('orc',1.1) G.hurt(m,1e9,nil,{pure=true}) check('no mana for the kill of another',near(h.mana,7)) h.mana=h.maxMana G.hurt(foe('orc',1),1e9,h,{pure=true}) check('mana stays below the limit',h.mana==h.maxMana)
    wear('mace','skull_shield') h.hp=20 G.hurt(foe('orc',1),1e9,h,{pure=true}) check('feast',near(h.hp,24))
  end

  -- Shields. The block chance is 1, so that each blow meets the shield.
  local function guard(id) start() wear('mace',id) check('block of '..id,near(h.block,X.items[id].block)) h.block=1 end
  local function bash(m) hits={} local old=h.hp G.kit.hitBy(m,h) h.hp=h.max return old end
  for _,r in ipairs(pack.shields) do
    guard(r[1])
    local m=foe('orc',1.1) G.floats={} bash(m)
    check(r[1]..' blocks',said('Block') and hits[1].done<=.2*m.def.hi)
  end
  guard('kite') do -- A block keeps the wound, the broken armour and the poison away.
    local m=foe('orc',1.1,0,{poison=4}) for _=1,60 do bash(m) end check('a block keeps a wound away',not h.bleed and not h.sunder and not h.poison)
    h.block=0 for _=1,60 do bash(m) end check('no block, no help',h.bleed and h.sunder and h.poison)
  end
  guard('round_shield') do local m,big=foe('orc',1.1),foe('ettin',-1.6,0,{size=4}) bash(m) check('bash',m.x-h.x>1.7) local x=big.x bash(big) check('no bash for a giant',big.x==x) end
  guard('spiked_shield') do local m=foe('orc',1.1) bash(m) check('spikes',near(m.max-m.hp,3)) m.hp=2 local kills=h.kills bash(m) check('spikes can kill',m.dead and h.kills==kills+1) end
  guard('winged_shield') h.stam=20 G.dodge() check('a light roll',near(h.stam,11)) h.rollX,h.roll=nil,0 h.stam=8 G.dodge() check('no roll without stamina',not h.rollX) wear('mace','kite') h.stam=20 G.dodge() check('a normal roll',near(h.stam,6))
  guard('thornwood_shield') do local m=foe('orc',1.1) m.root=0 bash(m) check('snare',m.root==2 and m.bind==1) end
  guard('crescent_shield') check('haste',h.sum.haste==4) do foe('orc',1.1) h.cool=0 G.attack() local a=h.swingT wear('mace','kite') h.cool=0 G.attack() check('faster blows',near(a/(1-min(.45,h.stat.grace*.0022+.04)),h.swingT/(1-min(.45,h.stat.grace*.0022)))) end
  guard('sun_shield') do local dead,man=foe('skeleton',1.1),foe('orc',1,1) dead.stun,man.stun=0,0 bash(dead) bash(man) check('blind',dead.stun==1 and man.stun==0) end
  guard('dread_shield') do
    local small,big,lord=foe('bandit',1.1),foe('ogre',0,1.4),foe('the_stag',0,-1.6) small.root,small.target=0,h bash(small) bash(big) bash(lord)
    check('fear of a small foe',small.fear==2.5 and not big.fear and not lord.fear)
    small.cool=0 local hp=h.hp run(2) check('a foe in fear runs away',G.dist(small,h)>3 and h.hp>=hp and small.fear>0) run(1) check('the fear ends',small.fear<=0)
  end
  -- A boss and a wide body stand firm.
  for _,id in ipairs{'round_shield','thornwood_shield','dread_shield'} do for _,o in ipairs{{boss={}},{wide=1.2}} do
    guard(id) local m=foe('bandit',1.1) m.root=0 for k,v in pairs(o) do m[k]=v end
    local x=m.x bash(m) check(id..' and a firm foe',m.x==x and m.root==0 and not m.fear)
  end end
  guard('sun_shield') do local m=foe('skeleton',1.1) m.stun,m.boss=0,{} bash(m) check('light blinds a boss',m.stun==1) end
  local function shot(dx,o) local archer=foe('orc',dx*6) hits={} h.hp=h.max G.shots={{x=h.x+dx*.9,y=h.y,z=h.z+10,dx=-dx,dy=0,speed=9,life=1,source=archer,dmg=20,sprite='arrow',o=o or {}}} run(.4) return #hits>0 end
  guard('tower_shield') h.fx,h.fy=1,0 check('an arrow from the front',not shot(1) and #G.shots==0) check('an arrow from behind',shot(-1)) check('a bolt of magic',shot(1,{magic=true})) h.cool=1 check('the wall stands during a blow',not shot(1))
  guard('kite') check('an arrow on a kite',shot(1) and hits[1].done<=4)
  guard('rune_shield') check('the rune shield stops a bolt',not shot(1,{magic=true}) and not shot(-1,{magic=true})) h.block,h.skills.shields=0,0 check('a bolt passes without a block',shot(1,{magic=true}))
  guard('drake_shield') do local a=G.hurt(h,20,nil,{magic=true,fire=10,quiet=true}) h.hp=h.max local cold=G.hurt(h,20,nil,{magic=true,cold=10,quiet=true}) check('fireproof',near(a,cold*.65)) end

  do -- A full pack loses nothing when the hands change, and a find stays on the ground.
    start() wear('mace','tower_shield') h.pack={} for k=1,G.SLOTS-1 do h.pack[k]=G.item('dagger',1,{mat='iron',wear=k}) end
    local function held() local n=#h.pack for _,slot in ipairs{'weapon','shield'} do if h.gear[slot] then n=n+1 end end return n end
    local big=G.item('halberd',1,{mat='iron'}) h.pack[#h.pack+1]=big local n=held()
    for turn=1,3 do
      M.equip(big) check('both hands '..turn,h.gear.weapon==big and not h.gear.shield and held()==n)
      local mace,wall for _,it in ipairs(h.pack) do if it.id=='mace' then mace=it elseif it.id=='tower_shield' then wall=it end end
      check('the shield is in the pack '..turn,mace and wall)
      M.equip(wall) check('one hand '..turn,h.gear.shield==wall and not h.gear.weapon and held()==n) M.equip(mace) check('all is there '..turn,held()==n and #h.pack==G.SLOTS)
    end
    local find={body=true,small=true,x=h.x,y=h.y,z=0,t=60,items={G.item('serpent_fang',1,{mat='iron'})}}
    M.do_.body{body=find} check('a find waits',#find.items==1 and not find.empty) table.remove(h.pack) M.do_.body{body=find} check('a find comes along',#find.items==0 and find.empty and h.pack[G.SLOTS].id=='serpent_fang') start()
  end
  do -- A word goes with its figure. Beside a foe, it stands on the side away from the hero.
    start() local east,west=foe('orc',1.1),foe('orc',-1.1)
    G.floats={} G.word(east,'Stun','65faff') G.word(west,'Stun','65faff') G.word(h,'Block','b8d0f0')
    local a,b,c=G.floats[1],G.floats[2],G.floats[3]
    check('the side of a word',a.dx>0 and b.dx<0 and c.dx==0)
    check('a word goes with its figure',a.on==east and c.on==h) run(1.1) check('a word ends',#G.floats==0)
  end
  do -- The signs of a state, with a list in place of the scene.
    start() local old,list,free=package.loaded.render,{},{} package.loaded.render={sprites={state_star=1,state_fear=3}}
    local draw={temp=function() return {} end,push=function(e) list[#list+1]=e end,visible=function(m) return m~=free[1] end}
    local function signs() list={} pack.scene({inside=0},draw) return #list end
    local m=foe('orc',2) m.root=0 check('no sign',signs()==0) m.stun=1 check('three stars',signs()==3) m.root=1 check('a hold without thorns',signs()==3) m.bind=1 check('the scene draws the thorns and not the pack',signs()==3) m.bind=nil m.stun,m.root,m.fear=0,0,1 check('a skull',signs()==1 and list[1].sprite==3)
    local z=list[1].lift G.target=m signs() check('the skull of the target stands higher',list[1].lift>z) free[1]=m check('no sign out of view',signs()==0) free[1]=nil h.stun=1 check('stars of the hero',signs()==4) h.stun=nil
    -- The thorn spell binds the feet. A beast stands still while the hero tames it, and no thorns hold it.
    start() h.skills.sorcery,h.skills.taming=100,100 h.spells.thorns=true for _,s in ipairs(X.spells) do if s.id=='thorns' then for _,p in ipairs(s.parts) do G.give(p[1],20) end end end
    local troll,horse=foe('troll',2),foe('horse',1) troll.root,horse.root,horse.bind=0,0,1 G.cast('thorns') run(h.casting.total+.2) check('the thorn spell',troll.root>4 and troll.bind==1)
    troll.root=0 M.do_.tame{mob=horse} local held for _=1,60 do run(1/30) held=held or horse.root>0 if horse.bind and horse.root>0 then held='thorns' end end check('no thorns around a tame beast',held==true,tostring(held))
    package.loaded.render={sprites={}} check('an atlas without signs',signs()==0) package.loaded.render=nil check('no renderer',signs()==0) package.loaded.render=old
  end

  -- Creatures use the properties too. A bandage closes a wound at once.
  start() do
    local m=foe('orc',1.1) wear('mace') local deep,open
    for _=1,80 do h.hp=h.max G.kit.hitBy(m,h) deep,open=deep or h.sunder,open or h.bleed end
    check('an orc cleaver',open==1.5 and deep==2 and h.sunder<=10)
    local ar=h.sunder local a=G.hurt(h,40,nil,{quiet=true}) check('the hero loses armour',ar and near(a,40*46/(46+(h.ar-ar)*1.6)))
    kit.clean() h.hp=h.max G.give('bandage',2) local bandage for _,it in ipairs(h.pack) do if it.id=='bandage' then bandage=it end end
    check('a bandage closes a wound',M.use(bandage) and not h.bleed and h.bandage) h.bandage=nil h.hp=h.max check('no bandage without a wound',M.use(bandage)==false)
    h.skills.sorcery=100 G.wound(h,2) for _=1,9 do h.mana=h.maxMana G.release(X.spell.mend) end check('the spell Mend closes a wound',not h.bleed)
    G.wound(h,2) run(6) check('the wound of the hero closes',not h.bleed and h.hp>h.max-14)
    G.wound(h,2) G.dent(h,2) h.hp=1 run(2) check('a wound can kill the hero',h.shade and not h.bleed and not h.sunder) M.do_.altar()
    -- The player holds a direction while the hero dies. After a new life, no blow lands for a moment.
    local function walk() for _=1,150 do G.update(1/30,1,0) if h.shade then return true end end end
    G.wound(h,2) h.hp=1 check('a wound can kill a hero who walks',walk()) M.do_.altar()
    h.poison,h.poisonT,h.hp=4,5,1 check('poison can kill a hero who walks',walk()) M.do_.altar()
  end

  -- The six weapons of the lords come once each.
  start() h.story=2
  local function owned(id) local n=0 for _,it in ipairs(h.pack) do if it.id==id then n=n+1 end end for _,it in ipairs(h.bank) do if it.id==id then n=n+1 end end return n end
  for i,l in ipairs(X.lords) do
    local d=X.items[l.weapon]
    check(l.name..' has a weapon',d and d.named and not recipe[d.id])
    for turn=1,2 do
      kit.clean() local m=G.spawn(l.id,h.x+1.2,h.y) m.hp=1 G.hurt(m,50,h,{})
      local body,n=G.bodies[#G.bodies],0
      for _,it in ipairs(body.items) do if it.id==d.id then n=n+1 for k,v in pairs(d.fixed) do check('mark '..k..' of '..d.id,it.marks[k]==v) end check('price of '..d.id,G.value(it)>d.value) end end
      check(d.name..' at victory '..turn,n==2-turn) M.takeAll(body)
    end
    check(d.name..' is yours',h.named[d.id] and h.seals[i] and owned(d.id)==1 and G.itemName(G.relic(d.id))==d.name)
    check('nobody buys '..d.name,not M.buys('smith',G.relic(d.id)))
  end
  check('nothing is left behind',#M.owed()==0)
  G.die() check('the weapons stay with the hero',owned('emberfang')==1 and owned('thornreign')==1) G.revive(1)
  for _=1,3000 do local it=G.loot(math.random(1,6),3) check('no lord weapon in the finds',not X.items[it.id].named) end
  -- A save from before the weapons: the Warden gives them once, also in two parts when the pack is full.
  start() h.story=2
  for i=1,6 do h.seals[i]=true G.give('seal_'..i) end
  local function again(change) local s=assert(M.parse(M.pack())) if change then change(s) end M.unpack(s) h=G.hero kit.clean() run(.1) end
  again(function(s) s.hero.named=nil end)
  check('six weapons wait',#M.owed()==6 and G.log[#G.log][1]:find('Warden'))
  for k=1,G.SLOTS-4-#h.pack do h.pack[#h.pack+1]=G.item('dagger',1,{mat='iron',wear=k%90}) end
  M.giveOwed() check('a full pack',#M.owed()==2 and owned('antlerfall')==1 and owned('rimepike')==1 and owned('emberfang')==0)
  again() check('the save keeps the list',#M.owed()==2 and h.named.rimepike)
  for i=#h.pack,1,-1 do if h.pack[i].id=='dagger' then table.remove(h.pack,i) end end
  M.giveOwed() M.giveOwed() check('the rest',#M.owed()==0) for _,l in ipairs(X.lords) do check('one '..l.weapon,owned(l.weapon)==1) end
  again() check('no second gift',#M.owed()==0 and owned('thornreign')==1 and h.pack[1])
  -- A seal or a weapon that stays in the lair comes back too, and the copy in the lair goes away.
  start() h.story=2 do
    local m=G.spawn('white_pike',h.x+1.2,h.y) m.hp=1 G.hurt(m,50,h,{}) local body=G.bodies[#G.bodies]
    check('a treasure in the lair',#M.owed()==2) M.giveOwed() check('the scouts bring it',h.seals[4] and owned('rimepike')==1 and owned('seal_4')==1)
    local copy for _,it in ipairs(body.items) do copy=copy or it.id=='seal_4' or it.id=='rimepike' end check('no copy in the lair',not copy)
  end

  -- Ways to get the items: a recipe for each one, half of them in the shops, and the finds of the tiers.
  do
    local way,sold,shown={},{},{}
    for tier,l in ipairs(G.pools) do for _,id in ipairs(l) do check('find '..id,X.items[id] and not X.items[id].named) way[id]=tier end end
    for role,shop in pairs(X.shops) do for _,id in ipairs(shop.more or {}) do sold[id]=role end end
    local n,s=0,0
    for _,d in ipairs(all) do if not d.named then
      local r=recipe[d.id] n=n+1 check('recipe of '..d.id,r and (r.station=='forge' or r.station=='bench')) check('finds of '..d.id,way[d.id])
      check('the simple half in the shops: '..d.id,(sold[d.id]~=nil)==(r.diff<=60)) if sold[d.id] then s=s+1 end
    end end
    check('half of the items',n==35 and s==17)
    start() local mob={npc={},name='x'}
    -- The last two rows of a stock are finds.
    for day=1,60 do G.clock=day*G.DAY+600 local st,new=M.stock('smith',mob),0 for i=1,#st-2 do local id=st[i].id if sold[id] then new=new+1 shown[id]=true end end check('five new goods on a day',new==5,new) end
    for id,role in pairs(sold) do if role=='smith' then check('the smith shows '..id,shown[id]) end end
    for _,role in ipairs{'bow','mage'} do local st=M.stock(role,{npc={},name='x'}) for id,q in pairs(sold) do if q==role then local some for _,it in ipairs(st) do some=some or it.id==id end check(role..' sells '..id,some) end end end
  end
  -- The finds in 1000 kills. The number of all finds stays the number in the row of the creature, and the new items take a part of them.
  do
    start() h.sum.luck=0
    local base,tiers={},{}
    for id in ('bandit brigand drowned harpy imp orc orc_archer orc_shaman skeleton skeleton_archer wraith ettin gargoyle ogre sea_serpent troll daemon drake frost_drake lich'):gmatch('%S+') do base[id]=true end
    for id,c in pairs(X.creatures) do if c.gear and not c.lord then
      local tier,m,gear,n=min(6,max(1,floor(sqrt(c.xp)/2.6+.7))),{def=c,mob=id},0,0
      -- Clothes in the row drops are no finds.
      local own={} for _,q in ipairs(c.drops or {}) do own[q[1]]=true end
      -- A torch goes into the hand of the shield, but it is no find.
      for _=1,1000 do for _,it in ipairs(G.lootOf(m)) do if X.items[it.id].slot and not X.items[it.id].burns and not own[it.id] then gear=gear+1 if new[it.id] then n=n+1 end end end end
      -- Six times the usual spread, so that no luck stops the test.
      local want,spread=c.gear*(c.gifts or 1)*1000,6*(c.gifts or 1)*sqrt(1000*c.gear*(1-c.gear))
      check('finds of '..id,math.abs(gear-want)<=spread,gear) check('new finds of '..id,(n>0 or not base[id]) and n<want*.7+spread,n)
      -- The dragon always leaves a treasure, so it does not count here.
      if base[id] then local t=tiers[tier] or {n=0,sum=0} tiers[tier]=t t.n,t.sum=t.n+1,t.sum+n end
    end end
    -- The averages are 49, 106 and 229 new items in 1000 kills.
    for tier,most in pairs{[2]=65,[3]=140,[4]=280} do local t=tiers[tier] check('new finds in tier '..tier,t and t.sum/t.n<=most,t and t.sum/t.n) end
  end
  -- Each property was heard, and the game can make each sound.
  local specs=require 'synth'.specs
  for id in ('wound crack brace thump snare dazzle fear'):gmatch('%S+') do check('sound of '..id,heard[id]) end
  for id in pairs(heard) do check('sound '..id,specs[id]) end
  G.hurt,G.sound=hurt,sound start()
end
return T
