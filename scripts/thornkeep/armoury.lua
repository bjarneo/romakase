-- The rocks and the icons of the two deep ores, and the rules test of the armoury.
local T={}
local sin,cos,pi,floor,sqrt=math.sin,math.cos,math.pi,math.floor,math.sqrt

function T.art(kit)
  local S,icon,thing=kit.S,kit.icon,kit.thing
  local limb,ball,egg,box,tri,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.dot
  -- A heap of stones like the other ore rocks. vein draws the ore on it.
  local function rock(name,seed,c,vein)
    thing(name,44,46,function(s)
      for i=0,12 do
        local a=i*2.4+seed local r=sqrt(i)*2.8
        local x,y=cos(a)*r,sin(a)*r
        local w=7-i*.35 local h=w*(.6+kit.hash(i,seed,7)*.56)
        local tint=kit.mul(c,.67+kit.hash(i,seed,3)*.38)
        egg(s,x,y,h*.68,w,w*.87,h,tint)
        tri(s,{x-w,y,h*.85},{x,y-w,h},{x+w*.3,y,h*1.8},tint,1)
      end
      vein(s)
    end,{grain=floor(seed*10)+60})
  end
  -- Nightiron grows in dark blades with a violet edge. Skysilver stands in clear needles and lies in drops between them.
  -- The light edge of a blade lies on the side of the viewer.
  rock('nightiron_rock',2.6,0x4e4a60,function(s)
    for _,b in ipairs{{-3,-3,21,2.9},{3,-5,17,2.5},{-6,2,16,2.4},{3.5,2,14,2.4},{-1,6,11,2},{7,-1,10,1.9},{-8,-4,12,2}} do
      local x,y,h,r=b[1],b[2],b[3],b[4]
      limb(s,x*.8,y*.8,2,x*1.2,y*1.2,h,r,.4,0x3a2f5c)
      limb(s,x*.8+r*.6,y*.8+r*.6,3,x*1.2+.3,y*1.2+.3,h-.5,.95,.35,0xa884ff,true)
    end
    for i=0,4 do local a=i*1.3-.6 ball(s,cos(a)*9,sin(a)*9,3+i%2*2.4,1.5,0x8a62f4,true) end
  end)
  rock('skysilver_rock',.9,0x7d8494,function(s)
    for i=0,6 do
      local a=i*.9+.3 local r=2.4+i%2*4.6
      local x,y,h=cos(a)*r,sin(a)*r,21-r*1.4+i%3*2
      limb(s,x,y,3,x*1.2,y*1.2,h,1.7,.3,i%2==0 and 0xe2fff6 or 0xa6f2e0,true)
    end
    for i=0,7 do local a=i*2.4 local z=3+i%4*3 local r=9-z*.25 ball(s,cos(a)*r,sin(a)*r,z,1.6,0xd6fff4,true) end
  end)
  -- When the art script has an icon with this name already, that one stays.
  local function own(name,fn)
    local ok,fault=pcall(icon,name,fn)
    assert(ok or tostring(fault):find('Duplicate sprite',1,true),fault)
  end
  -- The icons have the forms of the older ores and ingots.
  local function lump(name,stone,c,edge)
    own(name,function(s)
      box(s,0,0,-2,8,7,6,stone,.5)
      for i=1,6 do ball(s,cos(i*2.4)*4,sin(i*2.4)*4,i%3*2-2,1.6,c,true) end
      limb(s,1,-1,0,2.6,-2,5.4,1.5,.3,edge,true) limb(s,1,2,0,2,3.6,4.2,1.2,.3,edge,true)
    end)
  end
  local function bar(name,c,light)
    own(name,function(s)
      box(s,-1.6,2,-3,11,4.6,3.4,c,.3) box(s,1.6,-2.4,-3,11,4.6,3.4,c,.3) box(s,0,0,.6,11,4.6,3.4,c,.3)
      dot(s,1,-1,2.6,light,3,4,2) dot(s,-3,2,-1.2,light,3,3,2)
    end)
  end
  lump('nightiron_ore',0x4c4860,0x7a56e8,0x3f3460) lump('skysilver_ore',0x7d8494,0xd6fff4,0xa6f2e0)
  bar('nightiron',0x5c4c8c,0xc4a8ff) bar('skysilver',0xbdf2e4,0xffffff)
end

