-- The sprites of the weavers, their houses and fields on the map, and the rules test of the pack weaver.
local T={}
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
local wood,wood2,dark,iron=0x7d5735,0xa07548,0x4c3524,0x5e667a

-- Sprites --------------------------------------------------------------------------------
-- One tile is 22.6 units. x goes to the lower right of the screen, y to the upper right, and z up.
function T.art(k)
  local S,thing,icon,mul,mix,hash=k.S,k.thing,k.icon,k.mul,k.mix,k.hash
  local limb,ball,egg,box,tri,quad,dot=S.limb,S.ball,S.egg,S.box,S.tri,S.quad,S.dot
  local function fine(name,w,h,fn,o) o=o or {} o.density=2 return thing(name,w,h,fn,o) end
  -- Flax: thin stems with blue flowers. The second one has seeds too.
  for v=1,2 do fine('flax_'..v,30,34,function(s)
    for i=1,20 do
      local a,q=i*2.4+v*.7,sqrt(i/20)
      local x,y=cos(a)*q*6.4,sin(a)*q*6.4
      local z=11+hash(i,v,611)*6
      local lx,ly=x+cos(a)*1.8,y+sin(a)*1.8
      limb(s,x,y,0,lx,ly,z,.5,.4,i%3==0 and 0x6f9a4a or 0x89b258)
      if i%2==0 then limb(s,x,y,z*.45,x+cos(a+1)*2.2,y+sin(a+1)*2.2,z*.6,.5,.2,0x9cc468) end
      if v==1 and i%4~=0 or i%3==1 then
        for j=0,4 do local b=j*1.257 ball(s,lx+cos(b)*1.15,ly+sin(b)*1.15,z+.5,.82,j%2==0 and 0x6f9cf0 or 0x5a82dc) end
        ball(s,lx,ly,z+1.1,.55,0xf6e9a0)
      else ball(s,lx,ly,z+.5,.95,0xc8a860) end
    end
  end) end
  -- Three tubs of dye: blue, red and gold. A paddle stands in one, and a wet cloth hangs over the rim of another.
  local brew={0x2f58b0,0xb02a3c,0xe09a1c}
  for v=1,3 do fine('dye_tub_'..v,40,40,function(s)
    local c=brew[v]
    for i=0,13 do local a=i*pi/7 box(s,cos(a)*7.2,sin(a)*7.2,4.6,3.4,1.8,9.2,i%2==0 and wood2 or 0x8f6a48,a+pi/2) end
    for i=0,1 do for j=0,13 do local a,b=j*pi/7,(j+1)*pi/7 limb(s,cos(a)*8.2,sin(a)*8.2,2.4+i*4.8,cos(b)*8.2,sin(b)*8.2,2.4+i*4.8,.5,.5,iron) end end
    egg(s,0,0,8.2,6.4,6.4,.9,c) egg(s,-1.4,1.2,8.8,3.2,2.8,.5,mix(c,0xffffff,.3))
    if v==1 then limb(s,2,-2,7,6,4,20,.8,.7,0xb09a78) limb(s,6,4,20,6.4,4.6,21.4,1.1,.9,0xc8b490)
    elseif v==2 then
      quad(s,{8.6,-3.4,9.6},{8.6,3.4,9.6},{9.8,3.8,2},{9.8,-3,2.6},mul(c,1.12)) quad(s,{5.4,-3.2,9.4},{5.4,3.2,9.4},{8.8,3.4,9.8},{8.8,-3.4,9.8},mix(c,0xffffff,.18))
    else for i=0,4 do local a=i*1.3 ball(s,cos(a)*3.4,sin(a)*3.4,9.2,.9,mix(c,0xffffff,.45)) end end
    egg(s,9.5,-7,.3,3,2.2,.35,mul(c,.8))
  end,{foot=12}) end
  -- Wet cloths on a line between two posts. The line runs along y or along x.
  local wet={{0x9c2430,0xf0a818,0x2c4c96},{0x3e6a2c,0xe8e4dc,0x6e3888}}
  for v=1,2 do fine('cloth_line_'..v,60,62,function(s)
    local function at(u,w,z) if v==1 then return {w or 0,u,z} end return {u,w or 0,z} end
    for d=-1,1,2 do local p=at(d*12,0,0) limb(s,p[1],p[2],0,p[1],p[2],31,1.1,.9,wood) ball(s,p[1],p[2],31.6,1.2,wood2) end
    for i=0,7 do local a,b=-12+i*3,-9+i*3 local z=function(u) return 29-(1-(u/12)^2)*2.2 end local p,q=at(a,0,z(a)),at(b,0,z(b)) limb(s,p[1],p[2],p[3],q[1],q[2],q[3],.35,.35,0xd8c8a0) end
    for i,c in ipairs(wet[v]) do
      local u=-7.6+(i-1)*7.6
      local long=({17,20,15})[i]
      -- Four strips with folds. Light and shade change from strip to strip.
      for j=0,3 do
        local a,b=u-3.1+j*1.55,u-1.55+j*1.55
        local f=j%2==0 and .8 or -.5
        quad(s,at(a,f*.4,27.4),at(b,-f*.4,27.4),at(b,-f+.4,27.4-long+(j%2)),at(a,f+.4,27.4-long+(j+1)%2),mul(c,j%2==0 and 1.08 or .84))
      end
      quad(s,at(u-3.1,.9,27.8),at(u+3.1,.9,27.8),at(u+3.1,.7,25.8),at(u-3.1,.7,25.8),mix(c,0xffffff,.16))
    end
  end,{foot=16}) end
  -- A shelf with rolls of cloth. Each roll shows its round end.
  local rolls={{0xd6433a,0x4a7cd6,0xf0a818,0x68983a,0xa058c4,0xe8e4dc,0x14727a,0xee8264,0x985a30},{0x86b4ee,0x9c2430,0xcfe09c,0xf4cc58,0x2c4c96,0xb0aeb6,0x6e3888,0x22a498,0xf4b8ae}}
  for v=1,2 do fine('cloth_rack_'..v,46,54,function(s)
    box(s,-4,0,15,2,20,30,dark)
    for d=-1,1,2 do box(s,0,d*10,15,9,1.6,30,wood) end
    for z=0,3 do box(s,0,0,.8+z*9.6,9,20,1.5,wood2) end
    for z=0,2 do for i=-1,1 do
      local c=rolls[v][z*3+i+2]
      limb(s,-3,i*5.8,5+z*9.6,5.4,i*5.8,5+z*9.6,2.7,2.7,c) egg(s,5.6,i*5.8,5+z*9.6,.6,2.2,2.2,mix(c,0xffffff,.3)) egg(s,6.1,i*5.8,5+z*9.6,.4,.9,.9,mul(c,.6))
    end end
    -- One end of cloth hangs down.
    quad(s,{6.4,3.2,14},{6.4,8.4,14},{7,8.2,3},{7,3.6,4.4},mul(rolls[v][6],.95))
  end) end

  -- Icons. A pot of dye has a cloth lid, and its paint runs over the rim. A rare dye shines.
  local function own(name,fn) if not k.have('i_'..name) then icon(name,fn) end end
  own('flax',function(s) for i=-2,2 do limb(s,0,i*.5,-6.4,0,i*1.9,1.5,.6,.5,0x7ea650) for j=0,4 do local b=j*1.257 ball(s,.4,i*2.1+cos(b)*1.1,3-abs(i)*.9+sin(b)*1.1,.9,j%2==0 and 0x7aa6f6 or 0x5f88e2) end ball(s,1.6,i*2.1,3-abs(i)*.9,.6,0xf8eca8) end limb(s,1,-2,-3.4,1,2,-3.4,.8,.8,0xd8c090) end)
  own('shears',function(s) S.face(s,0)
    for d=-1,1,2 do limb(s,0,d*.4,-.6,0,d*2.6,6.6,1.15,.25,0xdfe6f2) limb(s,.4,d*.3,-.4,.4,d*2,5,.6,.2,0xffffff) limb(s,0,-d*.4,-.6,0,-d*2.4,-3,.9,.8,iron)
      for i=0,7 do local a,b=i*pi/4,(i+1)*pi/4 limb(s,0,-d*2.9+cos(a)*2,-5+sin(a)*2.1,0,-d*2.9+cos(b)*2,-5+sin(b)*2.1,.75,.75,0x8a3a34) end end
    ball(s,1,0,-.6,.9,0xf0c050) end)
  local function pot(name,c,o)
    own('dye_'..name,function(s)
      egg(s,0,0,-3.4,5.3,5.3,4.1,o and 0x6a5a78 or 0xb98a5e) egg(s,0,0,-5.8,3.6,3.6,1.6,o and 0x4c4058 or 0x8f6644)
      egg(s,0,0,.6,4,4,1.3,o and 0x8a78a0 or 0xd2a878) egg(s,0,0,1.5,3.3,3.3,1,c,o)
      -- The paint runs down on the side of the viewer.
      for i,q in ipairs{{2.2,-3.2,-3.4},{3.7,-1,-5},{4,1.4,-2.4}} do limb(s,q[1],q[2],1,q[1]*1.32,q[2]*1.3,q[3],1.1,.8,c,o) end
      egg(s,-.8,.8,2.1,1.5,1.3,.4,mix(c,0xffffff,.45),o)
      if o then for i,q in ipairs{{0,-3,5.4},{0,2.4,6.8},{0,.2,4.4}} do ball(s,q[1],q[2],q[3],.75,o,true) end end
    end)
  end
  local X=require 'data'
  for _,f in ipairs(X.dyeing) do for i,id in ipairs(f.shades) do local d=X.dyes[id]
    if f.rare then pot(id,d.c,({ember=0xffb04a,night=0xe8ecff,gold=0xfff0a0,frost=0xffffff,silver=0xffffff,spring=0xf4ffb0})[d.finish]) elseif i==3 then pot(f.id,d.c) end
  end end
  if not k.have('sign_tailor') then k.sign('tailor',function(s) limb(s,-3.4,1.8,21,3,1.8,28.6,.8,.5,0xe4e9f4) limb(s,3.4,1.8,21,-3,1.8,28.6,.8,.5,0xe4e9f4) ball(s,-3.8,1.8,20.8,1.5,0xe0584a) ball(s,3.8,1.8,20.8,1.5,0xe0584a) end) end
