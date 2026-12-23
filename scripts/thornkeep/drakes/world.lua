-- The places of the dragons: four lairs with gold, the nests of Night Fen, the wire below the rock of the Squall Drake, and the teacher.
-- places.drakes.lairs has a row for each lair: k the creature, x,y its bed, px,py the thing on the gold, ex,ey the entrance.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
return function(kit)
  local D,places,at,put,things,terrain,rid,region,keepout,floors,build,T=kit.D,kit.places,kit.at,kit.put,kit.things,kit.terrain,kit.rid,kit.region,kit.keepout,kit.floors,kit.build,kit.T
  local Q={lairs={},nests={}}
  places.drakes=Q
  local solid=D.things
  -- Gold lies around a bed, dense at the bed and thin at the edge. Large heaps stand behind it, away from the viewer.
  local function hoard(x,y,r,o)
    o=o or {}
    for b=-r-1,r+1 do for a=-r-1,r+1 do
      local d=sqrt(a*a+b*b)+(kit.fbm((x+a)/2.3,(y+b)/2.3,71)-.5)*1.8
      local i=at(x+a,y+b)
      if d<r and (o.cave and floors[i]>0 or not o.cave and floors[i]==0 and not kit.wet(i)) and (things[i]==0 or not solid[things[i]].solid and not solid[things[i]].use) then
        if d<r-1.2 or (a*3+b*5)%3~=0 then put(x+a,y+b,'gold') end
      end
    end end
    for _,q in ipairs(o.heaps or {}) do
      local i=at(x+q[1],y+q[2])
      local t=things[i]
      if (t==0 or solid[t].name=='gold') and (not o.cave or floors[i]>0) then put(x+q[1],y+q[2],q[3] or 'goldheap') end
    end
  end
  local function lair(k,x,y,px,py,ex,ey) Q.lairs[#Q.lairs+1]={k=k,x=x+.5,y=y+.5,px=x+px+.5,py=y+py+.5,ex=ex+.5,ey=ey+.5} end
  local HEAPS={{-3,-2},{-2,-3},{-3,-3,'coffer'},{-4,-1},{-1,-4}}

  -- The two old lairs lie in caves. Their floor stays as it is, and only gold comes to it.
  local function cave(k,x,y)
    local lord for _,s in ipairs(places.spawns) do if s.k==k and s.lord then lord=s end end
    assert(lord,k..' has no lair')
    x,y=floor(lord.x),floor(lord.y)
    kit.late('The gold of '..k,x-6,y-6,x+6,y+6)
    hoard(x,y,4,{cave=true,heaps=HEAPS})
    lair(k,x,y,3,1,x+7,y+1)
  end
  cave 'dragon' cave 'ember_fang'

  -- The white east of Frostmark. A ring of ice and stones stands around the bed, and it is open to the south.
  local function arena(name,x,y,r,ground,ring,inner)
    kit.field(x,y,r,{soft=9,name=name,ground=ground,force=false})
    for i=0,47 do
      local a=i*pi/24
      -- The side of the viewer stays open, so nothing hides the fight.
      local open=cos(a)*.7+sin(a)*.7
      if open<.35 then
        local l=r-1+(kit.fbm(i*.7,3.1,72)-.5)*2.4
        local u,v=floor(x+cos(a)*l+.5),floor(y+sin(a)*l+.5)
        if things[at(u,v)]==0 then put(u,v,ring[i%#ring+1]) end
      end
    end
    for _,q in ipairs(inner) do put(x+q[1],y+q[2],q[3]) end
  end
  do
    local x,y=166,173
    arena('The bed of Vetra',x,y,13,'snow',{'icespike','snowrock','icespike','icespike','snowrock'},{{-7,2,'bones'},{5,-7,'bones'},{8,3,'bones'},{-4,8,'frostfern'},{7,8,'frostfern'},{-8,-3,'icespike'},{2,-9,'icespike'}})
    hoard(x,y,4,{heaps=HEAPS})
    kit.spawn('white_elder',x,y,1,{lord=true,t=1800,r=0})
    lair('white_elder',x,y,3,2,x+7,y+7)
    kit.path(x+10,y+9,{name='The way to Vetra'})
  end
  -- The east of Ash Wall. Black stones and the bones of large animals stand around the bed of Eldorm.
  do
    local x,y=438,189
    arena('The bed of Eldorm',x,y,14,'ash',{'ember_rock','boulder','ashtree','boulder','ember_rock'},{{-8,3,'bones'},{6,-8,'bones'},{9,4,'bones'},{-5,9,'bones'},{3,9,'bones'},{-9,-3,'emberbloom'},{3,-9,'emberbloom'},{10,-2,'ember_rock'},{-3,11,'grave'}})
    hoard(x,y,5,{heaps={{-4,-2},{-2,-4},{-3,-3,'coffer'},{-4,-3},{-3,-4},{-5,-1},{-1,-5}}})
    kit.spawn('eldorm',x,y,1,{lord=true,t=1800,r=0})
    lair('eldorm',x,y,3,3,x+8,y+8)
    kit.path(x-9,y+10,{name='The way to Eldorm'})
  end

  -- The nests of Night Fen: two Bog Drakes on mounds of moss, and two wyverns between dead trees.
  local function shut(x,y) local i=at(x,y) return keepout[i]>0 or floors[i]>0 or build[i]>0 or region[i]>100 or kit.roadmap[i]>0 end
  local function room(x,y,r,id)
    for q=0,40 do for b=y-q,y+q do for a=x-q,x+q do if max(abs(a-x),abs(b-y))==q and kit.inside(a-r-3,b-r-3) and kit.inside(a+r+3,b+r+3) then
      local ok=true
      for j=-r,r do for i=-r,r do if ok and i*i+j*j<=r*r+1 then local k=at(a+i,b+j) if shut(a+i,b+j) or rid[k]~=id or kit.wet(k) or kit.steep(a+i,b+j) then ok=false end end end end
      if ok then return a,b end
    end end end end
    error('No room near '..x..','..y,0)
  end
  for i,q in ipairs{{'bog_drake',152,434},{'bog_drake',242,440},{'marsh_wyvern',242,464},{'marsh_wyvern',170,410}} do
    local x,y=room(q[2],q[3],6,3)
    kit.field(x,y,5,{soft=3,name='Dragon nest '..i})
    for _,d in ipairs(q[1]=='bog_drake' and {{-3,-2,'bones'},{2,-3,'giantcap'},{-4,1,'fern'},{4,1,'bones'},{1,4,'fern'},{-2,3,'tallgrass'}} or {{-3,-3,'deadtree'},{3,-3,'deadtree'},{-3,1,'bones'},{2,2,'bones'},{0,4,'tallgrass'}}) do put(x+d[1],y+d[2],d[3]) end
    kit.spawn(q[1],x,y,1,{t=1500,r=2})
    Q.nests[i]={k=q[1],x=x+.5,y=y+.5}
  end

  -- The wire hangs at the foot of the rock, on the side of the viewer.
  do
    local nest for _,n in ipairs(places.wings.nests) do if n.id=='storm' then nest=n end end
    local best,most
    for r=4,12 do for k=0,31 do
      local a=k*pi/16
      local x,y=floor(nest.x+cos(a)*r),floor(nest.y+sin(a)*r)
      local free=true
      for j=0,1 do for i=0,1 do if kit.steep(x+i,y+j) or things[at(x+i,y+j)]>0 and solid[things[at(x+i,y+j)]].solid or kit.wet(at(x+i,y+j)) then free=false end end end
      local value=cos(a)*.7+sin(a)*.7-r*.16
      if free and (not most or value>most) then best,most={x,y},value end
    end end
    Q.wire={x=best[1]+.5,y=best[2]+.5}
    kit.path(best[1],best[2],{name='The way to the wire'})
  end

  -- The teacher stands in Copperholt, away from other people.
  for id,t in ipairs(places.towns) do if t.name=='Copperholt' then
    local done
    for r=5,t.r-3 do for k=0,31 do if not done then
      local a=k*.19635+r
      local x,y=floor(t.x+cos(a)*r),floor(t.y+sin(a)*r)
      local ok=true
      for b=-1,1 do for c=-1,1 do if not kit.free(x+c,y+b) or things[at(x+c,y+b)]>0 or build[at(x+c,y+b)]>0 then ok=false end end end
      for _,p in ipairs(places.people) do if (p.x-x)^2+(p.y-y)^2<16 then ok=false end end
      if ok then done=true kit.person('dragon_teacher','dragon_teacher',x,y,{town=id,name=require('more.drakes.words').teacher,title='who buried three brothers'}) end
    end end end
    assert(done,'No place for the teacher')
  end end
end