-- Limits ---------------------------------------------------------------------------
-- A hero in the armour of Bale stands in a crowd: 8 foes burn with 3 flames each.
function T.limits(kit)
  local flames
  kit.dense[#kit.dense+1]=function(scene,x,y)
    if not flames then
      flames={}
      local flame=require('render').sprites.flame_0
      for i=1,24 do flames[i]={sprite=flame} scene.count=scene.count+1 scene.list[scene.count]=flames[i] end
    end
    for i,e in ipairs(flames) do e.x,e.y=x+math.cos(i*1.7)*1.4,y+math.sin(i*1.7)*1.4 e.z=kit.World.z(e.x,e.y) e.depth=e.x+e.y end
  end
end

-- Rules ----------------------------------------------------------------------------
function T.test(kit)
  local G,M,X,D,World,check,run=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.run
  local max,min,abs,rnd=math.max,math.min,math.abs,math.random
  local pack=require 'more.armoury'
  local h
  local function near(a,b,e) return a and b and abs(a-b)<(e or 1e-6) end
  local function start() kit.new() kit.strong() kit.clean() h=kit.hero() h.fx,h.fy=1,0 h.pack={} end
  local function said(text) for _,l in ipairs(G.log) do if l[1]:find(text,1,true) then return true end end return false end
  local function clear() for i=#G.log,1,-1 do G.log[i]=nil end end
  -- Wear a list of items and nothing else. A name stands for a plain item.
  local function wear(l,o)
    h.gear={}
    for _,v in ipairs(l) do local it=type(v)=='table' and v or G.item(v,1,{mat=X.items[v].metal and 'iron' or nil}) h.gear[X.items[it.id].slot]=it end
    G.recalc() h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
    if o and o.ar then h.ar=o.ar end
  end
  -- A foe that stands still. o changes its row.
  local function foe(id,dx,dy,o)
    o=o or {} o.regen=0
    local m=G.spawn(id,h.x+dx,h.y+(dy or 0))
    m.def=setmetatable(o,{__index=X.creatures[id]})
    m.hp,m.max,m.cool,m.root,m.fx,m.fy=1e6,1e6,1e9,1e9,-1,0
    return m
  end
  local function again(change) local s=assert(M.parse(M.pack())) if change then change(s) end M.unpack(s) h=G.hero kit.clean() end
  local function has(id) for _,it in ipairs(h.pack) do if it.id==id then return it end end end
  local recipe={} for _,r in ipairs(X.recipes) do recipe[r.id]=r end
  local all={} for _,r in ipairs(pack.pieces) do all[#all+1]=X.items[r[1]] end for _,q in ipairs(pack.sets) do for _,id in ipairs(q.pieces) do all[#all+1]=X.items[id] end end

  -- The rows ---------------------------------------------------------------------
  do
    check('28 new pieces',#all==28)
    local ids={} for _,s in ipairs(X.slots) do check('slot '..s.id,not ids[s.id] and s.name and (s.side==1 or s.side==2) and X.items[s.like] and X.slot[s.id]==s) ids[s.id]=true end
    for _,id in ipairs{'head','body','hands','legs','feet','weapon','shield','cloak','ring','charm','steed'} do check('the hero has the slot '..id,ids[id]) end
    local text={} for _,t in ipairs(X.traits) do text[t[1]]=t[2] end
    for id,d in pairs(X.items) do
      if d.slot then check('a slot for '..id,X.slot[d.slot]) end
      -- The sum of the worn gear needs numbers.
      for k in pairs(X.powers) do check('a number for '..k..' of '..id,d[k]==nil or type(d[k])=='number') end
    end
    for _,d in ipairs(all) do
      check('row of '..d.id,d.ar and d.form and d.kind=='armor' and d.value>0 and #d.name<20)
      -- A set has a colour while an older picture stands for its pieces. An icon of its own shows its own colours.
      check('colour of '..d.id,(d.tint~=nil)==(X.setOf[d.id]~=nil and d.icon~='i_'..d.id))
      if d.slot=='body' or d.slot=='head' then
        local o=require 'hero'.options({style={},gear={[d.slot]=G.item(d.id,1)}})
        check('the figure shows '..d.id,d.slot=='head' and o.helm or d.slot=='body' and (o.chest or o.armor))
      end
      for k in pairs(X.powers) do if d[k] and k~='slow' then check('text of '..k,text[k]) end end
      for _,t in ipairs(X.traitLines(d)) do check('line of '..d.id,#t[1]<48 and not t[1]:find('%d+%.%d+')) end
      local r=recipe[d.id]
      if d.named then check('nobody forges '..d.id,not r)
      else
        check('recipe of '..d.id,r and X.stations[r.station] and r.diff<=88)
        -- A smith who works for money loses nothing: the piece costs more than its parts.
        local cost=0 for _,q in ipairs(r.parts) do local e=X.items[q[1]=='metal' and 'iron' or q[1]] check('part '..q[1]..' of '..d.id,e) cost=cost+e.value*q[2] end
        check('price of '..d.id,d.value>=cost*.8,d.value..' and '..cost)
      end
    end
    for _,q in ipairs(X.sets) do
      check('set '..q.id,#q.pieces>=2 and q[2] and q[#q.pieces] and q.name)
      local place={} for _,id in ipairs(q.pieces) do local s=X.items[id].slot check('one piece for each slot of '..q.id,not place[s]) place[s]=true check('the set of '..id,X.setOf[id]==q) end
      for n=1,#q.pieces do if q[n] then for k,v in pairs(q[n]) do check('a property of '..q.id,X.powers[k] and type(v)=='number') if k~='guard' then check('a text for '..k,text[k]) end end end end
      check('a text for each step of '..q.id,#X.traitLines(q[2])>0 and #X.traitLines(q[#q.pieces])>0)
      check('the mark of '..q.id,not q.show or require('marks').kinds[q.show])
    end
    for _,id in ipairs{'warden','dusk','bale','rime','bone'} do local n=0 for _,q in ipairs(X.sets) do if q.id==id then n=n+1 for _,p in ipairs{'plate','helm','gauntlets','greaves'} do check(id..' '..p,X.setOf[id..'_'..p]==q) end end end check('one set '..id,n==1) end
    -- The job of the figures draws the icons. Until then, a piece has the icon of an older one.
    local wait={} for _,d in ipairs(all) do if d.icon~='i_'..d.id then wait[#wait+1]=d.id end end
    if #wait>0 then print('armoury: '..#wait..' pieces wait for an icon of their own: '..table.concat(wait,' ')) end
    -- The best three small pieces of metal give 8 armour together. The cloth over the shirt adds little.
    local sum=0
    for _,s in ipairs(X.slots) do if s.small and s.id~='over' then
      local best=0 for _,d in pairs(X.items) do if d.slot==s.id and not X.setOf[d.id] then for _,m in ipairs(X.metals) do best=max(best,G.armour(G.item(d.id,1,{mat=d.metal and m.id or nil,q=2}))) end end end
      sum=sum+best
    end end
    check('the small pieces give 8 armour',near(sum,8,.1),sum)
  end

  -- Old gear has its old values ------------------------------------------------------
  do
    -- The rules of version 0.6.0 and of the arsenal, before the slots.
    local function old(gear,base)
      local s,slow,block={},0,0
      for _,it in pairs(gear) do for k,v in pairs(it.marks or {}) do s[k]=(s[k] or 0)+v end end
      local ar=s.ward or 0
      for _,it in pairs(gear) do
        local d=X.items[it.id]
        if d.ar then ar=ar+G.armour(it) end
        slow,block=slow+(d.slow or 0),block+(d.block or 0)+(d.guard or 0)/100
        for _,k in ipairs{'mana','haste','power'} do if d[k] then s[k]=(s[k] or 0)+d[k] end end
      end
      local d=gear.shield and X.items[gear.shield.id] or {}
      return {ar=ar,slowBy=slow,block=block,max=math.floor(56+(base+(s.might or 0))*.9+(s.hp or 0)),maxMana=math.floor(18+(base+(s.wit or 0))*1.25+(s.mana or 0)),
        maxStam=math.floor(50+(base+(s.grace or 0))*.7),nimble=d.nimble,fireproof=d.fireproof,sum=s}
    end
    local new={} for _,d in ipairs(all) do new[d.id]=true end
    local by={} for id,d in pairs(X.items) do if d.slot and not new[id] and not X.setOf[id] and d.slot~='steed' then by[d.slot]=by[d.slot] or {} table.insert(by[d.slot],id) end end
    for _,l in pairs(by) do table.sort(l) end
    start()
    for k=1,400 do
      h.gear={}
      for _,s in ipairs{'weapon','shield','head','body','cloak','ring','charm'} do if rnd()<.8 then
        local id=by[s][rnd(#by[s])]
        h.gear[s]=G.item(id,1,{mat=X.items[id].metal and X.metals[rnd(5)].id or nil,q=rnd(0,2),wear=rnd()<.2 and 100 or rnd(0,99),marks=rnd()<.5 and {ward=rnd(7),might=rnd(8),hp=rnd(30),mana=rnd(30),wit=rnd(8),grace=rnd(8),haste=rnd(9)} or nil})
      end end
      local base=rnd(20,90) h.base.might,h.base.grace,h.base.wit=base,base,base
      local want=old(h.gear,base) G.recalc()
      for _,q in ipairs{'ar','slowBy','block','max','maxMana','maxStam'} do check('old value of '..q,near(h[q],want[q]),h[q]..' and '..want[q]) end
      check('old marks',near(h.sum.haste or 0,want.sum.haste or 0) and near(h.sum.power or 0,want.sum.power or 0) and near(h.sum.ward or 0,want.sum.ward or 0))
      check('old shields',h.nimble==want.nimble and h.fireproof==want.fireproof and h.worn.nimble==want.nimble and not next(h.sets))
    end
    -- Four fixed heroes, with the numbers of version 0.6.0.
    h.base.might,h.base.grace,h.base.wit=50,40,30
    local function item(id,mat,q,marks,worn) return G.item(id,1,{mat=mat,q=q,marks=marks,wear=worn}) end
    for name,q in pairs{
      start={13,0,.14,101,{item 'dagger',item 'leather',item 'cap',item 'buckler',item 'cloak'}},
      middle={34.68,0,.22,121,{item('longsword','silver',1),item('chainmail','iron',1),item('helm','silver',nil,{ward=3},40),item('kite','iron',2),item 'cloak',item('ring',nil,nil,{hp=20})}},
      best={48.1368,.06,.06,101,{item('greatsword','frost',2),item('plate','frost',2),item('greathelm','frost',2),item('cloak',nil,2)}},
      drake={57.04,0,.28,101,{item('drakescale',nil,2),item('drakehelm',nil,2),item('drake_shield',nil,2),item('cloak',nil,2)}}
    } do
      wear(q[5]) check('the old hero '..name,near(h.ar,q[1]) and near(h.slowBy,q[2]) and near(h.block,q[3]) and h.max==q[4],h.ar..' '..h.block..' '..h.max)
      -- The new rules load the old save with the same numbers.
      again(function(s) s.hero.flags=nil end) check('the old save '..name,near(h.ar,q[1]) and near(h.slowBy,q[2]) and near(h.block,q[3]) and h.max==q[4] and not h.gear.hands and not h.gear.steed)
    end
  end

  -- Each piece in turn: wear it, save, load, repair and take it off ----------------------
  start()
  for _,d in ipairs(all) do
    h.gear,h.pack={},{} G.recalc()
    local bare,load=h.ar,h.load
    local it=d.named and G.relic(d.id) or G.item(d.id,1,{mat=d.metal and 'silver' or nil,q=1}) it.wear=40
    check('pack takes '..d.id,G.add(it)) M.equip(it)
    check('wear '..d.id,h.gear[d.slot]==it and #h.pack==0)
    if d.slot=='steed' then check('the hero does not carry it',near(h.ar,bare) and near(h.load,load))
    else check('armour of '..d.id,near(h.ar-(h.sum.ward or 0),bare+G.armour(it)) and near(h.load,load+d.weight/2)) check('weight on the feet',near(h.slowBy,d.slow or 0)) end
    again() local back=h.gear[d.slot]
    check('the save keeps '..d.id,back and back.id==d.id and back.mat==it.mat and back.q==it.q and back.wear==40 and #h.pack==0)
    for k,v in pairs(d.fixed or {}) do check('mark '..k..' of '..d.id,back.marks[k]==v and v>=X.mark[k][3]*.1 and v<=X.mark[k][4]) end
    local cost,list=M.repairCost() check('repair of '..d.id,cost>0 and #list==1 and list[1]==back)
    M.unequip(d.slot) check('take off '..d.id,not h.gear[d.slot] and #h.pack==1 and near(h.ar,bare) and not next(h.sets))
    check('the best fit for '..d.slot,M.fitting(d.slot)[1]==back)
  end
  do -- The list for a slot has the strongest item first.
    start() for _,q in ipairs{{'gauntlets','copper'},{'gauntlets','frost'},{'bale_gauntlets'},{'greaves','frost'}} do G.add(G.item(q[1],1,{mat=q[2]})) end
    local l=M.fitting 'hands' check('sorted by armour',#l==3 and l[1].id=='bale_gauntlets' and l[2].mat=='frost' and l[3].mat=='copper',l[1].id..' '..l[2].id)
  end
  do -- A save can name a slot that this game does not know. The item goes to the pack.
    start() wear{'greaves'} again(function(s) s.hero.gear.tail=s.hero.gear.legs s.hero.gear.legs=nil end) check('an unknown slot',not h.gear.tail and not h.gear.legs and has 'greaves')
    start() wear{'greaves'} again(function(s) s.hero.gear.feet=s.hero.gear.legs s.hero.gear.legs=nil end) check('a wrong slot',not h.gear.feet and has 'greaves')
  end
  do -- Each worn piece wears down at the old rate: once in 80 blows for one slot.
    start() local l={} for _,s in ipairs(X.slots) do if s.wears then l[#l+1]=s.like end end wear(l)
    for _=1,16000 do h.hp=h.max G.hurt(h,1,nil,{quiet=true,soft=true}) for _,it in pairs(h.gear) do if (it.wear or 0)>90 then it.wear=1 it.turns=(it.turns or 0)+90 end end end
    for _,s in ipairs(X.slots) do if s.wears then local it=h.gear[s.id] local n=(it.wear or 0)+(it.turns or 0) check('wear of '..s.id,n>140 and n<265,n) end end
    -- Magic of the blood, such as poison, harms no steel.
    wear(l) for _=1,2000 do h.hp=h.max G.hurt(h,1,nil,{pure=true}) end for _,it in pairs(h.gear) do check('poison harms no steel',not it.wear) end
  end

  -- Sets --------------------------------------------------------------------------------
  for _,q in ipairs(pack.sets) do
    start() h.gear={} G.recalc() clear()
    local n=#q.pieces
    for k,id in ipairs(q.pieces) do
      local it=X.items[id].named and G.relic(id) or G.item(id) G.add(it) M.equip(it)
      local step=k>=4 and q[4] or k>=2 and q[2] or {}
      check(k..' pieces of '..q.name,h.sets[q.id]==k)
      for name,how in pairs(X.powers) do if name~='slow' then check(name..' with '..k..' of '..q.name,near(h.worn[name] or 0,step[name] or 0)) end end
      check('the word for '..k..' of '..q.name,said('2 pieces of '..q.name)==(k>=2) and said(q.full)==(k==4))
      check('the book of '..q.name,(h.flags['armoury_'..q.id] or false)==(k==4))
    end
    again() check('the save keeps the set '..q.name,h.sets[q.id]==n and h.flags['armoury_'..q.id])
    M.unequip 'hands' check('3 pieces of '..q.name,h.sets[q.id]==3 and G.setStep(q,3)==q[2]) for _,s in ipairs{'legs','head','body'} do M.unequip(s) end check('no piece of '..q.name,not next(h.sets) and near(h.worn.guard or 0,0))
  end
  do -- Pieces of two sets count each for its own set.
    start() wear{'bale_helm','bale_gauntlets','rime_plate','rime_greaves','warboots'} check('two halves',h.sets.bale==2 and h.sets.rime==2 and h.worn.fireproof==15 and h.worn.frostproof==15 and not h.worn.burn and not h.worn.chill)
    local rows for _,q in ipairs(X.book) do if q.id=='armour' then rows=q.rows end end check('a page in the book',rows and #rows>=5 and rows[1].have(h)==false and #rows[1].text>10) h.flags.armoury_warden=true check('a full set in the book',rows[1].have(h)==true)
  end
  -- Open ground, far from a town.
  local function field() G.travel(300,300,true) kit.clean() h.fx,h.fy=1,0 end
  local function full(id,...) local l={...} for _,p in ipairs(X.setOf[id..'_plate'].pieces) do l[#l+1]=p end return l end
  do -- A mark rises around the hero with the last piece. It hurts nobody.
    start() field() wear{'rime_plate','rime_helm','rime_greaves'} G.tell('gear','body',h.gear.body) local last=G.item 'rime_gauntlets' G.add(last)
    local m=foe('orc',1) local x,y=m.x,m.y
    M.equip(last) check('the mark of the full set',#G.zones==1 and G.zones[1].kind=='frost') M.unequip 'hands' M.equip(last) local n=0 for _,q in ipairs(G.zones) do if not q.out then n=n+1 end end check('one mark at once',n==1)
    h.hp=50 run(1) check('the mark hurts nobody',m.hp==m.max and near(m.x,x) and near(m.y,y) and m.slow<=0 and h.hp>=50 and #G.zones==0 and #G.traces>0)
  end
  do -- Warden: 5 percent more blocks.
    start() wear{'kite'} local block=h.block wear(full('warden','kite')) check('block of the Warden',near(h.block,block+.05))
    local n,m=0,foe('orc',1.1) h.skills.shields=0 h.gear.shield=nil G.recalc() check('a block without a shield',near(h.block,.05))
    for _=1,4000 do h.hp,h.cool=h.max,0 G.floats={} G.hurt(h,30,m,{soft=true}) for _,f in ipairs(G.floats) do if f.s=='Block' then n=n+1 end end end check('5 of 100 blows',n>140 and n<265,n)
  end
  -- The sight of a foe that stands still at a part of its range.
  local function seen(id,part) kit.clean() local m=foe(id,X.creatures[id].sight*part) m.cool=0 m.root=1e9 run(.6) local r=m.target==h kit.clean() return r end
  do -- Dusk by night and by day.
    start() field()
    G.clock=12*60 wear(full 'dusk') check('day',not G.dark() and seen('orc',.8)) G.time=G.time+1
    G.clock=60 run(1) check('night',G.dark()) check('Dusk hides',not seen('orc',.8) and seen('orc',.5)) wear{} check('no Dusk',seen('orc',.8))
    -- A blow in the dark heals 1, and one swing heals once.
    local function blow(hidden) kit.clean() for k=-1,1 do foe('orc',1.1,k*.5,{sight=0}) end h.hp,h.cool,h.swingT,h.want=50,0,nil,nil if hidden then h.sneak=true end G.attack() for _=1,60 do run(1/30) if h.struck then break end end return h.hp-50 end
    local function regen() h.hp=50 kit.clean() run(1) return h.hp-50 end
    wear(full('dusk',G.item('halberd',1,{mat='iron'})))
    local dark=blow() check('a blow in the dark',dark>1 and dark<1.6,dark) local hidden=blow(true) check('a blow from hiding',hidden>10 and hidden<10.6,hidden) h.sneak=nil
    G.clock=12*60 run(1) local light=blow() check('no heal in the light',light<.6,light) hidden=blow(true) check('a blow from hiding by day',hidden>10 and hidden<10.6,hidden) h.sneak=nil
    h.hp=h.max G.tell('strike',foe('orc',1),5,{hidden=true}) check('no health above the limit',h.hp==h.max)
    -- The pack gloam measures the light of a place. Then a lamp ends the dark, also by night.
    local old,lit=G.lightAt,.2 G.lightAt=function() return lit end G.time=G.time+1 check('dark',G.dark()) lit=.8 G.time=G.time+1 check('the light of a lamp',not G.dark()) G.lightAt=old G.time=G.time+1
  end
  do -- Bale: 40 percent less fire damage, and foes that hit burn.
    start() local function fire(o) h.hp=h.max return G.hurt(h,40,nil,{magic=true,fire=10,quiet=true}) end
    wear({},{ar=0}) check('fire',near(fire(),50)) wear(full 'bale',{ar=0}) check('less fire',near(fire(),30)) wear({'bale_plate','bale_helm'},{ar=0}) check('a little less fire',near(fire(),42.5))
    wear(full('bale','drake_shield'),{ar=0}) check('two proofs never add up to all',near(fire(),50*.6*.65)) h.hp=h.max check('cold passes',near(G.hurt(h,40,nil,{magic=true,cold=10,quiet=true}),50))
    wear(full 'bale') local m=foe('orc',1.1) h.block=0 G.kit.hitBy(m,h) check('the foe burns',m.scorch==3 and m.scorchT==3)
    run(2.5) check('two seconds of fire',near(m.max-m.hp,6,.01),m.max-m.hp) G.kit.hitBy(m,h) check('the time starts again',m.scorchT==3) run(4) check('the fire ends',not m.scorch and near(m.max-m.hp,15,3.1),m.max-m.hp)
    local cold,hot=foe('ice_golem',1.1),foe('ember_golem',1.1) G.kit.hitBy(cold,h) G.kit.hitBy(hot,h) h.hp=h.max run(1.2) check('ice burns more, and fire does not burn',near(cold.max-cold.hp,5.1,.01) and not hot.scorch,cold.max-cold.hp)
    kit.clean() local archer=foe('orc_archer',6) G.shots={{x=h.x+1,y=h.y,z=h.z+10,dx=-1,dy=0,speed=9,life=1,source=archer,dmg=20,sprite='arrow',o={}}} h.hp=h.max run(.4) check('an archer does not burn',h.hp<h.max and not archer.scorch)
    -- Each body that burns has 3 flames and a light. A stand-in takes the place of the renderer.
    local flames,lamps=0,0 local loaded=package.loaded.render package.loaded.render={sprites=setmetatable({},{__index=function(_,k) return k end})}
    kit.clean() m=foe('orc',1.1) foe('orc',-1.1) G.kit.hitBy(m,h) run(.5)
    G.tell('scene',{},{push=function(e) flames=flames+1 check('a flame in the atlas',require('atlas').data:find('@'..e.sprite..' ',1,true) and e.scale>.2 and e.scale<2 and e.lift>=0) end,temp=function() return {} end,lamp=function() lamps=lamps+1 end,visible=function() return true end})
    check('flames on one body',flames==3 and lamps==1,flames..' '..lamps)
    -- A closed building hides the flames of its people.
    local at=World.at(m.x,m.y) local b=World.build[at] World.build[at]=1
    for inside=0,1 do flames=0 G.tell('scene',{inside=inside},{push=function() flames=flames+1 end,temp=function() return {} end,lamp=function() end,visible=function() return true end}) check('flames in a building',flames==inside*3,flames) end
    World.build[at]=b package.loaded.render=loaded
    kit.clean() m=foe('orc',1.1) m.hp=2 h.hp=h.max local kills=h.kills G.kit.hitBy(m,h) run(1.2) check('a kill by fire',m.dead and h.kills==kills+1)
    wear{'bale_plate','bale_helm','bale_gauntlets'} m=foe('orc',1.1) G.kit.hitBy(m,h) check('three pieces do not burn',not m.scorch)
  end
  do -- Rime: 40 percent less cold damage, and foes that hit become slow for a moment.
    start() local function cold() h.hp,h.slow=h.max,0 return G.hurt(h,40,nil,{magic=true,cold=10,quiet=true}) end
    wear({},{ar=0}) check('cold',near(cold(),50) and near(h.slow,1.2)) wear(full 'rime',{ar=0}) check('less cold',near(cold(),30) and near(h.slow,.72))
    wear(full 'rime') h.block=0 local m=foe('orc',1.1) G.kit.hitBy(m,h) check('the foe is slow',near(m.slow,1) and m.tint) run(2) check('the cold ends',m.slow<=0 and not m.tint) h.hp=h.max G.kit.hitBy(m,h) check('a pause',m.slow<=0) run(4.2) h.hp=h.max G.kit.hitBy(m,h) check('slow again',near(m.slow,1))
    local ice=foe('ice_golem',1.1) G.kit.hitBy(ice,h) check('ice stays fast',(ice.slow or 0)<=0)
  end
  do -- Bone: the dead see the hero later, and the living do not care.
    start() field() G.clock=12*60 wear(full 'bone') check('the dead look past Bone',not seen('skeleton',.7) and seen('skeleton',.4)) check('the living see Bone',seen('orc',.7)) wear{} check('no Bone',seen('skeleton',.7))
    wear{'bone_plate','bone_helm'} check('two pieces of Bone',not seen('skeleton',.9) and seen('skeleton',.7)) check('Bone is light',X.items.bone_plate.weight+X.items.bone_helm.weight<X.items.leather.weight*1.2)
  end

  -- Helms with a property -----------------------------------------------------------------
  do
    start() local function arrow() h.hp=h.max return G.hurt(h,40,nil,{arrow=true,quiet=true}) end
    wear({},{ar=0}) check('an arrow',near(arrow(),40)) wear({'visored_helm'},{ar=0}) check('a visor',near(arrow(),30)) h.hp=h.max check('a visor and a blade',near(G.hurt(h,40,nil,{quiet=true}),40))
    kit.clean() wear({'visored_helm'},{ar=0}) h.block=0 local archer=foe('orc_archer',6) G.shots={{x=h.x+1,y=h.y,z=h.z+10,dx=-1,dy=0,speed=9,life=1,source=archer,dmg=40,sprite='arrow',o={}}} run(.4) check('a real arrow',near(h.max-h.hp,30,1.2),h.max-h.hp)
    local function rest() h.stam,h.cool=0,0 run(1) return h.stam end wear{} kit.clean() local slow=rest() wear{'winged_helm'} check('stamina returns faster',near(rest(),slow*1.25,.2))
    local hit,real local hurt=G.hurt G.hurt=function(t,n,s,o) if s==h then hit=n end return hurt(t,n,s,o) end
    -- With one damage for the weapon, the least of 9 blows is a blow without a critical hit.
    local sword=X.items.longsword local lo,hi=sword.lo,sword.hi sword.lo,sword.hi=20,20
    local function blow(hp) local least=1e9 for _=1,9 do kit.clean() foe('orc',1.1) h.hp,h.cool,h.swingT,h.want,hit=hp,0,nil,nil,nil G.attack() for _=1,60 do run(1/30) if hit then break end end least=min(least,hit) end return least end
    wear{'longsword','horned_helm'} local a,b=blow(h.max),blow(h.max*.4) wear{'longsword'} local c,d=blow(h.max),blow(h.max*.4) G.hurt,sword.lo,sword.hi=hurt,lo,hi
    check('fury below half health',near(b,a*1.12,.001) and near(c,a,.001) and near(d,c,.001),a..' '..b..' '..c)
  end

  -- The gifts of the Warden ------------------------------------------------------------------
  do
    start() h.story=2
    local order={3,1,5,2,4}
    local want={'warden_gauntlets','warden_greaves','warden_helm','warden_plate'}
    for i=1,5 do h.named=h.named or {} h.named[X.lords[i].weapon]=true end
    for n,k in ipairs(order) do
      clear() M.gotSeal('seal_'..k)
      local l=M.gifts() check(n..' seals',n==1 and #l==0 or n>1 and #l==1 and l[1].id==want[n-1] and #l[1].text>=2)
      check('the call of the Warden',said('keeps a gift')==(n>1))
      M.giveGifts() check('the gift for '..n..' seals',#M.gifts()==0 and (n==1 or has(want[n-1]) and h.named[want[n-1]]))
    end
    check('the parts keep their marks',has 'warden_plate'.marks.hp==20 and G.itemName(has 'warden_plate')=='Warden Plate') M.gotSeal 'seal_6' check('nothing for the last seal',#M.gifts()==0)
    M.giveGifts() check('one of each',#h.pack==4) for _,id in ipairs(want) do check('nobody buys '..id,not M.buys('smith',has(id))) end
    G.die() check('the armour stays with the hero',has 'warden_plate' and has 'warden_helm') G.revive(1)
    for _,id in ipairs(want) do M.equip(has(id)) end check('the whole armour',h.sets.warden==4)
    -- An old save with 5 seals and no gift. A full pack takes a part of them, and the rest waits.
    start() h.story=3 for i=1,5 do h.seals[i]=true h.named=h.named or {} h.named[X.lords[i].weapon]=true end
    again(function(s) s.hero.flags=nil end) clear() run(.1) check('the old save hears of the gifts',#M.gifts()==4 and said 'Warden')
    -- The treasures of the lords come first, and then she tells of the gifts.
    h.named[X.lords[1].weapon]=nil clear() M.giveOwed() check('the treasure comes before the gifts',has(X.lords[1].weapon) and said 'Talk to the Warden again') h.pack={}
    for _=1,G.SLOTS-2 do h.pack[#h.pack+1]=G.item('dagger',1,{mat='iron'}) end M.giveGifts() check('a full pack',#M.gifts()==2 and said 'keeps the rest') again() check('the save keeps the rest',#M.gifts()==2)
    h.pack={} M.giveGifts() check('the rest',#M.gifts()==0 and #h.pack==2) again() clear() run(.1) check('no second gift',#M.gifts()==0 and not said 'Warden')
  end

  -- The armour of a steed -----------------------------------------------------------------------
  do
    start() local slot=X.slot.steed check('no place without a steed',not slot.shown(h)) h.pets={{mob='wolf',name='Wolf'}} check('a wolf carries nobody',not slot.shown(h) or X.creatures.wolf.ride) h.pets={{mob='horse',name='Horse'}} check('a place for the horse',slot.shown(h)) h.pets={}
    local own=h.steeds h.steeds={horse={mob='horse',hp=40}} check('a steed that waits',slot.shown(h)) h.steeds=own
    local pet={mob='horse',name='Horse'} h.pets={pet} local m=G.callPet(pet,h.x+1,h.y) local orc=foe('orc',2)
    local function hurt() m.hp=m.max return G.hurt(m,20,orc,{quiet=true}) end
    local plain=hurt() local it=G.item('barding',1,{mat='iron'}) G.add(it) M.equip(it) check('30 percent less',near(hurt(),plain*.7) and said 'wears the barding')
    it.mat='frost' it.q=2 check('never more than half',near(hurt(),plain*(1-min(.5,.3*1.22*1.24)))) it.q=nil it.mat='copper' check('copper',near(hurt(),plain*.73)) it.mat='iron' it.wear=100 check('a worn-out barding',near(hurt(),plain*.88)) it.wear=nil
    local dog={mob='wolf',name='Wolf'} local w=G.callPet(dog,h.x,h.y+1) if not w.def.ride then w.hp=w.max local a=G.hurt(w,10,orc,{quiet=true}) h.gear.steed=nil w.hp=w.max check('only for the steed',near(G.hurt(w,10,orc,{quiet=true}),a)) h.gear.steed=it end
    h.steed='white_bear' check('only for the chosen steed',near(hurt(),plain)) h.steed='horse' check('the chosen steed',near(hurt(),plain*.7)) h.steed=nil
    for _=1,6000 do hurt() end check('the barding wears down',it.wear and it.wear>40 and it.wear<=100,it.wear) it.wear=nil
    -- A heavy blow throws the rider half as often.
    local function falls() local n=0 for _=1,600 do h.mount,h.mountPet,h.fling,h.air=1,nil,nil,0 if G.throwRider(1,0) then n=n+1 end h.mount,h.fling=nil,nil end return n end
    local n=falls() check('a firm seat',n>250 and n<350,n) it.wear=100 n=falls() check('a worn-out barding holds less',n>430 and n<530,n) h.gear.steed=nil check('no barding',falls()==600) h.gear.steed=it it.wear=30
    again() check('the save keeps the barding',h.gear.steed and h.gear.steed.id=='barding' and h.gear.steed.wear==30) local cost,l=M.repairCost() check('a smith repairs it',#l>=1 and cost>0)
    check('the stable trades it',M.buys('stable',h.gear.steed) and M.buys('smith',h.gear.steed) and not M.buys('stable',G.item('plate')))
  end

  -- The deep ores and their metals ----------------------------------------------------------------
  for _,m in ipairs(pack.metals) do
    start() local ore=m.id..'_ore'
    check('row of '..m.id,X.metal[m.id]==m and X.metals[m.n]==m and m.n>5 and X.items[ore] and X.items[m.id] and D.things[m.id..'_rock'].ore==ore and D.things[m.id..'_rock'].glint)
    local function shown() local r for _,q in ipairs(M.recipes 'forge') do if q.id==m.id then r=q end end return r end
    check(m.id..' is a secret',not M.knowsMetal(m.id) and not shown())
    G.give('pickaxe') local x,y=math.floor(h.x)+1,math.floor(h.y) World.set(x,y,m.id..'_rock') h.fx,h.fy=1,0
    local f={kind='mine',x=x+.5,y=y+.5,tx=x,ty=y,thing=D.things[m.id..'_rock']}
    local need=X.items[ore].mining h.skills.mining=need-13 clear() M.do_.mine(f) run(2) check('the rock is too hard',G.count(ore)==0 and said 'Mining')
    h.skills.mining=100 h.gather=nil h.cool=0 for _=1,40 do World.set(x,y,m.id..'_rock') if G.count(ore)<4 then M.do_.mine(f) run(2) end end
    check('ore of '..m.id,G.count(ore)>0 and said(m.name..'. A master of the forge') and h.flags['armoury_'..m.id]) check(m.id..' is known',M.knowsMetal(m.id) and shown())
    again() check('the save knows '..m.id,M.knowsMetal(m.id)) h.pack={} check('the hero remembers '..m.id,M.knowsMetal(m.id))
    G.give(ore,40) h.skills.mining,h.skills.smithing=100,100 for _=1,9 do M.make(shown(),nil) end check('ingots of '..m.id,G.count(m.id)>5)
    local r=recipe.longsword G.give(m.id,30) G.give('hide',9) G.give('board',9) local it for _=1,30 do it=M.make(r,m.id) if it then break end end check('a blade of '..m.id,it and it.mat==m.id and G.itemName(it):find(m.name))
    start() G.give(m.id,1) check('an ingot tells the secret too',M.knowsMetal(m.id))
    -- The colours come from the row.
    local hero=require 'hero' wear{G.item('longsword',1,{mat=m.id}),G.item('kite',1,{mat=m.id})} local o=hero.options(h) check('the colours of '..m.id,o.metal==m.hue and o.fit==m.fit and o.streak==m.streak and o.rim==m.hue)
  end
  do
    for _=1,4000 do local it=G.loot(rnd(1,6),rnd(0,3)) check('no rare metal in the finds',not it.mat or not X.metal[it.mat].rare) end
    -- Nightiron cuts a quarter of the armour, skysilver is fast and light.
    start() local m=foe('golem',2) local ar=m.def.ar check('keen',near(G.hurt(m,100,nil,{keen=25}),100*46/(46+ar*.75*1.6)))
    local seen,hurt=nil,G.hurt G.hurt=function(t,n,s,o) if t==m then seen=o end return hurt(t,n,s,o) end wear{G.item('longsword',1,{mat='nightiron'})} m.x,m.y=h.x+1.1,h.y h.fx,h.fy,h.cool=1,0,0 G.attack() for _=1,60 do run(1/30) if seen then break end end G.hurt=hurt check('a blow of nightiron',seen and seen.keen==25)
    wear{G.item('longsword',1,{mat='iron'})} local slow=h.sum.haste or 0 wear{G.item('longsword',1,{mat='skysilver'})} check('skysilver is fast',(h.sum.haste or 0)==slow+6)
    wear{G.item('fluted_plate',1,{mat='skysilver'})} check('light plate',h.slowBy==0) wear{G.item('fluted_plate',1,{mat='frost'})} check('heavy plate',near(h.slowBy,.04)) check('a helm of skysilver gives no haste',(h.sum.haste or 0)==0)
  end

  -- Finds, shops and rare parts ----------------------------------------------------------------------
  do
    start() local found={}
    for _=1,24000 do
      local forced=rnd(0,3) local it=G.loot(rnd(1,6),forced) local d=X.items[it.id] local n=0 for k,v in pairs(it.marks or {}) do n=n+1 if X.slot[d.slot].small then check('half a mark',v<=max(1,X.mark[k][4]/2)) end end
      if X.slot[d.slot].small then found[d.id]=true check('one weak mark on '..d.id,n<=1 and forced<2) end
      check('no set and no steed armour in the finds',(d.sewn or not X.setOf[d.id] or X.setOf[d.id].finds) and d.slot~='steed') found[d.id]=true
    end
    for _,id in ipairs{'gauntlets','greaves','warboots','visored_helm','winged_helm','horned_helm','fluted_plate'} do check('a find: '..id,found[id]) end
    for _=1,600 do local it=G.prize(rnd(3,6),1) check('a prize is never small',not X.slot[X.items[it.id].slot].small and it.q>=1 and it.marks) end
    local mob={npc={},name='x'} local st=M.stock('smith',mob) for _,id in ipairs{'gauntlets','greaves','warboots'} do local some for _,it in ipairs(st) do some=some or it.id==id and it.mat=='iron' end check('the smith sells '..id,some) end
    st=M.stock('stable',{npc={},name='x'}) check('the stable sells barding',st[1].id=='barding')
    -- A failure at the forge keeps the horn, and it wastes a part of the metal.
    start() h.skills.smithing=30 local r=recipe.bale_plate G.give('bale_horn',2) G.give('ember',14) clear() check('the safe part',M.safePart(r)=='bale_horn' and not M.safePart(recipe.plate))
    local ok for _=1,40 do ok=M.make(r) if ok==false then break end G.give('bale_horn',2-G.count 'bale_horn') G.give('ember',14) end check('a failure keeps the horns',ok==false and G.count 'bale_horn'==2 and G.count 'ember'<14 and said 'still whole')
    check('a gem ring keeps its luck',M.safePart(recipe.ring)==nil)
  end

  -- The new gear stays near the old one: the armour of the strongest pieces, and no more than 15 percent less damage.
  do
    local new={} for _,d in ipairs(all) do new[d.id]=true end
    local function strongest(old,ward) local ar=0 for _,s in ipairs(X.slots) do if not s.apart then local best=0 for id,d in pairs(X.items) do if d.slot==s.id and (d.ar or d.kind=='jewel') and not (old and (new[id] or X.setOf[id])) then
      local v=d.ar and G.armour(G.item(id,1,{mat=d.metal and 'frost' or nil,q=not d.named and 2 or nil})) or 0 if ward and not d.named then v=v+(s.small and math.floor(X.mark.ward[4]/2) or X.mark.ward[4]) end best=max(best,v) end end ar=ar+best end end return ar end
    local function part(ar) return 46/(46+ar*1.6) end
    for _,ward in ipairs{false,true} do local a,b=strongest(true,ward),strongest(false,ward) local k=part(b)/part(a) check('at most 15 percent less damage',k<.95 and k>=.85,k) end
    -- The full set of the Warden with its block, when the hero waits behind a tower shield.
    start() h.skills.shields=80 wear{G.item('plate',1,{mat='frost',q=2}),G.item('greathelm',1,{mat='frost',q=2}),G.item('tower_shield',1,{mat='frost',q=2}),G.item('cloak',1,{q=2})} local a=part(h.ar)*(1-.8*(h.block+80*.0032))
    wear(full('warden',G.item('warboots',1,{mat='frost',q=2}),G.item('tower_shield',1,{mat='frost',q=2}),G.item('cloak',1,{q=2}))) local k=part(h.ar)*(1-.8*(h.block+80*.0032))/a check('the Warden set',k<.9 and k>.85,k)
  end

  -- The windows ---------------------------------------------------------------------------------------
  -- The interface loads with a stand-in for LÖVE that answers each call with itself. It draws nothing, but its keys work.
  do
    local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
    local old=love love=stub
    local U=require 'ui'
    -- A picture asks each open window for its rows, and a window keeps them until something changes.
    local function picture() for _,w in ipairs(U.stack) do if w.rows then w.list=w.list or w.rows(w,w.tab) end end end
    local function press(l) for _,b in ipairs(l) do picture() U.press(b) end picture() return U.top() end
    local function row() picture() local w=U.top() return w.list[w.sel] end
    start() h.pets={{mob='horse',name='Horse'}} h.gear={weapon=G.item('longsword',1,{mat='iron'})} G.recalc()
    G.add(G.item 'bale_helm') G.add(G.item('helm',1,{mat='copper'})) G.add(G.item('barding',1,{mat='iron'}))
    U.stack={} U.open('menu',2)
    check('the first place',row().slot=='head' and not row().item)
    check('the window of a slot',press{'a'}.name=='slot' and #U.top().rows()==2 and U.top().rows()[1].item.id=='bale_helm')
    press{'a'} check('the tab is fresh after a change',U.top().name=='menu' and row().item==h.gear.head and h.gear.head.id=='bale_helm')
    press{'y'} check('the worn piece stands first',U.top().name=='slot' and U.top().rows()[1].worn) press{'down','a'} check('another helm',row().item.id=='helm' and has 'bale_helm')
    press{'y','a'} check('take off in the window',U.top().name=='menu' and not row().item and not h.gear.head)
    -- Left and right step between the columns, and at the outer edge they change the tab.
    for _,q in ipairs{{'right','weapon'},{'down','shield'},{'left','body'},{'right','shield'},{'down','cloak'},{'down','ring'},{'down','charm'},{'down','steed'},{'left','feet'},{'right','steed'}} do press{q[1]} check(q[1]..' to '..q[2],row().slot==q[2] and U.top().tab==2,row().slot) end
    check('the next tab',press{'right'}.tab==3) check('the tab before',press{'left'}.tab==2 and press{'left'}.tab==1) U.stack={}
    -- A dead hero changes nothing.
    h.shade=true U.open('slot','head') press{'a'} check('the dead wear nothing new',not h.gear.head) h.shade=nil U.stack={}
    -- Each list shows the marks of an item as pips. The smith has 2 items with marks on most days.
    local seen=0
    for _=1,40 do
      U.open('shop',{role='smith',mob={npc={},name='x'}}) local w=U.top()
      for _,r in ipairs(w.rows(w,1)) do if r.item then local n=0 for _ in pairs(r.item.marks or {}) do n=n+1 end seen=seen+n check('pips in the shop',r.pips==n) end end
      U.stack={}
    end
    check('marks in the shop',seen>20,seen)
    love=old
  end
end
return T