end

-- The map ----------------------------------------------------------------------------------
-- The three houses: the town, the low corner, the side of the door, and the weaver.
T.houses={
  {town='Rowanmere',x=251,y=250,side='x',wall='timber',roof='tile',name='Una Heddle',look='weaver'},
  {town='Saltmarket',x=398,y=275,side='y',wall='sand',roof='adobe',name='Corin Weft',look='weaver'},
  {town='Gullhaven',x=374,y=397,side='x',wall='timber',roof='tile',name='Pia Selvedge',look='weaver'}
}
function T.world(kit)
  local places,things,floors,at,put,keepout,F,K=kit.places,kit.things,kit.floors,kit.at,kit.put,kit.keepout,kit.F,kit.K
  local function townOf(name) for i,t in ipairs(places.towns) do if t.name==name then return i end end error('No town '..name) end
  for _,q in ipairs(T.houses) do
    local x,y,w,h=q.x,q.y,7,6
    local id=townOf(q.town)
    kit.late('The weaver of '..q.town,x-3,y-2,x+w+2,y+h+3)
    for v=y-1,y+h do for u=x-1,x+w do
      if kit.build[at(u,v)]>0 or things[at(u,v)]>0 and K[things[at(u,v)]].solid or kit.wet(at(u,v)) then error(('The place of the weaver in %s is not free at %d,%d.'):format(q.town,u,v)) end
    end end
    local b=kit.building(x,y,w,h,{wall=q.wall,roof=q.roof,floor='planks',kind='weaver',town=id,side=q.side})
    -- The loom stands at the open end of the counter, so a guest can use it.
    for i,n in ipairs{'cloth_rack','cloth_rack','','dye_tub','loom'} do if n~='' then put(x+i,y+1,n) end end
    for u=x+1,x+4 do put(u,y+2,'counter') end
    put(x+1,y+h-2,'bale')
    kit.person('weaver',q.look,x+3,y+1,{town=id,name=q.name,title='the weaver'})
    -- Outside: the sign, two tubs and a line with wet cloth. They stand on the side of the door and leave the way free.
    local function out(a,c) if q.side=='x' then return b.ox+c,b.oy+a end return b.ox+a,b.oy+c end
    for _,p in ipairs(q.side=='x' and {{1,0,'sign_tailor'},{-2,0,'cloth_line'},{2,0,'dye_tub'},{-3,0,'dye_tub'}} or {{1,0,'sign_tailor'},{3,0,'dye_tub'},{-2,0,'cloth_line'},{-3,0,'dye_tub'}}) do
      local u,v=out(p[1],p[2])
      if kit.free(u,v) and things[at(u,v)]==0 then put(u,v,p[3]) keepout[at(u,v)]=2 end
    end
    -- A bed behind the house: flax and the four herbs of the dyes.
    local bed={'flax','redcap','flax','frostfern','flax','emberbloom','flax','moonbell'}
    for i=0,h-1 do local u,v=x-2,y+i if q.side=='y' then u,v=x+w+1,y+i end
      if kit.free(u,v) and things[at(u,v)]==0 and floors[at(u,v)]==0 and bed[i+1] then floors[at(u,v)]=F.field put(u,v,bed[i+1]) keepout[at(u,v)]=2 end
    end
    kit.settle(x-3,y-2,x+w+2,y+h+3)
  end
  -- Flax grows between the cabbages of the farms around Rowanmere, and cotton on the farms of the south shore.
  local crops={['Hollin Farm']='flax',['Fallow Farm']='flax',['Shorewheat Farm']='cotton',['Kestrel Farm']='cotton'}
  for _,s in ipairs(places.sites) do
    local crop=crops[s.name]
    if crop then
      kit.late(crop..' of '..s.name,s.x+1,s.y+1,s.x+7,s.y+6)
      for j=1,5,2 do for i=1,5,2 do local p=at(s.x+1+i,s.y+1+j) if floors[p]==F.field and things[p]==0 then put(s.x+1+i,s.y+1+j,crop) end end end
    end
  end
