-- Generate the Thornkeep world: land, towns, roads, dungeons and spawn points.
-- Run from the repository root: luajit scripts/make-thornkeep-world.lua [preview.ppm]
-- scripts/test-thornkeep-world.lua sets TRIAL={out=folder,world=function} first. Then the files go to that folder, and the
-- function builds as the last pack.
local ffi=require 'ffi'
local dir='games/thornkeep/'
local trial=rawget(_G,'TRIAL')
package.path=dir..'?.lua;'..package.path
local D=require 'defs'
local W,H,LAND=D.W,D.H,D.LAND
local floor,min,max,abs,sqrt,sin,cos=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos
local T,F,K=D.t,D.f,D.things
math.randomseed(7741)
local rnd=math.random
local function pick(t) return t[rnd(#t)] end
local function layer() return ffi.new('uint8_t[?]',W*H) end
-- A thing has two bytes, because the game has more than 255 of them.
local terrain,height,floors,things,region,build=layer(),layer(),layer(),ffi.new('uint16_t[?]',W*H),layer(),layer()
local deck=layer()          -- The heights of the corners of decks. kit.deck in builder.lua writes them.
local keepout=layer()
local function at(x,y) return y*W+x end
-- The first land fills the first LAND columns. The packs may use all columns.
local east=LAND
local function inside(x,y) return x>=2 and y>=2 and x<east-2 and y<LAND-2 end
local function put(x,y,name) things[at(x,y)]=type(name)=='string' and assert(K[name],name).id or name or 0 end
-- The content packs come after the first land. From then on kit.field levels the ground, so a new place keeps its height.
local kit
local places={towns={},buildings={},people={},spawns={},arches={},dungeons={},chests={},digs={},sites={},signs={}}

-- Noise.
local function hash(x,y,s) local n=sin(x*127.1+y*311.7+s*74.7)*43758.5453 return n-floor(n) end
local function noise(x,y,s)
  local i,j=floor(x),floor(y) local u,v=x-i,y-j
  u,v=u*u*(3-2*u),v*v*(3-2*v)
  local a,b=hash(i,j,s),hash(i+1,j,s) local c,d=hash(i,j+1,s),hash(i+1,j+1,s)
  a=a+(b-a)*u c=c+(d-c)*u
  return a+(c-a)*v
end
local function fbm(x,y,s) return noise(x,y,s)*.5+noise(x*2.03,y*2.03,s+1)*.27+noise(x*4.1,y*4.1,s+2)*.15+noise(x*8.3,y*8.3,s+3)*.08 end

-- Regions. North is the corner with small x and y. East has large x and small y.
local R={
  {name='Briar Vale',x=262,y=258,ground='grass',mount=.0,danger=1},
  {name='Copper Pass',x=270,y=118,ground='rock',mount=.62,danger=2},
  {name='Night Fen',x=232,y=404,ground='mud',mount=0,danger=3},
  {name='Frostmark',x=118,y=112,ground='snow',mount=.42,danger=3},
  {name='Ash Wall',x=398,y=132,ground='ash',mount=.4,danger=4},
  {name='The Blight',x=80,y=214,ground='blight',mount=.3,danger=5},
  {name='Elder Weald',x=112,y=336,ground='forest',mount=.05,danger=2},
  {name='Amber Reach',x=406,y=276,ground='sand',mount=.16,danger=3},
  {name='Gull Shore',x=374,y=398,ground='grass',mount=0,danger=1},
  {name='Sunder Isle',x=462,y=48,ground='ash',mount=.3,danger=5,isle=34},
  {name='Lantern Isles',x=58,y=458,ground='grass',mount=0,danger=2,isle=36},
  {name='Pearl Cay',x=462,y=462,ground='sand',mount=0,danger=2,isle=28}
}
places.regions={}
for i,r in ipairs(R) do places.regions[i]={name=r.name,danger=r.danger} end
local rid=layer()
local hf=ffi.new('float[?]',W*H)
for y=0,LAND-1 do for x=0,LAND-1 do
  local i=at(x,y)
  local wx,wy=x+(fbm(x/46,y/46,11)-.5)*64,y+(fbm(x/46,y/46,21)-.5)*64
  local best,second,id=1e9,1e9,1
  for k,r in ipairs(R) do
    local d=sqrt((wx-r.x)^2+(wy-r.y)^2)*(r.isle and 1.6 or 1)
    if d<best then second=best best,id=d,k elseif d<second then second=d end
  end
  local r=R[id]
  local coast=fbm(x/38,y/38,31)-.5
  local dx,dy=abs(x-252)/206,abs(y-256)/206
  local land=1-(dx^2.7+dy^2.7)+coast*.75
  if r.isle then land=1.02-sqrt((x-r.x)^2+(y-r.y)^2)/r.isle+coast*.8 elseif land<0 then
    for _,q in ipairs(R) do if q.isle then land=max(land,1.02-sqrt((x-q.x)^2+(y-q.y)^2)/q.isle+coast*.8) end end
  end
  local lake=fbm(x/24,y/24,41)
  if id==3 then land=min(land,(.71-lake)*2+.05) elseif id~=8 and id~=5 then land=min(land,(.8-lake)*2) end
  rid[i],region[i]=id,id
  if land<=0 then
    terrain[i]=id==3 and land>-.5 and T.murk or T.water hf[i]=8
  else
    local edge=min(1,land*5)
    local hill=(fbm(x/30,y/30,51)-.35)*16
    local ridge=1-abs(fbm(x/34,y/34,61)-.5)*2
    local border=min(1,(second-best)/26)
    local m=max(0,ridge*(.72+r.mount*.5)*(.35+.65*border)+fbm(x/12,y/12,71)*.24-.92+r.mount*.28)
    if r.mount<=0.05 then m=max(0,m-.12) end
    hf[i]=10+max(0,hill)*edge+min(42,m*230)*edge
    local g=r.ground
    local n=fbm(x/18,y/18,81)
    if land<.09 and id~=4 and id~=6 and id~=5 then g='sand' elseif land<.05 then g=id==5 and 'ash' or 'rock' end
    if g=='grass' and n>.57 then g='forest' elseif g=='grass' and n<.36 then g='dry' end
    if g=='forest' and n<.4 then g='grass' end
    if g=='rock' and id==2 and n<.56 then g=n<.4 and 'dry' or 'grass' end
    if g=='sand' and id==8 and n>.64 then g='dry' end
    if g=='mud' and n>.52 then g='grass' end
    if g=='snow' and n>.72 and land<.4 then g='ice' end
    if g=='ash' and n>.7 and id==5 then terrain[i]=T.lava hf[i]=9 g=nil end
    if g then terrain[i]=T[g] end
  end
end end
-- Open sea fills the columns behind the first land.
for y=0,LAND-1 do for x=LAND,W-1 do local i=at(x,y) terrain[i],hf[i]=T.water,8 end end
-- Limit the slope so that cliffs stay readable.
local function relax(limit)
  for pass=1,3 do
    for y=1,LAND-2 do for x=1,LAND-2 do local i=at(x,y) local m=min(hf[i-1],hf[i-W],hf[i-W-1]+limit*.4)+limit if hf[i]>m then hf[i]=m end end end
    for y=LAND-2,1,-1 do for x=LAND-2,1,-1 do local i=at(x,y) local m=min(hf[i+1],hf[i+W],hf[i+W+1]+limit*.4)+limit if hf[i]>m then hf[i]=m end end end
  end
end
relax(8)
local liquids={} for name in pairs(D.wet) do liquids[T[name]]=true end
local function wet(i) return liquids[terrain[i]]==true end
local function flatten(cx,cy,r,ground,soft)
  if kit then return kit.field(cx,cy,r,{ground=ground,soft=soft,square=true}) end
  local sum,n=0,0
  for y=cy-r,cy+r do for x=cx-r,cx+r do if inside(x,y) then sum=sum+max(11,min(20,hf[at(x,y)])) n=n+1 end end end
  local base=floor(sum/n)
  local e=soft or 9
  for y=cy-r-e,cy+r+e do for x=cx-r-e,cx+r+e do if inside(x,y) then
    local d=max(0,max(abs(x-cx),abs(y-cy))-r)/e
    local i=at(x,y)
    if d<1 then
      local u=d*d*(3-2*d)
      if wet(i) and d<.55 then terrain[i]=T[ground] end
      if not wet(i) then hf[i]=base+(hf[i]-base)*u end
      if d==0 and ground then terrain[i]=T[ground] end
    end
  end end end
  return base
end

-- Buildings.
local function building(x0,y0,w,h,o)
  local b={x0=x0,y0=y0,x1=x0+w-1,y1=y0+h-1,roof=o.roof,wall=o.wall,kind=o.kind,town=o.town}
  places.buildings[#places.buildings+1]=b
  local id=#places.buildings
  assert(id<200,'Too many buildings')
  local base=hf[at(x0,y0)]
  for y=y0,b.y1+1 do for x=x0,b.x1+1 do hf[at(x,y)]=base end end
  for y=y0,b.y1 do for x=x0,b.x1 do
    local i=at(x,y)
    build[i],floors[i],things[i],keepout[i]=id,F[o.floor or 'planks'],0,2
    local edge=x==x0 or y==y0 or x==b.x1 or y==b.y1
    if edge then
      local corner=(x==x0 or x==b.x1) and (y==y0 or y==b.y1)
      local win=not corner and (x+y)%2==0 and K['win_'..o.wall]
      put(x,y,(win and 'win_' or 'wall_')..o.wall)
    end
  end end
  -- Doors face the viewer, on the low side of x or y.
  local dx,dy
  if o.side=='x' then dx,dy=b.x1,y0+floor(h/2) else dx,dy=x0+floor(w/2),b.y1 end
  put(dx,dy,'door_'..o.wall)
  b.dx,b.dy=dx,dy
  local ox,oy=dx+(o.side=='x' and 1 or 0),dy+(o.side=='x' and 0 or 1)
  b.ox,b.oy=ox,oy
  keepout[at(ox,oy)]=2
  return b
end
local first={'Alda','Bram','Corin','Dagny','Edda','Fenn','Greta','Hale','Isa','Joss','Kell','Linnea','Marek','Nessa','Orin','Petra','Quill','Runa','Sten','Tove','Ulf','Vera','Wren','Yrsa','Zeb','Asta','Birk','Cato','Dova','Eskil','Frida','Gorm','Hedda','Ivo','Jorun','Kettil','Lova','Magni','Nils','Odell','Pia','Rolf','Sigga','Tarn','Una','Vidar','Willa','Ylva','Arlo','Bea'}
local last={'Ashby','Bracken','Coldwell','Dunmore','Elderby','Fallow','Garrow','Hollin','Ironwood','Kestrel','Larkham','Mossley','Nettle','Oakes','Pike','Quarry','Reed','Stone','Thorne','Underhill','Vane','Wick','Yarrow','Marsh','Brook','Fell'}
local used={}
-- A town of a pack can bring its own names and its own looks for the roles.
local called,dress={},{}
local function name()
  if #called>0 then return table.remove(called,1) end
  local a,b
  for k=1,99 do
    -- When somebody has the name already, the first land draws again. A pack takes the next last name, because one draw more would
    -- change the rest of its town.
    if k==1 or not kit then a,b=rnd(#first),rnd(#last) else b=b%#last+1 end
    local n=first[a]..' '..last[b]
    if not used[n] then used[n]=true return n end
  end
  return first[a]
end
local function person(role,look,x,y,o)
  o=o or {}
  local own=dress[role] or dress[look]
  if own then look=type(own)=='table' and pick(own) or own end
  local p={role=role,look=look,x=x+.5,y=y+.5,name=o.name or name(),town=o.town,roam=o.roam,title=o.title}
  places.people[#places.people+1]=p
  return p
end
-- Furniture goes along the back walls, which stay visible from the camera side.
local function furnish(b,town,lord)
  local x0,y0,x1,y1=b.x0+1,b.y0+1,b.x1-1,b.y1-1
  local k=b.kind
  local mx,my=floor((x0+x1)/2),floor((y0+y1)/2)
  local function back(list) local x=x0 for _,n in ipairs(list) do if x<=x1 then if n~='' then put(x,y0,n) end x=x+1 end end end
  local function counter(role,look,title)
    for x=x0,x1-1 do if not (b.dx==x and b.dy==b.y1 and my+1==y1) then put(x,my,'counter') end end
    put(x0,my,'counter')
    person(role,look,mx,my-1,{town=town,title=title})
  end
  if k=='smith' then back{'shelf','','anvil','forge'} counter('smith','smith','the smith') put(x1,y1,'barrel')
  elseif k=='bow' then back{'shelf','bench','','crate'} counter('bow','ranger','the bowyer')
  elseif k=='mage' then back{'shelf','cauldron','','shelf','candles'} counter('mage','mage','the spellwright')
  elseif k=='heal' then back{'shelf','bed','','altar'} counter('heal','healer','the healer')
  elseif k=='inn' then back{'barrel','barrel','','hearth','shelf'} counter('inn','keeper','the innkeeper') put(x1,y1,'table') put(x0,y1,'bed')
  elseif k=='bank' then back{'strongbox','strongbox','','strongbox','strongbox'} counter('bank','banker','the banker')
  elseif k=='stable' then back{'hay','hay','trough','','hay'} person('stable','farmer',mx,my,{town=town,title='the stablehand'}) put(x1,y1,'barrel')
  elseif k=='goods' then back{'shelf','crate','','barrel','crate'} counter('goods','merchant','the trader')
  elseif k=='hall' then
    for x=mx-1,mx+1 do for y=y0,y1 do floors[at(x,y)]=F.carpet end end
    put(mx,y0,'throne') put(mx-3,y0,'banner') put(mx+3,y0,'banner') put(x0,y0,'brazier') put(x1,y0,'brazier') put(x0,y1,'brazier') put(x1,y1,'brazier')
    for y=y0+3,y1-1,3 do put(mx-3,y,'pillar') put(mx+3,y,'pillar') end
    lord=lord or {role='warden',look='warden',name='Isolde Thorne',title='the Warden'}
    person(lord.role,lord.look,mx,y0+1,{town=town,name=lord.name,title=lord.title}) person('noble','noble',mx+2,y0+2,{town=town,title='of the court',roam=2})
    person('guard','knight',mx-2,y1-1,{town=town,title='the hall guard'}) person('guard','knight',mx+2,y1-1,{town=town,title='the hall guard'})
  else back{rnd()<.5 and 'bed' or 'hearth',rnd()<.5 and 'shelf' or 'barrel','',rnd()<.5 and 'hearth' or 'bed'} put(x1,y1,'table') if x1-1>x0 then put(x1-1,y1,'chair') end
    if rnd()<.8 then
      -- Rowanmere residents start on the market streets outside their homes.
      if town==1 then
        if mx<262 then mx,my=260,254 else mx,my=265,261 end
      end
      person('folk',pick{'farmer','weaver','keeper','merchant','sailor'},mx,my,{town=town,roam=9})
    end
  end
  -- Keep the way to the door open.
  local ix,iy=b.dx-(b.dx==b.x1 and 1 or 0),b.dy-(b.dy==b.y1 and 1 or 0)
  things[at(ix,iy)]=0
end
local function trees(n,x0,y0,x1,y1,list)
  for _=1,n do local x,y=rnd(x0,x1),rnd(y0,y1) local i=at(x,y) if inside(x,y) and things[i]==0 and keepout[i]==0 and floors[i]==0 and not wet(i) then put(x,y,pick(list)) end end
end

local towns={
  {'Rowanmere',262,262,wall='stone',roof='tile',ground='grass',pave='cobble',homes=6,hall={},centre='fountain',ring='stone',r=27,shops={'smith','bow','mage','heal','inn','bank','stable','goods'},trees={'oak','birch','flowers'},blurb='The capital of the vale'},
  {'Copperholt',250,142,wall='stone',roof='slate',ground='dry',pave='cobble',homes=4,r=21,shops={'smith','smith','inn','bank','goods','heal'},trees={'pine','boulder'},blurb='A town of miners and smiths'},
  {'Fenwatch',246,376,wall='log',roof='thatch',ground='mud',pave='dirt',homes=4,r=21,shops={'mage','heal','inn','goods','bank'},trees={'willow','reeds'},blurb='The last lamps before the fen'},
  {'Whitepike',140,134,wall='log',roof='snowroof',ground='snow',pave='dirt',homes=4,ring='palisade',r=22,shops={'smith','bow','inn','bank','heal','stable'},trees={'snowpine'},blurb='A cold keep on the north road'},
  {'Cinderford',372,166,wall='sand',roof='adobe',ground='ash',pave='rock',homes=3,ring='stone',r=21,shops={'smith','heal','goods','bank','mage'},trees={'ashtree'},blurb='The garrison at the Ash Wall'},
  {'Alderglen',138,318,wall='log',roof='thatch',ground='forest',pave='dirt',homes=5,r=21,shops={'bow','heal','inn','stable','bank','mage'},trees={'oak','birch','fern'},blurb='A village under old boughs'},
  {'Saltmarket',392,286,wall='sand',roof='adobe',ground='sand',pave='sand',homes=5,r=22,shops={'goods','mage','inn','bank','stable','bow'},trees={'palm'},blurb='Traders at the edge of the desert'},
  {'Gullhaven',384,392,wall='timber',roof='tile',ground='grass',pave='cobble',homes=5,r=22,shops={'goods','inn','bank','heal','smith','bow'},trees={'birch','flowers'},blurb='A harbour with boats for sale'}
}
local anchors={}
-- Build a town from a row and return its number. kit.town in scripts/thornkeep/builder.lua explains the fields of a row.
local function makeTown(t)
  local cx,cy,r=t[2],t[3],t.r
  if t.posts then kit.flood(cx,cy,r,t.ground) else flatten(cx,cy,r,t.ground,12) end
  local town={name=t[1],x=cx,y=cy,r=r,blurb=t.blurb,hidden=t.hidden,like=t.like,tune=t.tune,hunts=t.hunts,raiders=t.raiders}
  places.towns[#places.towns+1]=town
  local id=#places.towns
  called,dress=t.names or {},t.looks or {}
  -- The streets of a town on posts are planks above the water, and they are wider.
  local function pave(x,y) local i=at(x,y) if not t.posts then terrain[i]=T[t.pave] elseif build[i]==0 then floors[i]=F.dock end end
  local square,street=t.posts and 53 or 30,t.posts and 2 or 1
  -- A plaza and two crossing streets.
  for y=cy-r,cy+r do for x=cx-r,cx+r do
    local i=at(x,y) region[i]=100+id keepout[i]=1
    local dx,dy=abs(x-cx),abs(y-cy)
    if dx*dx+dy*dy<square or dx<=street or dy<=street then pave(x,y) end
  end end
  put(cx,cy,t.centre or 'well')
  -- Lots fill rings around the plaza. Shops take the near lots.
  local lots={}
  for j=-2,2 do for i=-2,2 do if i~=0 and j~=0 then
    local function edge(k) return ({[-2]=-20,[-1]=-11,[1]=4,[2]=13})[k] end
    lots[#lots+1]={cx+edge(i),cy+edge(j),abs(i)+abs(j)+rnd()*.5,i,j}
  end end end
  table.sort(lots,function(a,b) return a[3]<b[3] end)
  local jobs={}
  for _,s in ipairs(t.shops) do jobs[#jobs+1]=s end
  for _=1,t.homes do jobs[#jobs+1]='home' end
  if t.hall then
    local h=t.hall
    local b=building(cx-6,cy-r+2,13,11,{wall=h.wall or 'stone',roof=h.roof or 'slate',floor=h.floor or 'marble',kind='hall',town=id}) furnish(b,id,h.lord)
    for y=b.y1+1,cy do for x=cx-2,cx+2 do pave(x,y) end end
    town.hall={b.dx,b.dy+2}
  end
  for n,lot in ipairs(lots) do
    local job=jobs[1]
    local w,h=rnd(6,8),rnd(6,7)
    local x0,y0=lot[1]+(lot[4]<0 and 8-w or 0),lot[2]+(lot[5]<0 and 8-h or 0)
    local clear=job~=nil
    for y=y0-1,y0+h do for x=x0-1,x0+w do
      if max(abs(x-cx),abs(y-cy))>r-1 or keepout[at(x,y)]==2 or abs(x-cx)<=1 or abs(y-cy)<=1 or (x-cx)^2+(y-cy)^2<30 or build[at(x,y)]>0 then clear=false end
    end end
    if clear then
      table.remove(jobs,1)
      local shop=job~='home'
      local b=building(x0,y0,w,h,{wall=t.wall,roof=t.roof,floor=job=='bank' and 'marble' or job=='smith' and 'flag' or 'planks',kind=job,town=id,side=rnd()<.5 and 'x' or 'y'})
      furnish(b,id)
      if shop then
        local sx,sy=b.ox+(b.dx==b.x1 and 0 or 1),b.oy+(b.dx==b.x1 and 1 or 0)
        if t.posts then pave(sx,sy) end
        put(sx,sy,'sign_'..job) keepout[at(sx,sy)]=2
        town[job]=town[job] or {b.ox,b.oy}
      end
      -- A path joins the door to the nearest street.
      local x,y=b.ox,b.oy
      local px,py=x,y
      for _=1,30 do
        if abs(x-cx)<=1 or abs(y-cy)<=1 then break end
        if build[at(x,y)]==0 then pave(x,y) pave(x+1,y) pave(x,y+1) pave(x+1,y+1) keepout[at(x,y)]=2 end
        if abs(x-cx)<abs(y-cy) then x=x+(cx>x and 1 or -1) else y=y+(cy>y and 1 or -1) end
        if build[at(x,y)]>0 then x,y=px,py if abs(px-cx)<abs(py-cy) then y=y+(cy>y and 1 or -1) else x=x+(cx>x and 1 or -1) end if build[at(x,y)]>0 then break end end
        px,py=x,y
      end
    end
  end
  assert(#jobs<=t.homes,t[1]..' has no room for '..tostring(jobs[1]))
  for _,q in ipairs({{3,3},{-3,3},{3,-3},{-3,-3}}) do put(cx+q[1]*1,cy+q[2]*1,'lamp') end
  for d=-1,1,2 do for _,q in ipairs({{cx+2,cy+d*(r-7)},{cx+d*(r-7),cy+2}}) do if build[at(q[1],q[2])]==0 then put(q[1],q[2],'lamp') end end end
  put(cx+5,cy-2,'board') town.board={cx+5,cy-2} put(cx-5,cy+3,'stall') put(cx+4,cy+4,'stall') put(cx-4,cy-4,'dummy')
  person('goods','merchant',cx+(t.hall and 3 or -5),cy+4,{town=id,title='the stallholder'})
  person('crier','sailor',cx+(t.hall and 0 or 2),cy+3,{town=id,title='the crier',roam=3})
  for d=-1,1,2 do person('guard','guard',cx+d*(r-4),cy-2,{town=id,title='the guard',roam=4}) person('guard','guard',cx-2,cy+d*(r-4),{town=id,title='the guard',roam=4}) end
  person('adventurer',pick{'knight','huntress','adept','ranger'},cx+3,cy-(t.hall and 11 or 5),{town=id,roam=60}) if id%2==1 then person('adventurer',pick{'knight','huntress','adept'},cx-3,cy+6,{town=id,roam=60}) end
  if t.ring then
    for k=-r,r do for _,q in ipairs({{k,-r},{k,r},{-r,k},{r,k}}) do
      local x,y=cx+q[1],cy+q[2]
      if abs(k)>2 then put(x,y,'wall_'..t.ring) floors[at(x,y)]=t.posts and F.dock or F.flag keepout[at(x,y)]=2 elseif abs(k)==2 then put(x,y,t.ring=='stone' and 'pillar' or 'wall_'..t.ring) keepout[at(x,y)]=2 end
    end end
  end
  trees(26,cx-r+1,cy-r+1,cx+r-1,cy+r-1,t.trees)
  anchors[#anchors+1]={cx,cy}
  called,dress={},{}
  return id
end
for _,t in ipairs(towns) do makeTown(t) end
-- Gullhaven gets piers. The search finds the nearest sea.
local function pier(cx,cy)
  local best,bx,by=1e9
  for y=cy-60,cy+60 do for x=cx-60,cx+60 do if inside(x,y) and terrain[at(x,y)]==T.water and rid[at(x,y)]~=3 then
    local open=true
    for d=0,9 do if not inside(x+d,y) or terrain[at(min(LAND-1,x+d),y)]~=T.water then open=false end end
    local d=(x-cx)^2+(y-cy)^2 if open and d<best then best,bx,by=d,x,y end end end end
  if not bx then return end
  for x=bx-3,bx+7 do for y=by,by+1 do local i=at(x,y) floors[i]=F.dock things[i]=0 keepout[i]=2 end end
  return bx,by
end

-- Outposts and wild sites.
local function clearing(cx,cy,r,ground) flatten(cx,cy,r,ground,7) for y=cy-r,cy+r do for x=cx-r,cx+r do keepout[at(x,y)]=1 things[at(x,y)]=0 end end end
local function spawn(kind,x,y,n,o) o=o or {} places.spawns[#places.spawns+1]={k=kind,x=floor(x),y=floor(y),n=n or 1,t=o.t or 90,lord=o.lord,r=o.r or 4,on=o.on} end
local function chest(x,y,tier) put(x,y,'chest') places.chests[#places.chests+1]={x=x,y=y,tier=tier} end
local sites={
  camp=function(x,y) clearing(x,y,6,'dirt') put(x,y,'campfire') put(x-4,y-2,'tent') put(x+3,y-4,'tent') put(x-3,y+4,'logs') put(x+4,y+3,'banner') chest(x-5,y+2,2) spawn('orc',x+2,y+1,2) spawn('orc_archer',x-2,y+3,1) spawn('orc_shaman',x+1,y-2,1) end,
  bandits=function(x,y) clearing(x,y,5,'dirt') put(x,y,'campfire') put(x-3,y-3,'tent') put(x+3,y+2,'crate') put(x+3,y+3,'barrel') chest(x-4,y+1,2) spawn('bandit',x+2,y,2) spawn('brigand',x-1,y+2,2) end,
  graves=function(x,y) clearing(x,y,7,'blight') for j=-2,2 do for i=-2,2 do if (i+j)%2==0 and rnd()<.85 then put(x+i*3,y+j*3,'grave') end end end put(x,y-1,'deadtree') put(x+1,y+5,'ghostlamp') spawn('skeleton',x+2,y,2) spawn('drowned',x-3,y+2,2) spawn('wraith',x,y+4,1) end,
  ruins=function(x,y,d) clearing(x,y,7,'cobble') for i=-6,6,3 do put(x+i,y-6,rnd()<.7 and 'pillar' or 'rubble') put(x-6,y+i,rnd()<.7 and 'pillar' or 'rubble') end for _=1,8 do put(x+rnd(-5,5),y+rnd(-5,5),'rubble') end put(x,y,'altar') chest(x-3,y-4,d+1) spawn(pick{'golem','skeleton','gargoyle'},x+2,y+2,2) spawn('harpy',x-3,y+1,1) end,
  circle=function(x,y) clearing(x,y,6,'grass') for i=0,7 do put(x+floor(cos(i*.785)*5+.5),y+floor(sin(i*.785)*5+.5),'boulder') end put(x,y,'altar') spawn('wisp',x+1,y+2,2) end,
  farm=function(x,y) clearing(x,y,8,'grass')
    local b=building(x-6,y-6,6,6,{wall='timber',roof='thatch',kind='home',side='y'}) furnish(b)
    for j=0,5 do for i=0,6 do floors[at(x+1+i,y+1+j)]=F.field put(x+1+i,y+1+j,j%2==0 and 'wheat' or (i%2==0 and 'cabbage' or 0)) end end
    for i=-7,-2 do put(x+i,y+7,'fence_x') put(x+i,y+2,i~=-4 and 'fence_x' or 0) end for j=3,6 do put(x-7,y+j,'fence_y') put(x-2,y+j,'fence_y') end
    put(x+4,y-3,'hay') put(x+6,y-4,'cart') spawn('sheep',x-5,y+4,2,{r=1}) spawn('hen',x+2,y-1,3,{r=2}) spawn('ox',x+6,y-1,1,{r=2}) end,
  nest=function(x,y) clearing(x,y,5,'forest') for _=1,7 do put(x+rnd(-4,4),y+rnd(-4,4),'web') end put(x+2,y-3,'bones') chest(x-3,y-2,2) spawn('spider',x+1,y+1,3) spawn('spider',x-2,y-1,1) end,
  tower=function(x,y,d) clearing(x,y,6,'rock') local b=building(x-3,y-3,7,7,{wall='brick',roof='dark',floor='dungeon',kind='tower',side='y'}) put(x-2,y-2,'shelf') put(x,y-2,'cauldron') chest(x+2,y-2,d+1) spawn(pick{'lich','gargoyle','imp'},x,y+5,1) spawn('imp',x+5,y,2) end,
  oasis=function(x,y) clearing(x,y,7,'grass') for j=-2,2 do for i=-2,2 do if i*i+j*j<7 then terrain[at(x+i,y+j)]=T.water hf[at(x+i,y+j)]=hf[at(x+6,y)]-1 end end end for i=0,8 do put(x+floor(cos(i*.7)*5+.5),y+floor(sin(i*.7)*5+.5),'palm') end spawn('sand_snake',x+5,y+5,1) end
}
local function clearSpot(x,y,r,top)
  if not inside(x-r-8,y-r-8) or not inside(x+r+8,y+r+8) then return false end
  for j=-r-1,r+1 do for i=-r-1,r+1 do local k=at(x+i,y+j) if wet(k) or keepout[k]>0 or hf[k]>(top or 27) then return false end end end
  return true
end
local function site(kind,id,label)
  for _=1,4000 do
    local x,y=rnd(20,LAND-20),rnd(20,LAND-20)
    if rid[at(x,y)]==id and clearSpot(x,y,_<2000 and 9 or 7,_<2000 and 27 or 44) then
      sites[kind](x,y,R[id].danger) places.sites[#places.sites+1]={name=label,x=x,y=y,kind=kind} anchors[#anchors+1]={x,y+(kind=='tower' and 5 or 0),trail=true} return
    end
  end
  error('No room for '..label)
end
-- Dungeon doors.
local dungeonDefs={
  {'The Old Barrow',1,205,232,wall='cryptwall',floor='crypt',cave=false,mobs={{'rat','bat','skeleton'},{'skeleton','drowned','skeleton_archer'},{'drowned','wraith','skeleton'}},lord='lich',decor={'sarcophagus','bones','candles','grave','rubble'},tier=1,seal=nil,dark={.2,.2,.32}},
  {'Stag Hollow',7,96,372,wall='mirewall',floor='mire',cave=true,mobs={{'boar','spider','snake'},{'treant','wolf','spider'},{'treant','blight','harpy'}},lord='the_stag',decor={'giantcap','fern','bones','giantcap','rubble'},tier=2,seal=1,dark={.17,.27,.22}},
  {'The Maul Deeps',2,300,96,wall='cavewall',floor='cave',cave=true,mobs={{'rat','orc','orc_archer'},{'orc','ogre','orc_shaman'},{'ettin','golem','ogre'}},lord='cinder_maul',decor={'crystal','rubble','crate','copper_rock','iron_rock'},tier=2,seal=2,dark={.25,.2,.24}},
  {'Widow Mire',3,206,440,wall='cavewall',floor='mire',cave=true,mobs={{'slime','spider','bat'},{'spider','drowned','snake'},{'spider','wraith','widow'}},lord='widow_wind',decor={'web','web','bones','ghostlamp','giantcap'},tier=3,seal=3,dark={.17,.21,.28}},
  {'Rime Vault',4,86,92,wall='frostwall',floor='frost',cave=false,mobs={{'skeleton','frost_wolf','bat'},{'ice_golem','skeleton_archer','frost_wolf'},{'ice_golem','frost_drake','wraith'}},lord='white_pike',decor={'crystal','pillar','bones','frost_rock','sarcophagus'},tier=3,seal=4,dark={.24,.32,.46}},
  {'The Ember Stair',5,424,104,wall='basaltwall',floor='basalt',cave=true,pool='lavapool',mobs={{'ember_slime','imp','scorpion'},{'imp','ember_golem','drake'},{'ember_golem','daemon','drake'}},lord='ember_fang',decor={'ember_rock','brazier','bones','rubble','brazier'},tier=4,seal=5,dark={.38,.2,.18}},
  {'Thornkeep',6,66,206,wall='keepwall',floor='keep',cave=false,mobs={{'skeleton','gargoyle','blight'},{'gargoyle','lich','wraith'},{'daemon','lich','gargoyle'}},lord='hollow_king',decor={'pillar','brazier','banner','candles','sarcophagus'},tier=5,seal=6,dark={.27,.18,.32}},
  {"Dragon's Cradle",10,466,38,wall='basaltwall',floor='cave',cave=true,pool='lavapool',mobs={{'drake','ember_slime','imp'},{'drake','frost_drake','ember_golem'},{'drake','daemon','drake'}},lord='dragon',decor={'bones','ember_rock','crystal','bones','rubble'},tier=5,seal=nil,dark={.36,.22,.2}}
}
local function near(id,x,y,r)
  for q=0,70 do for _=1,40 do
    local a,b=x+rnd(-q,q),y+rnd(-q,q)
    if inside(a,b) and rid[at(a,b)]==id and clearSpot(a,b,r) then return a,b end
  end end
  for _=1,20000 do local a,b=x+rnd(-60,60),y+rnd(-60,60) if inside(a,b) and rid[at(a,b)]==id and clearSpot(a,b,r-1,44) then return a,b end end
  error('No spot near '..x..','..y)
end
for n,d in ipairs(dungeonDefs) do
  local r=n==7 and 11 or 5
  local x,y=near(d[2],d[3],d[4],r)
  clearing(x,y,r,n==7 and 'blight' or R[d[2]].ground)
  d.x,d.y=x,y
  if n==7 then
    -- The castle stands above ground. Its hall holds the stair.
    for k=-10,10 do for _,q in ipairs({{k,-10},{k,10},{-10,k},{10,k}}) do if abs(k)>1 or q[2]~=10 and q[1]~=10 then put(x+q[1],y+q[2],'wall_keepwall') floors[at(x+q[1],y+q[2])]=F.keep keepout[at(x+q[1],y+q[2])]=2 end end end
    building(x-6,y-7,13,11,{wall='keepwall',roof='dark',floor='keep',kind='keep',side='y'})
    put(x,y-2,'down') put(x-4,y-6,'brazier') put(x+4,y-6,'brazier') put(x-3,y-6,'banner') put(x+3,y-6,'banner') for _,q in ipairs({{-8,-8},{8,-8},{-8,8},{8,8}}) do put(x+q[1],y+q[2],'blightthorn') end
    d.ex,d.ey=x,y-2 spawn('gargoyle',x-5,y+6,2) spawn('blight',x+5,y+6,2)
  else put(x,y,'cavemouth') d.ex,d.ey=x,y put(x-3,y+2,'bones') put(x+3,y+3,pick(d.decor)) end
  anchors[#anchors+1]={x,y+(n==7 and 6 or 3),trail=true}
end
for _,s in ipairs({{'farm',1,'Hollin Farm'},{'farm',1,'Fallow Farm'},{'farm',9,'Shorewheat Farm'},{'farm',9,'Kestrel Farm'},{'bandits',1,'The Cutpurse Camp'},{'circle',1,'The Listening Stones'},
  {'camp',2,'Redtusk Camp'},{'camp',2,'The Slag Camp'},{'ruins',2,'The Broken Forge'},{'graves',3,'Lampless Yard'},{'nest',3,'The Silk Hollow'},{'tower',3,'The Drowned Tower'},
  {'camp',4,'Coldtusk Camp'},{'ruins',4,'The Rimed Hall'},{'camp',5,'Emberwar Camp'},{'tower',5,'The Cinder Spire'},{'graves',6,'The Hollow Field'},{'ruins',6,'The Last Chapel'},
  {'nest',7,'Webwood'},{'bandits',7,'The Poachers'},{'circle',7,'The Antler Ring'},{'oasis',8,'The Glass Oasis'},{'bandits',8,'The Dune Knives'},{'ruins',8,'The Sunken Court'},{'graves',1,'Rowan Yard'},{'camp',9,'Tidetusk Camp'}}) do site(s[1],s[2],s[3]) end

-- Travel arches stand near each town and on the isles.
local function arch(name,x,y,hidden) clearing(x,y,4,'grass') for j=-3,3 do for i=-3,3 do if i*i+j*j<11 then terrain[at(x+i,y+j)]=T.cobble end end end put(x,y,'arch') put(x-3,y-3,'ghostlamp') put(x+3,y-3,'ghostlamp') places.arches[#places.arches+1]={name=name,x=x,y=y} anchors[#anchors+1]={x,y+3,trail=true} end
for i,t in ipairs(towns) do local x,y=near(rid[at(t[2],t[3])],t[2]+t.r+9,t[3]+(i%2==0 and 10 or -10),4) arch(t[1]..' Arch',x,y) end
do local x,y=near(10,456,58,4) arch('Sunder Arch',x,y) x,y=near(11,58,456,4) arch('Lantern Arch',x,y) x,y=near(12,462,462,4) arch('Pearl Arch',x,y) end
do local x,y=near(11,50,466,6) clearing(x,y,6,'grass') local b=building(x-4,y-4,7,6,{wall='timber',roof='thatch',kind='heal',side='y'}) furnish(b) spawn('hen',x+4,y+3,2) end

-- A least-cost path between two points.
local cost=ffi.new('float[?]',W*H) local from=ffi.new('int32_t[?]',W*H)
local steps={{1,0,1},{-1,0,1},{0,1,1},{0,-1,1},{1,1,1.42},{-1,-1,1.42},{1,-1,1.42},{-1,1,1.42}}
local roadmap=layer()
local function route(ax,ay,bx,by,price)
  for i=0,W*LAND-1 do cost[i]=1e9 end
  local heap,key,n={}, {},0
  local function push(i,k) n=n+1 local c=n while c>1 do local p=floor(c/2) if key[p]<=k then break end heap[c],key[c]=heap[p],key[p] c=p end heap[c],key[c]=i,k end
  local function pop() local i=heap[1] local li,lk=heap[n],key[n] n=n-1 local c=1 while true do local q=c*2 if q>n then break end if q<n and key[q+1]<key[q] then q=q+1 end if key[q]>=lk then break end heap[c],key[c]=heap[q],key[q] c=q end heap[c],key[c]=li,lk return i end
  local s,g=at(ax,ay),at(bx,by) cost[s]=0 from[s]=-1 push(s,0)
  while n>0 do
    local i=pop() if i==g then break end
    local x,y=i%W,floor(i/W)
    for _,q in ipairs(steps) do
      local nx,ny=x+q[1],y+q[2]
      if inside(nx,ny) then
        local j=at(nx,ny) local p=j==g and 1 or price(j,i)
        if p then local c=cost[i]+p*q[3] if c<cost[j]-1e-4 then cost[j]=c from[j]=i push(j,c+sqrt((nx-bx)^2+(ny-by)^2)*.4) end end
      end
    end
  end
  if cost[g]>1e8 then return nil end
  local path={} local i=g while i~=-1 do path[#path+1]=i i=from[i] end
  return path
end
local function roadPrice(j,i)
  if keepout[j]==2 and floors[j]~=F.dock or build[j]>0 then return nil end
  local th=things[j] if th>0 and D.things[th].solid then return nil end
  if terrain[j]==T.water and hf[j]<9 and rid[j]>9 then return nil end
  return (roadmap[j]>0 and .45 or 1)+(wet(j) and 7 or 0)+abs(hf[j]-hf[i])*.7+max(0,hf[j]-26)*.35
end
local function lay(path,wide,ground)
  -- Smooth the height along the path, then paint it.
  local n=#path
  for pass=1,6 do for k=2,n-1 do local i=path[k] if not wet(i) then hf[i]=(hf[path[k-1]]+hf[i]*1.2+hf[path[k+1]])/3.2 end end end
  for k=1,n do
    local x,y=path[k]%W,floor(path[k]/W)
    roadmap[path[k]]=1
    for b=-floor(wide+.5),floor(wide+.5) do for a=-floor(wide+.5),floor(wide+.5) do if a*a+b*b<=wide*wide+.3 then
      local j=at(x+a,y+b)
      if inside(x+a,y+b) then
        if floors[j]==F.dock then
        elseif wet(j) and region[j]>=100 then terrain[j]=T[ground] hf[j]=hf[path[k]]
        elseif wet(j) then
          -- Planks cross the water.
          for q=0,1 do for p=0,1 do local m=at(x+a-q,y+b-p) if build[m]==0 and floors[m]==0 then floors[m]=F.dock end end end
        elseif build[j]==0 and keepout[j]<2 then
          if region[j]<100 then terrain[j]=T[ground] end
          hf[j]=hf[path[k]]
        end
        if things[j]>0 and not D.things[things[j]].solid then things[j]=0 end
        if keepout[j]==0 then keepout[j]=1 end
      end
    end end end
  end
  -- Ease the banks beside the road.
  for k=1,n,1 do local x,y=path[k]%W,floor(path[k]/W) for b=-4,4 do for a=-4,4 do if inside(x+a,y+b) then local d=max(abs(a),abs(b)) if d>wide then local j=at(x+a,y+b) local lim=hf[path[k]]+(d-wide)*5 if not wet(j) and build[j]==0 and hf[j]>lim then hf[j]=lim end end end end end end
end
local roads={{1,2},{1,3},{1,6},{1,7},{1,8},{2,4},{2,5},{5,7},{7,8},{3,8},{3,6},{4,6}}
for _,r in ipairs(roads) do
  local a,b=towns[r[1]],towns[r[2]]
  local p=assert(route(a[2]+2,a[3]+2,b[2]+2,b[3]+2,roadPrice),'No road from '..a[1]..' to '..b[1])
  lay(p,1.5,(rid[p[floor(#p/2)]]==8) and 'dirt' or 'dirt')
end
do local x,y=pier(384,392) assert(x,'No sea near Gullhaven') places.pier={x,y} person('boat','sailor',x-2,y-1,{town=8,title='the shipwright'}) put(x+7,y+2,'boat') terrain[at(x-2,y-1)]=T.sand terrain[at(x-1,y-1)]=T.sand hf[at(x-2,y-1)]=10
  floors[at(x-2,y-1)]=F.dock floors[at(x-3,y-1)]=F.dock lay(assert(route(386,394,x-2,y,roadPrice)),1.5,'dirt') end
-- Trails join the wild sites to the nearest road. Isles keep trails between their own sites.
local islands={}
for _,a in ipairs(anchors) do if a.trail then
  local id=rid[at(a[1],a[2])]
  local target
  if id>=10 then islands[id]=islands[id] or a target=islands[id]~=a and islands[id]
  else local best=1e9 for _,t in ipairs(towns) do local d=(t[2]-a[1])^2+(t[3]-a[2])^2 if d<best then best,target=d,{t[2]+2,t[3]+2} end end end
  if target then
    local p=route(target[1],target[2],a[1],a[2],roadPrice)
    assert(p,('No trail to %d,%d'):format(a[1],a[2]))
    lay(p,1,'dirt')
  end
end end
relax(9)
-- Level the ground under each building again. The roads may have moved it.
for _,b in ipairs(places.buildings) do
  local base=hf[at(b.ox,b.oy)]
  for y=b.y0,b.y1+1 do for x=b.x0,b.x1+1 do hf[at(x,y)]=base end end
end

-- A tile blocks movement when its corners differ too much.
local LIMIT=7
local function steep(x,y) local a,b,c,d=hf[at(x,y)],hf[at(x+1,y)],hf[at(x,y+1)],hf[at(x+1,y+1)] return max(a,b,c,d)-min(a,b,c,d)>LIMIT end
local function wetTile(x,y) local n=0 for j=0,1 do for i=0,1 do if wet(at(x+i,y+j)) then n=n+1 end end end return n>=3 end
-- A region of a pack takes the plants and the ore of an old region. This table holds the number of the old one.
local kin={}
local rocks={}             -- The rock of a region of a pack.
-- Rock shows on cliffs.
local function bare(x,y) local i=at(x,y)
  if not wet(i) and keepout[i]==0 and (steep(x,y) or steep(x-1,y) or steep(x,y-1) or steep(x-1,y-1)) then if (kin[rid[i]] or rid[i])~=4 or hash(x,y,3)>.35 then terrain[i]=rocks[rid[i]] or T.rock end end
end
for y=1,LAND-2 do for x=1,LAND-2 do bare(x,y) end end
-- Plants. Each region has its own mix. Numbers are weights.
local flora={
  {.075,{oak=6,birch=3,bush=3,berries=1,flowers=5,tallgrass=5,boulder=.5,redcap=.5}},
  {.06,{pine=6,boulder=4,bush=1,tallgrass=2,emberbloom=.4}},
  {.12,{willow=5,reeds=7,fern=3,giantcap=1.2,deadtree=1.5,moonbell=1,redcap=.8}},
  {.085,{snowpine=8,snowrock=2.5,frostfern=1,deadtree=.6}},
  {.045,{ashtree=5,boulder=3,emberbloom=1.4,bones=.7,ember_rock=.5}},
  {.075,{blightthorn=7,deadtree=2,bones=1,moonbell=.6,boulder=1}},
  {.17,{oak=7,birch=2,pine=3,fern=5,bush=3,berries=1,redcap=1,flowers=1,moonbell=.6}},
  {.03,{cactus=5,palm=1,boulder=2,bones=.8,emberbloom=.5,deadtree=.4}},
  {.06,{birch=5,oak=2,palm=1,flowers=6,tallgrass=6,bush=2,berries=1}},
  {.05,{ashtree=4,boulder=3,crystal=1.4,emberbloom=1.5,ember_rock=1.2}},
  {.08,{oak=2,palm=4,flowers=5,moonbell=1.4,fern=4,giantcap=1.4}},
  {.05,{palm=6,flowers=3,boulder=1,bush=2}}
}
local function weigh(f) local n,l=0,{} for k,w in pairs(f[2]) do l[#l+1]=k end table.sort(l) f.list=l for _,k in ipairs(l) do n=n+f[2][k] end f.sum=n return f end
for _,f in ipairs(flora) do weigh(f) end
local function plant(x,y)
  local i=at(x,y)
  if things[i]==0 and floors[i]==0 and keepout[i]==0 and build[i]==0 and not steep(x,y) and not wetTile(x,y) and not wet(i) then
    local f=flora[rid[i]]
    local grove=fbm(x/11,y/11,91)
    local d=f[1]*(grove>.52 and 2.7 or grove<.4 and .25 or .9)
    if terrain[i]==T.forest then d=d*1.5 end
    if hash(x,y,97)<d then
      local r=hash(x,y,98)*f.sum
      for _,k in ipairs(f.list) do r=r-f[2][k] if r<=0 then
        if not ((k=='reeds') and not (wet(at(x+1,y+1)) or wet(at(x-1,y)) or wet(at(x,y-1)) or hash(x,y,5)<.3)) then put(x,y,k) end
        break end end
    end
    -- Ore grows beside cliffs.
    if things[i]==0 and hash(x,y,99)<.075 and (steep(x+1,y) or steep(x-1,y) or steep(x,y+1) or steep(x,y-1)) then
      local id,q=kin[rid[i]] or rid[i],hash(x,y,100)
      put(x,y,id==4 and (q<.35 and 'frost_rock' or q<.7 and 'iron_rock' or 'silver_rock') or id==5 and (q<.4 and 'ember_rock' or 'iron_rock') or id==10 and (q<.6 and 'ember_rock' or 'silver_rock') or q<.5 and 'copper_rock' or q<.88 and 'iron_rock' or 'silver_rock')
    end
  end
end
for y=2,LAND-3 do for x=2,LAND-3 do plant(x,y) end end

-- Creatures of the land.
local fauna={
  {{'rabbit',2},{'deer',2},{'wolf',1},{'hen',2},{'slime',1},{'rat',2},{'horse',1},{'boar',1},{'orc',1},{'fox',0}},
  {{'orc',2},{'bear',1},{'ram',2},{'hawk',1},{'ogre',1},{'wolf',2},{'troll',1},{'war_boar',1},{'bat',2}},
  {{'spider',2},{'slime',2},{'snake',2},{'drowned',2},{'wraith',1},{'bat',2},{'troll',1},{'wisp',1}},
  {{'frost_wolf',2},{'white_bear',1},{'troll',1},{'ice_golem',1},{'ettin',1},{'stag',1},{'ram',2},{'skeleton',2}},
  {{'imp',2},{'ember_slime',2},{'drake',1},{'ember_golem',1},{'scorpion',2},{'ogre',1},{'nightmare',1},{'gargoyle',1}},
  {{'blight',1},{'skeleton',2},{'lich',1},{'gargoyle',1},{'wraith',2},{'daemon',1},{'nightmare',1},{'drowned',2}},
  {{'deer',2},{'stag',1},{'bear',1},{'wolf',2},{'dire_wolf',1},{'treant',1},{'spider',2},{'rabbit',2},{'panther',1},{'boar',2}},
  {{'scorpion',2},{'sand_snake',2},{'harpy',1},{'bandit',2},{'ettin',1},{'ram',1},{'hawk',1},{'golem',1}},
  {{'rabbit',2},{'horse',2},{'hen',2},{'deer',2},{'slime',2},{'snake',1},{'bandit',1},{'harpy',1}},
  {{'drake',1},{'ember_golem',1},{'dragon',1},{'imp',3},{'ember_slime',2},{'daemon',1}},
  {{'wisp',2},{'panther',1},{'hen',2},{'treant',1},{'snake',2},{'stag',1}},
  {{'harpy',1},{'snake',2},{'slime',2},{'hen',2},{'bandit',2}}
}
local count=0
for cy=1,63 do for cx=1,63 do
  for _=1,2 do
    local x,y=cx*8+rnd(-3,4),cy*8+rnd(-3,4)
    if inside(x,y) then local i=at(x,y)
      if region[i]<100 and keepout[i]==0 and things[i]==0 and not wetTile(x,y) and not steep(x,y) then
        local id=rid[i]
        local tooClose=false
        for _,t in ipairs(towns) do if max(abs(x-t[2]),abs(y-t[3]))<t.r+8 then tooClose=true end end
        if rnd()<(tooClose and .1 or .42) then local f=pick(fauna[id]) if f[2]>0 and not (tooClose and R[id].danger>1 and f[2]==1) then spawn(f[1],x,y,rnd(1,f[2]),{t=f[1]=='dragon' and 600 or 120}) count=count+1 end end
      elseif terrain[i]==T.water and wetTile(x-2,y-2) and wetTile(x+2,y+2) and rnd()<.07 then spawn('sea_serpent',x,y,1,{t=240}) end
    end
  end
end end
for _=1,1500 do if #places.digs<48 then local x,y=rnd(10,LAND-10),rnd(10,LAND-10) local i=at(x,y) if keepout[i]==0 and things[i]==0 and not steep(x,y) and not wetTile(x,y) and not wet(i) and rid[i]<10 then places.digs[#places.digs+1]={x,y,R[rid[i]].danger} end end end

-- Dungeons. Each one takes a column of three levels below the land.
for n,d in ipairs(dungeonDefs) do
  local out={name=d[1],tier=d.tier,seal=d.seal,lord=d.lord,dark=d.dark,ex=d.ex,ey=d.ey,levels={}}
  places.dungeons[n]=out
  for level=1,3 do
    local ox,oy=(n-1)*64,LAND+(level-1)*64
    local open={}
    local function dig(x,y) if x>=2 and y>=2 and x<=61 and y<=61 then open[y*64+x]=true end end
    local rooms={}
    for _=1,260 do
      if #rooms>=11 then break end
      local big=level==3 and #rooms==0
      local w,h=big and 15 or rnd(6,11),big and 14 or rnd(6,11)
      local x,y=big and 25 or rnd(3,60-w),big and 24 or rnd(3,60-h)
      local ok=true
      for _,r in ipairs(rooms) do if x<r.x+r.w+3 and r.x<x+w+3 and y<r.y+r.h+3 and r.y<y+h+3 then ok=false end end
      if ok then rooms[#rooms+1]={x=x,y=y,w=w,h=h,cx=floor(x+w/2),cy=floor(y+h/2)} end
    end
    for k,r in ipairs(rooms) do
      for y=r.y,r.y+r.h-1 do for x=r.x,r.x+r.w-1 do
        local cut=d.cave and ((x-r.cx)/(r.w/2+.4))^2+((y-r.cy)/(r.h/2+.4))^2+(hash(x,y,n+level)-.5)*.5>1.12
        if not cut then dig(x,y) end
      end end
    end
    -- Join each room to its nearest earlier room, then add two loops.
    local function tunnel(a,b)
      local x,y=a.cx,a.cy
      local flip=rnd()<.5
      local function carve() dig(x,y) dig(x+1,y) dig(x,y+1) dig(x+1,y+1) end
      while x~=b.cx or y~=b.cy do
        carve()
        if d.cave and rnd()<.3 then if rnd()<.5 and x~=b.cx then x=x+(b.cx>x and 1 or -1) elseif y~=b.cy then y=y+(b.cy>y and 1 or -1) end
        elseif flip and x~=b.cx or y==b.cy then x=x+(b.cx>x and 1 or -1) else y=y+(b.cy>y and 1 or -1) end
      end
      carve()
    end
    for k=2,#rooms do local best,t=1e9 for j=1,k-1 do local q=(rooms[k].cx-rooms[j].cx)^2+(rooms[k].cy-rooms[j].cy)^2 if q<best then best,t=q,rooms[j] end end tunnel(rooms[k],t) end
    for _=1,2 do tunnel(pick(rooms),pick(rooms)) end
    for y=0,63 do for x=0,63 do
      local i=at(ox+x,oy+y)
      region[i],hf[i],terrain[i]=200+n,10,T.rock
      if open[y*64+x] then floors[i]=F[d.floor]
      else
        local edge=false
        for b=-1,1 do for a=-1,1 do local u,v=x+a,y+b if u>=0 and v>=0 and u<64 and v<64 and open[v*64+u] then edge=true end end end
        if edge then put(ox+x,oy+y,'wall_'..d.wall) floors[i]=F[d.floor] else terrain[i]=0 end
      end
    end end
    -- Entry and exit sit in rooms far apart.
    local start=rooms[level==3 and 2 or 1]
    local far,goal=-1
    for k,r in ipairs(rooms) do local q=(r.cx-start.cx)^2+(r.cy-start.cy)^2 if r~=start and q>far then far,goal=q,r end end
    if level==3 then goal=rooms[1] local best=-1 for k=2,#rooms do local r=rooms[k] local q=(r.cx-goal.cx)^2+(r.cy-goal.cy)^2 if q>best then best,start=q,r end end end
    put(ox+start.cx,oy+start.cy,'up')
    local lv={ux=ox+start.cx,uy=oy+start.cy}
    if level<3 then put(ox+goal.cx,oy+goal.cy,'down') lv.dx,lv.dy=ox+goal.cx,oy+goal.cy
    else
      lv.bx,lv.by=ox+goal.cx,oy+goal.cy
      spawn(d.lord,ox+goal.cx,oy+goal.cy,1,{lord=true,t=1800,r=1})
      put(ox+goal.cx,oy+goal.y+1,d.seal==6 and 'throne' or 'pedestal') out.px,out.py=ox+goal.cx,oy+goal.y+1
      chest(ox+goal.x+2,oy+goal.y+3,d.tier+1) chest(ox+goal.x+goal.w-4,oy+goal.y+3,d.tier+1)
      for _,q in ipairs({{2,2},{goal.w-3,2},{2,goal.h-3},{goal.w-3,goal.h-3}}) do local i=at(ox+goal.x+q[1],oy+goal.y+q[2]) if things[i]==0 and floors[i]>0 then put(ox+goal.x+q[1],oy+goal.y+q[2],'brazier') end end
    end
    out.levels[level]=lv
    for k,r in ipairs(rooms) do
      if r~=start and not (level==3 and r==goal) then
        spawn(pick(d.mobs[level]),ox+r.cx-1,oy+r.cy+1,rnd(1,2)+(level>1 and rnd(0,1) or 0),{t=240,r=2})
        if rnd()<.55 then spawn(pick(d.mobs[level]),ox+r.cx+1,oy+r.cy-1,1,{t=240,r=2}) end
      end
      for _=1,floor(r.w*r.h/13) do
        local x,y=r.x+rnd(1,r.w-2),r.y+rnd(1,r.h-2) local i=at(ox+x,oy+y)
        if things[i]==0 and open[y*64+x] and abs(x-r.cx)>1 and abs(y-r.cy)>1 and open[y*64+x+1] and open[y*64+x-1] and open[(y+1)*64+x] and open[(y-1)*64+x] then put(ox+x,oy+y,pick(d.decor)) end
      end
      if d.pool and rnd()<.5 and r~=start and r~=goal then for y=r.y+1,r.y+3 do for x=r.x+1,r.x+3 do if open[y*64+x] and things[at(ox+x,oy+y)]==0 then floors[at(ox+x,oy+y)]=F[d.pool] end end end end
      if k>2 and k%4==0 and r~=goal then local x,y=r.x+1,r.cy if open[y*64+x] and things[at(ox+x,oy+y)]==0 and floors[at(ox+x,oy+y)]~=F.lavapool then chest(ox+x,oy+y,d.tier) end end
    end
  end
end
-- Serpents also swim in the sea behind the first land.
math.randomseed(7741*3)
for cy=1,63 do for cx=LAND/8,W/8-1 do for _=1,2 do
  local x,y=cx*8+rnd(-3,4),cy*8+rnd(-3,4)
  if x>=LAND and x<W-3 and y>2 and y<LAND-3 and rnd()<.07 then spawn('sea_serpent',x,y,1,{t=240}) end
end end end
-- The height of a corner in the file. The sea and the lakes lie flat.
local function level(i)
  if wet(i) and i<W*LAND then return terrain[i]==T.lava and 9 or hf[i]>11 and floor(hf[i]) or 8 end
  return max(0,min(255,floor(hf[i]+.5)))
end
local function settle(x0,y0,x1,y1) for y=y0,y1 do for x=x0,x1 do local i=at(x,y) height[i]=level(i) end end end
settle(0,0,W-1,H-1)
-- Return true when a body can walk on the tile. World.load has the same rule.
local function free(x,y)
  local i=at(x,y) local th=things[i]
  if th>0 and D.things[th].solid then return false end
  if floors[i]>0 then return floors[i]~=F.lavapool and floors[i]~=F.waterpool end
  if terrain[i]==0 or wetTile(x,y) then return false end
  local a,b,c,d=height[i],height[i+1],height[i+W],height[i+W+1]
  local low=min(a,b,c,d)
  -- A tile far below the end of a deck is closed.
  if deck[i]>a+8 or deck[i+1]>b+8 or deck[i+W]>c+8 or deck[i+W+1]>d+8 then return false end
  return low>0 and max(a,b,c,d)-low<=LIMIT+1
end

-- The content packs build on the finished land. Each one has its own random numbers,
-- so a change in one pack does not move the places of another.
places.late={}
local old={} for _,a in ipairs{terrain,height,floors,things,region,build,deck} do local size=ffi.sizeof(a) local c=ffi.new(a==things and 'uint16_t[?]' or 'uint8_t[?]',W*H) ffi.copy(c,a,size) old[#old+1]=c end
east=W
kit={D=D,R=R,T=T,F=F,K=K,places=places,rid=rid,hf=hf,terrain=terrain,height=height,floors=floors,things=things,region=region,build=build,deck=deck,keepout=keepout,roadmap=roadmap,
  pick=pick,rnd=rnd,at=at,inside=inside,put=put,hash=hash,noise=noise,fbm=fbm,wet=wet,flatten=flatten,building=building,furnish=furnish,person=person,name=name,trees=trees,clearing=clearing,
  spawn=spawn,chest=chest,near=near,clearSpot=clearSpot,arch=arch,route=route,lay=lay,roadPrice=roadPrice,steep=steep,wetTile=wetTile,sites=sites,towns=towns,anchors=anchors,makeTown=makeTown,
  flora=flora,fauna=fauna,weigh=weigh,kin=kin,rocks=rocks,bare=bare,plant=plant,settle=settle,free=free}
dofile('scripts/thornkeep/builder.lua')(kit)
-- The numbers come from the names, so the order of the packs changes no place.
local function before(_,name) kit.finish() kit.pack=name kit.numbers(name) end
dofile('scripts/thornkeep/packs.lua')('world',kit,before)
if trial then before(100,'trial') trial.world(kit) end
kit.finish()
settle(0,0,W-1,H-1)
-- One byte of the map holds the number of a building, and the houses of the hero need numbers too.
assert(#places.buildings<=215,#places.buildings..' buildings stand in the towns. The limit is 215.')
-- A pack may change only the ground that it names in places.late.
do
  local open=layer()
  for _,r in ipairs(places.late) do for y=max(0,r.y0),min(H-1,r.y1) do ffi.fill(open+at(max(0,r.x0),y),min(W-1,r.x1)-max(0,r.x0)+1,1) end end
  local bad=0
  for k,a in ipairs{terrain,height,floors,things,region,build,deck} do for i=0,W*H-1 do
    if a[i]~=old[k][i] and open[i]==0 then
      bad=bad+1
      if bad<=12 then print(('CHANGED outside each late place: %d,%d %s %d to %d'):format(i%W,floor(i/W),({'terrain','height','floor','thing','region','building','deck'})[k],old[k][i],a[i])) end
    end
  end end
  assert(bad==0,bad..' tiles changed outside the places in places.late. Use kit.late(name,x0,y0,x1,y1) before you change the ground.')
end

-- The start point is beside the capital plaza. Check that every place can be reached.
places.start={266.5,268.5}
local group=ffi.new('int32_t[?]',W*H)
local sizes={}
-- Mark all tiles that a body reaches from x,y with the number of a new group.
local function flood(x,y,ok,mark)
  local id=#sizes+1
  local q,h={at(x,y)},1
  mark[q[1]]=id
  while q[h] do local i=q[h] h=h+1 local x,y=i%W,floor(i/W)
    for k=1,4 do local s=steps[k] local nx,ny=x+s[1],y+s[2] if nx>0 and ny>0 and nx<W-1 and ny<H-1 and (ny<LAND)==(y<LAND) then local j=at(nx,ny) if mark[j]==0 and ok(nx,ny) then mark[j]=id q[#q+1]=j end end end
  end
  sizes[id]=#q
  return id
end
-- Return the first group of walkable tiles beside x,y that passes the test. A door or an arch is solid itself,
-- and a trader stands behind a counter. So the test looks at all tiles up to r tiles away.
local function beside(x,y,r,test)
  for d=0,r or 1 do for b=-d,d do for a=-d,d do if max(abs(a),abs(b))==d and free(x+a,y+b) then
    local i=at(x+a,y+b)
    if group[i]==0 then flood(x+a,y+b,free,group) end
    if not test or test(group[i]) then return group[i] end
  end end end end
end
local main=flood(266,268,free,group)
-- A boat sails from the pier of Gullhaven. A land is open when a walker steps from a boat onto it.
local sea=ffi.new('int32_t[?]',W*H)
local function sails(x,y) return floors[at(x,y)]==0 and things[at(x,y)]==0 and wetTile(x,y) and terrain[at(x,y)]~=T.lava end
local ocean
do local x,y=places.pier[1],places.pier[2] for b=-6,6 do for a=0,14 do if not ocean and sails(x+a,y+b) and sails(x+a+1,y+b) then ocean=flood(x+a,y+b,sails,sea) end end end end
local ashore={[main]=true}
local function landing(g)
  if ashore[g]==nil then
    ashore[g]=false
    for y=3,LAND-4 do for x=3,W-4 do if group[at(x,y)]==g then for b=-2,2 do for a=-2,2 do if sea[at(x+a,y+b)]==ocean then ashore[g]=true return true end end end end end end
  end
  return ashore[g]
end
local bad,boats=0,{}
local function need(x,y,what,r)
  if kit.skips[at(x,y)] then return end
  if beside(x,y,r,function(g) return g==main end) then return end
  if beside(x,y,r,landing) then boats[#boats+1]=what return end
  bad=bad+1 print('UNREACHABLE',what,x,y)
end
for _,t in ipairs(places.towns) do
  need(t.x+2,t.y+2,t.name,2)
  for _,b in ipairs(places.buildings) do if b.town and places.towns[b.town]==t then need(b.ox,b.oy,t.name..', '..b.kind) end end
end
for _,p in ipairs(places.people) do local x,y=floor(p.x),floor(p.y) if y<LAND then need(x,y,p.role..' '..p.name,2) end end
for _,a in ipairs(places.arches) do need(a.x,a.y,a.name) end
for _,s in ipairs(places.sites) do need(s.x,s.y+(s.kind=='tower' and 5 or 2),s.name,2) end
for i,q in ipairs(places.digs) do need(q[1],q[2],'dig '..i,0) end
for _,s in ipairs(places.spawns) do if s.y<LAND and (s.lord or s.boss) then need(s.x,s.y,s.k,2) end end
for _,c in ipairs(places.chests) do if c.y<LAND then need(c.x,c.y,'chest') end end
-- The hero walks through each level of a cave from the stair to the next stair or to the lord. Chests, ropes and doors stand beside the way.
local slots,deeps={},0
for n,d in ipairs(places.dungeons) do
  -- The door of a cave can lie in another cave. That level proves the way to it.
  if d.ey<LAND then need(d.ex,d.ey+3,d.name,2) end
  for _,q in ipairs(d.doors or {}) do need(q.x,q.y+3,d.name..', door of level '..q.level,2) end
  for l,v in ipairs(d.levels) do
    local what=d.name..' level '..l
    local s=floor((v.uy-LAND)/D.SLOT)*(W/D.SLOT)+floor(v.ux/D.SLOT)
    assert(not slots[s],what..' stands in the place of '..tostring(slots[s])) slots[s]=what deeps=deeps+1
    local g=beside(v.ux,v.uy)
    local function inner(x,y,name,r) if not kit.skips[at(x,y)] and not beside(x,y,r,function(k) return k==g end) then bad=bad+1 print('UNREACHABLE',what..', '..name,x,y) end end
    local function here(x,y) return floor(x/D.SLOT)==floor(v.ux/D.SLOT) and floor(y/D.SLOT)==floor(v.uy/D.SLOT) end
    if v.dx then inner(v.dx,v.dy,'stair down') end
    if v.bx then inner(v.bx,v.by,'lord') end
    if l<#d.levels then assert(v.dx,what..' has no stair down') end
    for _,q in ipairs(d.doors or {}) do if q.level==l then inner(q.tx,q.ty,'door') end end
    for _,q in ipairs(d.ropes or {}) do
      if q.level==l then inner(q.x,q.y,'rope') end
      if q.to==l then inner(q.tx+1,q.ty+1,'upper end of a rope',0) elseif q.to==0 and q.level==l then need(q.tx+1,q.ty+1,what..', shaft',0) end
    end
    for _,c in ipairs(places.chests) do if here(c.x,c.y) then inner(c.x,c.y,'chest') end end
    for _,q in ipairs(places.dungeons) do if q.ey>=LAND and here(q.ex,q.ey) then inner(q.ex,q.ey,q.name) inner(q.ex+1,q.ey+1,q.name,0) end end
    for _,q in ipairs(places.links or {}) do for k=1,3,2 do if here(q[k],q[k+1]) and q[k+1]>=LAND then inner(q[k],q[k+1],'link') inner(q[k]+1,q[k+1]+1,'link',0) end end end
  end
end
for _,q in ipairs(places.links or {}) do for k=1,3,2 do if q[k+1]<LAND then need(q[k]+1,q[k+1]+1,'link',0) end end end
assert(bad==0,bad..' places cannot be reached')
local n=0 for _ in pairs(kit.skips) do n=n+1 end
if n>0 then print(n..' places have no way on foot, as their packs say.') end
print(('%d towns and %d caves with %d levels can be reached. %d places need a boat.'):format(#places.towns,#places.dungeons,deeps,#boats))

-- Write the map with run lengths.
local function rle(a)
  local out,i,n={},0,W*H
  while i<n do local v,k=a[i],1 while i+k<n and k<255 and a[i+k]==v do k=k+1 end out[#out+1]=string.char(k,v) i=i+k end
  return table.concat(out)
end
local parts,total={},0
-- A map without decks has six layers. The eighth layer has the upper byte of each thing, when a thing needs it.
local lower,upper,far=layer(),layer(),false
for i=0,W*H-1 do lower[i]=things[i]%256 upper[i]=floor(things[i]/256) far=far or upper[i]>0 end
local layers={terrain,height,floors,lower,region,build}
for i=0,W*H-1 do if far or deck[i]>0 then layers[7]=deck break end end
if far then layers[8]=upper end
for _,a in ipairs(layers) do local s=rle(a) parts[#parts+1]=string.char(floor(#s/65536),floor(#s/256)%256,#s%256)..s total=total+#s end
dir=trial and trial.out or dir
local f=assert(io.open(dir..'world.bin','wb')) f:write(table.concat(parts)) f:close()
local function dump(v)
  if type(v)=='table' then
    local o={} for i,x in ipairs(v) do o[i]=dump(x) end
    local keys={} for k in pairs(v) do if type(k)=='string' then keys[#keys+1]=k end end table.sort(keys)
    for _,k in ipairs(keys) do o[#o+1]=k..'='..dump(v[k]) end
    return '{'..table.concat(o,',')..'}'
  end
  return type(v)=='string' and ('%q'):format(v) or tostring(v)
end
f=assert(io.open(dir..'places.lua','w'))
f:write('-- Generated by scripts/make-thornkeep-world.lua. Do not edit this file.\nlocal P={}\n')
local keys={} for k in pairs(places) do keys[#keys+1]=k end table.sort(keys)
for _,k in ipairs(keys) do
  if type(places[k][1])=='table' then f:write('P.'..k..'={\n') for _,v in ipairs(places[k]) do f:write(dump(v),',\n') end f:write('}\n') else f:write('P.'..k..'='..dump(places[k])..'\n') end
end
f:write('return P\n') f:close()
print(('world %d bytes, %d walkable tiles, %d buildings, %d people, %d spawns, %d chests, %d digs'):format(total,sizes[main],#places.buildings,#places.people,#places.spawns,#places.chests,#places.digs))
if arg[1] and not trial then
  local col={water=0x2f69a2,murk=0x434f40,lava=0xe25a24,ice=0xb4daee,cobble=0xb0a8a8,dirt=0xa07d55,sand=0xe2c588,mud=0x655549,rock=0x83818f,ash=0x4d444d,blight=0x5a4250,dry=0xb7a55f,grass=0x619643,forest=0x426a33,snow=0xe8f0f8}
  for name,c in pairs(D.tints) do col[name]=c[1]*65536+c[2]*256+c[3] end
  local o={('P6 %d %d 255\n'):format(W,H)}
  for y=0,H-1 do for x=0,W-1 do local i=at(x,y) local c=terrain[i]>0 and col[D.terrain[terrain[i]]] or 0
    if floors[i]>0 then c=0x9a8070 end local th=things[i] if th>0 then local d=D.things[th] c=d.wall and 0x3a2a30 or d.use=='chop' and 0x2a5a2a or d.name=='arch' and 0xff00ff or d.use=='enter' and 0xff0000 or d.use=='mine' and 0xffa040 or c end
    local l=.7+min(1,height[i]/40)*.6 local r,g,b=floor(c/65536),floor(c/256)%256,c%256 o[#o+1]=string.char(min(255,floor(r*l)),min(255,floor(g*l)),min(255,floor(b*l))) end end
  f=io.open(arg[1],'wb') f:write(table.concat(o)) f:close()
end