end

-- The rules --------------------------------------------------------------------------------
function T.test(kit)
  local G,M,X,World,check,run=kit.G,kit.M,kit.X,kit.World,kit.check,kit.run
  local P=World.places
  local A,R=require 'more.weaver',require 'more.weaver.rules'
  local H,models,Clothes=require 'hero',require 'models',require 'clothes'
  local h
  local function start() kit.new() kit.strong() kit.clean() h=kit.hero() h.pack={} h.gold=5000 G.quiet=60 end
  local function wear(l) h.gear={} for _,v in ipairs(l) do local it=type(v)=='table' and v or G.item(v) h.gear[X.items[it.id].slot]=it end G.recalc() h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam end
  local function again(change) local s=assert(M.parse(M.pack())) if change then change(s) end M.unpack(s) h=G.hero kit.clean() end
  local function has(id) for _,it in ipairs(h.pack) do if it.id==id then return it end end end
  local function said(text) for _,l in ipairs(G.log) do if l[1]:find(text,1,true) then return true end end return false end
  local function clear() for i=#G.log,1,-1 do G.log[i]=nil end end
  local function town(role,id) for _,p in ipairs(P.people) do if p.role==role and (not id or p.town==id) then return p end end end
  local function person(p,x,y) return {npc=p,name=p.name,x=x or h.x+1,y=y or h.y,def={side='calm',speed=1},fx=1,fy=0,hp=9,max=9} end
  local function named(x,y) local n=World.thing[World.at(x,y)] return n>0 and kit.D.things[n].name end
  -- Open windows go into a list. The game itself has no window in this test.
  local opened,open={},nil
  local function watch() open=G.open opened={} G.open=function(name,arg) opened[#opened+1]={name=name,arg=arg} end end
  local function unwatch() G.open=open end

  -- The rows of the clothes ------------------------------------------------------------------
  do
    check('24 clothes',#A.pieces==24)
    local lines={}
    for _,t in ipairs(X.traits) do lines[t[1]]=t[2] end
    for _,r in ipairs(A.pieces) do
      local d=X.items[r[1]]
      check('the item '..r[1],d and d.slot==r[3] and d.sewn and d.value>0)
      check('the weight of '..r[1],d.weight>=1 and d.weight<=3,d.weight)
      check('a form for '..r[1],Clothes.forms[({body='body',legs='shins',over='over',hands='hands',feet='feet',cloak='mantle',head='head'})[r[3]]][d.form])
      local n=0
      for k,v in pairs(r[7]) do n=n+1 check('the property '..k..' of '..r[1],X.powers[k] and type(v)=='number' and lines[k]) end
      check('a use of '..r[1],n>0)
      local recipe for _,q in ipairs(X.recipes) do if q.id==r[1] and q.station=='weave' then recipe=q end end
      check('a recipe for '..r[1],recipe)
      for _,q in ipairs(recipe.parts) do check('the part '..q[1],X.items[q[1]] or X.groups[q[1]]) end
      start() h.skills.carpentry=0 for _,q in ipairs(recipe.parts) do G.give(q[1],q[2]) end
      check('a new hero is not certain to make '..r[1],r[8]<20 or M.chance(recipe)<.99)
      h.skills.carpentry=100 local ok for _=1,6 do if not has(r[1]) then for _,q in ipairs(recipe.parts) do G.give(q[1],q[2]) end M.make(recipe) end end
      check('the loom makes '..r[1],has(r[1]))
    end
    local over=0 for i,s in ipairs(X.slots) do if s.id=='over' then over=i end end check('the place over the shirt',over==3 and #X.slots==12)
    -- A shop has each piece but the circlet.
    local found={} start() for _=1,60 do for _,role in ipairs{'weaver','tailor','elf_weaver'} do for _,it in ipairs(M.stock(role,{npc={}})) do found[it.id]=true end end end
    for _,r in ipairs(A.pieces) do if r[1]~='circlet' then check('a shop sells '..r[1],found[r[1]]) end end
    check('dyed wares',(function() for _=1,20 do for _,it in ipairs(M.stock('weaver',{npc={}})) do if it.dye then return true end end end end)())
  end

  -- Each piece can be worn, dyed, given a look, saved and loaded -----------------------------------
  do
    local shades={} for _,f in ipairs(X.dyeing) do for _,s in ipairs(f.shades) do shades[#shades+1]=s end end
    check('101 shades',#shades==101,#shades)
    for i,r in ipairs(A.pieces) do
      start() wear{} local bare=models.look('human',H.options(h,0))
      local it=G.item(r[1]) G.add(it) M.equip(it)
      check('wear '..r[1],h.gear[r[3]]==it) local plain=models.look('human',H.options(h,0)) check('the figure shows '..r[1],plain~=bare)
      -- A pot of the hero, and then a pot of the weaver.
      local dye=X.dyeing[i%8+1].shades[i%5+1]
      G.give(X.potOf[dye],1) local gold=h.gold check('dye '..r[1],R.dye(it,dye) and it.dye==dye and h.gold==gold-15 and G.count(X.potOf[dye])==0)
      check('the figure shows the dye of '..r[1],models.look('human',H.options(h,0))~=plain)
      check('the same dye again',not R.dye(it,dye) and h.gold==gold-15)
      local other=X.dyeing[(i+3)%8+1].shades[2] check('a dye without a pot',R.dye(it,other) and h.gold==gold-15-35)
      -- The look of another piece for the same place.
      local from for _,q in ipairs(A.pieces) do if q[3]==r[3] and q[1]~=r[1] then from=q[1] end end from=from or 'gauntlets'
      local ar,w,v=G.armour(it),X.items[it.id].weight,G.value(it)
      G.add(G.item(from)) gold=h.gold check('the look for '..r[1],R.look(it,has(from)) and it.guise==from and not has(from) and h.gold==gold-100)
      check('it keeps its values: '..r[1],it.id==r[1] and G.armour(it)==ar and G.value(it)==v and X.items[it.id].weight==w)
      for k,n in pairs(r[7]) do check('it keeps '..k,(h.worn[k] or 0)>=n) end
      R.save(1) again() local q=h.gear[r[3]] check('save and load '..r[1],q and q.id==r[1] and q.dye==other and q.guise==from and q.suit==1)
      check('take the look back',R.plain(q) and not q.guise) check('wash it',R.dye(q,nil) and not q.dye)
    end
    -- Each shade works on metal, leather, cloth, a shield and a weapon.
    start() for _,s in ipairs(shades) do h.gold=500 for _,id in ipairs{'plate','leather','robe','kite','staff'} do local it=G.item(id) G.give(X.potOf[s],1) check(s..' on '..id,R.dye(it,s) and it.dye==s) end end
    -- What the weaver refuses.
    h.pack={} local it=G.item 'tunic' check('a rare dye needs its pot',not R.dye(it,'old_gold') and not it.dye) h.gold=34 check('a dye needs gold',not R.dye(it,'woad1') and h.gold==34)
    h.gold=99 G.add(it) local other=G.item 'robe' G.add(other) check('a look needs gold',not R.look(it,other) and has 'robe') h.gold=500
    check('a ring takes no dye',not R.takes(G.item 'ring') and not R.takes(G.item 'charm') and not R.takes(G.item 'torch') and R.takes(G.item 'kite'))
    -- The dye and the look change what people see, for each item that the weaver accepts.
    local ids={} for id,d in pairs(X.items) do if d.slot then ids[#ids+1]=id end end table.sort(ids)
    local function seen(i) local l={} for k,v in pairs(H.options({style=h.style,gear={[X.items[i.id].slot]=i}},0)) do l[#l+1]=k..'='..tostring(v) end table.sort(l) return table.concat(l,' ') end
    for _,id in ipairs(ids) do local i=G.item(id) if R.takes(i) then local a=seen(i) i.dye='woad3' check('a dye shows on '..id,seen(i)~=a) end end
    for _,id in ipairs(ids) do for _,from in ipairs(ids) do local i=G.item(id) if R.fits(i,G.item(from)) then local a=seen(i) i.guise=from check(id..' looks like '..from,seen(i)~=a) end end end
    check('a sash of the pirates takes no dye',not X.items.pirate_sash or not R.takes(G.item 'pirate_sash'))
    check('two places',not R.look(it,G.item 'cap')) check('not in the pack',not R.look(it,G.item 'robe') and h.gold==500)
    check('two ways to fight',not R.fits(G.item 'longsword',G.item 'staff') and R.fits(G.item 'longsword',G.item 'broadsword'))
    G.add(G.item 'warden_plate') for _,q in ipairs(R.donors(it)) do check('no piece with a name is used up',not X.items[q.id].named) end
    -- A stack gives one piece, and a second look replaces the first.
    check('the second look',R.look(it,other) and it.guise=='robe') G.add(G.item 'doublet') check('a new look',R.look(it,has 'doublet') and it.guise=='doublet')
  end

  -- What the clothes do -----------------------------------------------------------------------------
  do
    start() wear{} local mana,load=h.maxMana,h.maxLoad
    wear{'magecoat','widehat','sash','sandals'} check('the Scholar has more mana',h.maxMana==mana+26+14+8+30,h.maxMana-mana) check('the full set',said('All 4 pieces of the Scholar') or h.worn.flow==50,h.worn.flow)
    local function calm(l) wear(l) h.mana=0 h.x,h.y=G.place(P.towns[1].x,P.towns[1].y+4) run(4) return h.mana end
    local slow,fast=calm{},calm{'sandals'} check('sandals bring mana back',fast>slow*1.05,fast/slow)
    wear{'kilt'} check('a kilt carries more',h.maxLoad==load+20,h.maxLoad-load)
    local it=G.item('plate',1,{mat='iron'})
    wear{} local buy,sell=M.price(it),M.price(it,true)
    wear{'finerobe','featherhat','shortcape','highboots'} check('the Market set pays less',M.price(it)<buy*.84 and M.price(it,true)>sell*1.15) check('the set has 19 percent',h.worn.deal==19,h.worn.deal)
    -- No clothes and no honour let the hero earn from one trader.
    local d=X.items.sash local old=d.deal d.deal=60 G.add(G.item 'sash') wear{'finerobe','featherhat','shortcape','highboots','sash'} for _,v in ipairs{-3000,0,3000} do h.honour=v for _,q in ipairs{'plate','tunic','fabric','dye_old_gold'} do local i=G.item(q) check('no endless trade with '..q,M.price(i,true)<M.price(i),M.price(i,true)..' '..M.price(i)) end end d.deal=old h.honour=0
    wear{'tricorn','softgloves','flowercrown'} h.gear.head=G.item 'tricorn' G.recalc()
    check('a tricorn helps at the water',M.points 'fishing'==h.skills.fishing+12) check('soft gloves help with locks',M.points 'locks'==h.skills.locks+10)
    h.skills.taming=30 wear{} local a=G.tameChance('horse') wear{'flowercrown'} local b=G.tameChance('horse') check('flowers help to tame',b>=a) check('calm',h.worn.calm==10)
    -- The trades.
    local r for _,q in ipairs(X.recipes) do if q.id=='finerobe' then r=q end end
    h.skills.carpentry=40 wear{} local c=M.chance(r) wear{'apron'} check('an apron helps to make things',M.chance(r)>c+.05)
    wear{'apron','strawhat','kilt'} check('the Workday set',h.worn.craft==4+6 and h.worn.thrift==20 and h.worn.reap==1,h.worn.craft)
    h.skills.carpentry=100 local kept=0 for _=1,300 do h.pack={} G.give('flax',4) local q for _,v in ipairs(X.recipes) do if v.id=='fabric' and v.station=='weave' and v.parts[1][1]=='flax' then q=v end end M.make(q) if G.count 'flax'==4 then kept=kept+1 end end
    check('a fifth of the work costs no parts',kept>30 and kept<95,kept)
    -- A tabard makes a job pay more.
    local function job() h.quests={} h.pack={} local q={kind='bring',item='wool',n=1,gold=100,town=1,title='x',text='x',have=0} M.accept(q) G.give('wool',1) local g=h.gold M.finish(q) return h.gold-g end
    wear{} local plain=job() wear{'tabard'} local more=job() check('a tabard earns more',plain==100 and more==115,plain..' '..more)
    -- The clothes of a thief help a master too, although his skill alone reaches the limit of the older rule.
    local function view(l,skill) wear(l) h.skills.stealth=skill h.sneak=true G.clock=720 kit.clean() h.x,h.y=G.place(P.towns[1].x,P.towns[1].y+4)
      local seen=0 for d=0,79 do local m=G.spawn('bandit',h.x+.5+d%16*.1,h.y) m.fx,m.fy=-1,0 m.target,m.alert=nil,0 G.mobs={m} for _=1,30 do G.update(1/30,0,0) end if m.target==h then seen=seen+1 end h.hp=h.max end h.sneak=nil return seen end
    local bare,hidden=view({},100),view({'tunic','trousers','softgloves','hoodcloak'},100) check('a master of stealth gains from the Footpad',hidden<bare,hidden..' '..bare)
    -- The pirates trust the form of a tricorn and a red sash.
    local C=require 'more.captain'
    for _,q in ipairs{{'tricorn','sash',true},{'tricorn',{'sash','madder2'},true},{'tricorn',{'sash','woad2'},false},{{'helm',nil,'tricorn'},'sash',true},{{'tricorn',nil,'strawhat'},'sash',false},{'tricorn',{'tabard',nil,'sash'},true}} do
      local l={} for i=1,2 do local v=q[i] l[i]=type(v)=='table' and G.item(v[1],1,{dye=v[2],guise=v[3]}) or G.item(v) end
      wear(l) check('a disguise for the pirates',C.dressed(h)==q[3],l[1].id..' '..l[2].id)
    end
    check('the hood hides as before',X.items.hood.hide and X.items.hood.hide>0)
    -- A light outfit weighs little, and plate protects more.
    wear{'magecoat','widehat','sash','sandals'} local light=h.load check('light clothes',light<=8,light) local cloth=h.ar wear{G.item('plate',1,{mat='iron'}),G.item('greathelm',1,{mat='iron'})} check('plate protects more',h.ar>cloth*2,cloth..' '..h.ar)
  end

  -- Rare dyes: one of four, and the fourth one is certain -----------------------------------------------
  do
    start() local most,sum,n=0,0,2000
    for _=1,n do local k=0 repeat k=k+1 local it=R.try 'old_gold' until it or k>9 most,sum=math.max(most,k),sum+k end
    check('never more than 4 tries',most==4,most) check('the mean of the tries',abs(sum/n-2.734)<.12,sum/n) check('the book knows it',h.flags.weaver_old_gold==true and not h.flags.weaver_try_old_gold)
    for _,q in ipairs(A.rare) do local d=X.dyes[q.id] check('the dye '..q.id,d.rare and X.items[X.potOf[q.id]] and (q.of and X.creatures[q.of] or q.tide or q.dig)) end
    -- The count goes into the save.
    start() h.flags.weaver_try_frost_white=3 again() check('3 tries in the save',h.flags.weaver_try_frost_white==3) local it=R.try 'frost_white'
    check('the count of the tries lives in the save',it and it.id=='dye_frost_white')
    -- The creatures leave them, but not when somebody else wins.
    for _,q in ipairs(A.rare) do if q.of then
      check(q.of..' comes back, so nobody loses this dye for good',not X.creatures[q.of].lord)
      start() local got=0 for _=1,8 do for _,i in ipairs(G.lootOf({mob=q.of,def=X.creatures[q.of],x=h.x,y=h.y,z=0,name='x'},false) or {}) do if i.id=='dye_'..q.id then got=got+1 end end end check(q.of..' leaves '..q.id,got>=2 and got<=8,got)
    end end
    start() local got=0 for _=1,4 do G.bodies={{name='Chest of the gloom',items={},x=1,y=1}} G.tell('tide','won',{}) if G.bodies[1].items[1] then got=got+1 end end check('the tide leaves Deep Night',got>=1)
    G.bodies={{name='Chest of the gloom',items={}}} G.tell('tide','lost',{}) check('a lost tide leaves nothing',#G.bodies[1].items==0)
    got=0 for _=1,4 do local l={} G.tell('treasure',l,2) if l[1] then got=got+1 end end check('a treasure chest holds Old Gold',got>=1)
  end

  -- Outfits ----------------------------------------------------------------------------------------------------
  do
    start() check('nothing to change',not R.swap())
    wear{G.item('plate',1,{mat='iron'}),G.item('helm',1,{mat='iron'}),G.item('longsword',1,{mat='iron'}),G.item('kite',1,{mat='iron'}),'ring'}
    local ring=h.gear.ring check('save the first',R.save(1) and h.flags.weaver_suit1==5 and R.wears()==1) check('the other place is empty',not R.wear(2))
    for _,s in ipairs{'body','head','weapon','shield'} do G.add(h.gear[s]) h.gear[s]=nil end
    for _,id in ipairs{'magecoat','widehat','sash','sandals','staff'} do local it=G.item(id) h.gear[X.items[id].slot]=it end G.recalc()
    check('save the second',R.save(2) and h.flags.weaver_suit2==6) check('one ring belongs to both',ring.suit==3)
    local n=#h.pack
    check('one action',R.swap() and h.gear.body.id=='plate' and h.gear.shield.id=='kite' and not h.gear.over and not h.gear.feet and h.gear.ring==ring) check('nothing is lost',#h.pack==n+1 and has 'magecoat' and has 'sash') check('it is worn',R.wears()==1)
    check('and back',R.swap() and h.gear.body.id=='magecoat' and not h.gear.shield and has 'kite') check('worn already',not R.wear(2))
    again() G.quiet=60 check('after a load',R.wears()==2 and R.swap() and R.wears()==1)
    for _=1,40 do R.swap() end local count=0 for _ in pairs(h.gear) do count=count+1 end check('40 changes lose nothing',count+#h.pack==5+5,count+#h.pack)
    G.quiet=2 local b=h.gear.body check('not in a fight',not R.swap() and h.gear.body==b) G.quiet=60 h.shade=true check('not as a shade',not R.swap()) h.shade=nil
    -- A piece that is gone stays away, and the rest changes.
    if R.wears()==1 then R.swap() end for i=#h.pack,1,-1 do if h.pack[i].id=='helm' then table.remove(h.pack,i) end end clear() check('a piece is missing',R.wear(1) and not h.gear.head and h.gear.body.id=='plate' and said('One piece is not in your pack'))
    -- A full pack stops the change. A torch and the armour of a steed stay out of it.
    R.swap() h.gear={body=h.gear.body} G.recalc() h.pack={} for i=1,G.SLOTS do h.pack[i]=G.item 'cap' end h.pack[1]=G.item 'plate' h.pack[1].suit=1 h.flags.weaver_suit1=1 h.gear.body.suit=2 h.gear.head=G.item 'hood' G.recalc() check('a full pack',not R.wear(1) and h.gear.head.id=='hood' and #h.pack==G.SLOTS)
    start() wear{'tunic','torch',G.item('barding',1,{mat='iron'})} check('no torch and no steed',R.save(1) and h.flags.weaver_suit1==1 and not h.gear.shield.suit and not h.gear.steed.suit)
    G.add(G.item('robe')) local it=has 'robe' M.equip(it) R.save(2) R.swap() check('the steed keeps its armour',h.gear.steed and h.gear.shield and h.gear.body.id=='tunic')
    -- A sold copy belongs to no outfit.
    local c=G.copy(h.gear.body) check('a copy',c.id=='tunic' and not c.suit and c.n==1)
    -- Wrong numbers in a save disappear.
    G.add(G.item 'cap') again(function(s) s.hero.pack[1].suit=9 end) check('a wrong mark of an outfit',(function() for _,i in ipairs(h.pack) do if i.suit==9 then return false end end return true end)())
  end

  -- Jobs in a colour -----------------------------------------------------------------------------------------------
  do
    start() local towns,seen=0,0 for t=1,#P.towns do if R.towns[t] then towns=towns+1 end end check('5 towns have a weaver',towns==5,towns)
    for t in pairs(R.towns) do for d=0,8 do
      G.clock=d*G.DAY+600 local l=M.jobs(t) local q=l[#l] check('the last job asks for a colour',q.kind=='bring' and q.dye and X.family[q.dye] and #l>=1 and M.jobs(t)==l and M.jobs(t)[#l]==q) seen=seen+1
      if d<2 then
        h.quests,h.pack={}, {} check('take it',M.accept(q)~=false) local f=X.family[q.dye]
        G.add(G.item(q.item)) check('without a dye it does not count',not M.ready(q))
        local wrong=X.dyeing[f.id=='madder' and 2 or 1].shades[1] h.pack[1].dye=wrong check('another colour does not count',not M.ready(q))
        again() q=h.quests[1] check('the job lives in the save',q and q.dye==f.id) G.add(G.item(q.item,1,{dye=f.shades[4]})) check('each shade counts',M.ready(q))
        h.done=0 local g=h.gold M.finish(q) check('it takes the right one',h.gold>g and #h.pack==1 and h.pack[1].dye==wrong and h.flags.weaver_job)
        -- The cheapest piece goes to the board.
        local fine=G.item(q.item,1,{dye=f.shades[1],q=2,marks={wit=5}}) h.pack={G.item(q.item,1,{dye=f.shades[2]}),fine} h.quests={} q.taken=nil M.accept(q) M.finish(q) check('a piece with marks stays',#h.pack==1 and h.pack[1]==fine)
      end
    end end
    again(function(s) s.hero.quests={{kind='bring',item='tunic',n=1,dye='nothing',town=1,gold=9,title='x',text='x',have=0}} end) check('a wrong colour in a save',#h.quests==0)
  end

  -- People --------------------------------------------------------------------------------------------------------------
  do
    for _,q in ipairs(T.houses) do
      local p for _,v in ipairs(P.people) do if v.name==q.name then p=v end end
      check(q.name,p and p.role=='weaver' and P.towns[p.town].name==q.town)
      local b for _,v in ipairs(P.buildings) do if v.kind=='weaver' and v.town==p.town then b=v end end
      check('the house of '..q.name,b and World.build[World.at(p.x,p.y)]>0 and p.x>b.x0 and p.x<b.x1+1 and p.y>b.y0 and p.y<b.y1+1)
      local loom,sign,line,tub=0,0,0,0 for y=b.y0-2,b.y1+3 do for x=b.x0-3,b.x1+3 do local n=named(x,y) if n=='loom' then loom=loom+1 elseif n=='sign_tailor' then sign=sign+1 elseif n=='cloth_line' then line=line+1 elseif n=='dye_tub' then tub=tub+1 end end end
      check('the things of '..q.name,loom==1 and sign==1 and line==1 and tub>=2,loom..sign..line..tub)
      -- The hero can walk from the street to the counter and to the loom.
      start() local steps=G.path and G.path(b.ox+.5,b.oy+.5,p.x,p.y+2) check('a way to the counter',steps==nil or steps)
    end
    -- The first talk, the shop, and a letter that comes first.
    start() watch() local p=town 'weaver' M.do_.talk{mob=person(p)} check('a weaver greets a guest',opened[1] and opened[1].name=='say' and h.flags.weaver_met)
    opened[1].arg.done() check('and then opens the shop',opened[2] and opened[2].name=='shop') opened={} M.do_.talk{mob=person(p)} check('later the shop opens at once',opened[1] and opened[1].name=='shop')
    unwatch()
    -- A noble bows to a fine robe once a day.
    local noble=town 'noble' start() wear{'finerobe'} local honour=h.honour M.do_.talk{mob=person(noble)} check('a noble bows',h.honour==honour+6) M.do_.talk{mob=person(noble)} check('once a day',h.honour==honour+6)
    wear{G.item('plate',1,{guise='finerobe'})} h.flags.weaver_noble=nil M.do_.talk{mob=person(noble)} check('a guise is enough for a noble',h.honour==honour+12)
    -- A guard asks a black hood, once a day, and a red one never.
    local guard=town('guard',1) start() watch()
    for _,q in ipairs{{'ash1',true},{'deep_night',true},{'woad1',true},{'madder3',false},{false,false}} do wear{} h.gear.head=G.item('hood',1,{dye=q[1] or nil}) check('a black hood in '..tostring(q[1]),R.blackHood(h)==q[2]) end
    wear{G.item('plate'),G.item('greathelm',1,{guise='hood',dye='ash1'})} check('a helm that looks like a hood',R.blackHood(h)) wear{G.item('hoodcloak',1,{dye='ash1'})} check('a black cloak with a hood',R.blackHood(h))
    local t=P.towns[1] h.x,h.y=G.place(t.x,t.y+4) kit.clean() G.quiet=60 local m=G.person(guard) m.x,m.y=G.place(h.x+2,h.y) G.mobs={m}
    run(2) check('the guard calls',m.asks) check('he stays calm',m.target==nil and m.side~='foe')
    honour=h.honour M.do_.talk{mob=m} check('he asks',opened[#opened] and opened[#opened].name=='say' and opened[#opened].arg.ask) opened[#opened].arg.ask() check('an honest face',h.honour==honour+3)
    m.asks=nil run(2) check('one question a day',not m.asks) h.flags.weaver_hood=nil h.honour=-200 h.gold=8 M.do_.talk{mob=m} opened[#opened].arg.ask() check('a bad name pays what it has',h.gold==0)
    h.flags.weaver_hood=nil h.honour=0 M.do_.talk{mob=m} opened[#opened].arg.no() check('no answer costs honour',h.honour==-2)
    unwatch()
    -- Whoever takes the hood off is free, and whoever walks away loses honour.
    local function call() start() wear{G.item('hoodcloak',1,{dye='ash1'})} h.x,h.y=G.place(t.x,t.y+4) kit.clean() G.quiet=60 m=G.person(guard) m.x,m.y=G.place(h.x+2,h.y) G.mobs={m} run(2) check('a call',m.asks) end
    call() honour=h.honour h.gear.cloak=nil G.recalc() run(1) check('without the hood',not m.asks and h.honour==honour and h.flags.weaver_hood)
    call() honour=h.honour m.x=m.x+20 G.mobs={m} run(1) check('the hero walks away',not m.asks and h.honour==honour-2 and said 'remembers') run(2) check('one time',h.honour==honour-2)
    -- What people say.
    for _,f in ipairs(X.dyeing) do if not f.rare then check('a word for the colour '..f.id,A.words.hues[f.id]) end end
    for form,l in pairs(A.words.notice) do check('a line for '..form,#l>0) local form_ for part,list in pairs(Clothes.forms) do if list[form] then form_=part end end check('the form '..form,form_) end
    for dye,l in pairs(A.words.dyes) do check('a line for the dye '..dye,X.dyes[dye] and #l>0) end
    wear{'flowercrown'} check('a remark',R.remark(h)) wear{} check('no remark',not R.remark(h)) wear{G.item('robe',1,{dye='old_gold'})} check('a rare dye',R.remark(h)=='Is that gold? Do you sleep in it?')
  end

  -- The fields and the sheep ------------------------------------------------------------------------------------------------
  do
    local flax,cotton=0,0 for y=0,511 do for x=0,511 do local n=named(x,y) if n=='flax' then flax=flax+1 elseif n=='cotton' then cotton=cotton+1 end end end
    check('flax grows',flax>=26,flax) check('cotton grows',cotton>=18,cotton)
    start() kit.clean() local s=G.spawn('sheep',h.x+1.2,h.y) G.spawnT=1e9
    run(.1) M.do_.weaver_shear{mob=s} run(4) local wool=G.count 'wool' check('wool without a kill',wool>=2 and wool<=3 and not s.dead and (s.shorn or 0)>G.time,wool)
    check('a sheep without wool',s.look==G.look 'sheep_shorn') s.shorn=G.time run(.5) check('the wool grows back',s.look==G.look 'sheep' and not s.fleece)
  end

  -- The book ------------------------------------------------------------------------------------------------------------------
  do
    local page for _,q in ipairs(X.book) do if q.id=='weaver' then page=q end end
    check('a page in the book',page and #page.rows==12) start() for _,r in ipairs(page.rows) do check('open: '..r.id,r.have(h)==false) end
    h.flags.weaver_job,h.flags.weaver_look,h.flags.armoury_scholar=true,true,true for _,q in ipairs(A.rare) do h.flags['weaver_'..q.id]=true end local n=0 for _,r in ipairs(page.rows) do if r.have(h) then n=n+1 end end check('done',n==9,n)
  end

  -- The windows ------------------------------------------------------------------------------------------------------------------
  do
    local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
    local old=love love=stub
    local U=require 'ui'
    start() wear{G.item('plate',1,{mat='iron'})} G.add(G.item 'robe') G.add(G.item 'cap') G.give('dye_woad',1) G.give('wool',3)
    U.stack={} U.open('shop',{role='weaver',mob={npc={},name='x'}}) local w=U.top()
    check('the pages of the shop',table.concat(w.tabs,' ')=='Buy Sell Train Dye Look',table.concat(w.tabs,' '))
    local rows=w.rows(w,4) check('things for a dye',#rows==4 and rows[1].hair and rows[2].item==h.gear.body) rows=w.rows(w,5) check('things for a look',#rows==1 and rows[1].item==h.gear.body,#rows)
    U.open('dye',h.gear.body) w=U.top() for _=1,5 do U.press 'down' end check('a shade below the cursor',w.dye()) U.press 'right' U.press 'r1' U.press 'x' local id=w.dye() local gold=h.gold U.press 'a' check('dye in the window',h.gear.body.dye==id and h.gold<gold) U.press 'b' check('back to the shop',U.top().name=='shop')
    -- The hair: a cut, a beard, a natural colour and a dye with a pot, with a price for each change.
    h.style.cut,h.style.beard,h.style.hair,h.style.hue=1,1,1,nil U.open 'hair' w=U.top() gold=h.gold U.press 'a' check('nothing to pay',h.gold==gold)
    U.press 'right' U.press 'down' U.press 'r1' U.press 'a' check('a cut and a beard',h.style.cut==2 and h.style.beard==2 and h.gold==gold-R.CUT-R.BEARD)
    U.press 'down' U.press 'down' gold=h.gold U.press 'a' check('a natural colour',h.style.hair==2 and not h.style.hue and h.gold==gold-R.SHADE)
    w.board:find(function(c) return c.id=='lime3' end) U.press 'left' U.press 'right' G.give(X.potOf.lime3,1) gold=h.gold U.press 'a' check('a bright dye for the hair',h.style.hue=='lime3' and h.gold==gold-R.DYE and G.count(X.potOf.lime3)==0,h.style.hue)
    w.board:find(function(c) return c.rare end) U.press 'down' gold=h.gold U.press 'a' check('a rare dye needs its pot',h.style.hue=='lime3' and h.gold==gold)
    h.gold=0 w.board:find(function(c) return c.plain==1 end) U.press 'down' U.press 'a' check('the hair needs gold',h.style.hue=='lime3') h.gold=gold U.press 'b' check('back to the shop from the hair',U.top().name=='shop')
    again() check('the hair in a save',h.style.hue=='lime3' and h.style.cut==2) U.stack={} U.open('shop',{role='weaver',mob={npc={},name='x'}})
    U.open('look',h.gear.body) U.press 'a' U.press 'b' check('no is no',not h.gear.body.guise) U.press 'a' U.press 'a' check('a look in the window',h.gear.body.guise=='robe') U.press 'a' check('and back',not h.gear.body.guise) U.press 'b' U.stack={}
    U.open('menu',2) U.press 'l2' check('the window of the outfits',U.top().name=='outfits') U.press 'a' U.press 'right' h.gear.body=G.item 'tunic' U.press 'a' check('two outfits',h.flags.weaver_suit1 and h.flags.weaver_suit2) U.press 'b' check('the menu again',U.top().name=='menu') U.stack={}
    local names={} for _,k in ipairs(U.craftList('weave')) do names[#names+1]=k.name end check('the lists of the loom',table.concat(names,' ')=='Goods Clothes Hats Cloaks',table.concat(names,' ')) U.stack={}
    love=old
  end
  -- A save of an older game has none of this, and it stays playable.
  start() again(function(s) for k in pairs(s.hero and s.hero.flags or {}) do s.hero.flags[k]=nil end end) run(1) check('an old save',not R.wears() and not R.swap())
end
return T
