-- What the pack root adds to the picture: the large pictures, the rocks on their ropes, sap on fire, the current of the sap, the light of the
-- stumps, and the signs above the heads that sleep. The rules own all lists here, and this module changes no rule.
local V={}
local floor,min,max,abs,sin,cos,pi,sqrt=math.floor,math.min,math.max,math.abs,math.sin,math.cos,math.pi,math.sqrt
local COL=16
function V.game(G,P,R)
  local World,D=require 'world',require 'defs'
  local q=World.places.root
  if not q or not love then return end
  local wyrms=require 'more.wyrms'
  local LAND=D.LAND
  local ids,props
  local flame={}
  local valley=World.places.eight_valley
  -- The pool of the flat pictures. No table is new in a frame.
  local pool,used={},0
  local function put(sprite,x,y,z,o,deep)
    if not sprite then return end
    used=used+1
    local e=pool[used]
    if not e then e={} pool[used]=e end
    e.sprite,e.x,e.y,e.z,e.lift,e.alpha,e.scale,e.flip,e.tint,e.shadow,e.depth2,e.low=sprite,x,y,z,o or 0,255,nil,nil,nil,nil,x+y+(deep or 0),nil
    return e
  end
  local function big(name,x,y)
    local b=P.big[name]
    local z,depth=World.base(World.at(x,y)),wyrms.columns(b)
    local l={x=x,y=y}
    for k=1,b.w/COL do local s=ids[name..'_'..k] if s then l[#l+1]={x=x,y=y,z=z,depth2=x+y+depth[k]-.02,sprite=s,alpha=255,lift=0} end end
    return l
  end
  local function build()
    ids=require 'render'.sprites
    for i=1,4 do flame[i]=ids['flame_'..i] or ids.halo end
    props={}
    if q.nid then props[#props+1]=big('root_great',q.nid.root[1],q.nid.root[2]) end
    if q.spring then props[#props+1]=big('root_well',q.spring[1],q.spring[2]) end
    if q.hydra then for _,r in ipairs(q.hydra.rocks) do props[#props+1]=big('rock_frame',r.frame[1],r.frame[2]) end end
  end
  local gold,fire,ember,wound={255,196,92,120},{255,160,66,84,fire=true},{255,150,70,46},{255,120,60,40}
  local cold,red={150,200,255,40},{255,90,70,44}
  local hang={255,240,200}
  local function near(x,y,r) local h=G.hero return abs(x-h.x)<r and abs(y-h.y)<r end
  G.on('scene',function(scene,draw)
    if not props then build() end
    used=0
    local h=G.hero
    for i=1,#props do
      local l=props[i]
      if near(l.x,l.y,17) and World.together(l.x,l.y,h.x,h.y) then for k=1,#l do draw.push(l[k]) end end
    end
    local now=G.time
    if h.y>=LAND then
      -- The cave.
      if q.spring and near(q.spring[1],q.spring[2],14) and World.together(q.spring[1],q.spring[2],h.x,h.y) then gold[4]=118+8*sin(now*2.3) draw.lamp(q.spring[1]+1,q.spring[2]+1,World.z(q.spring[1]+1,q.spring[2]+1)+24,gold) end
      if q.nid and near(q.nid.x,q.nid.y,19) and World.together(q.nid.x,q.nid.y,h.x,h.y) then
        gold[4]=104+6*sin(now*1.9)
        draw.lamp(q.nid.root[1]+3.2,q.nid.root[2]+3.2,World.z(q.nid.root[1]+5,q.nid.root[2]+5)+34,gold)
      end
      -- Sap in a basin burns with a high flame. It rises fast and gets small at its end.
      local bowls=q.nid and near(q.nid.x,q.nid.y,19) and R.nidhogg.bowls
      if bowls then for i=1,#bowls do
        local b=bowls[i]
        if b.t>0 then
          local a=min(1,(9-b.t)*6)*min(1,b.t*.8)
          local z=World.z(b.x,b.y)
          for k=0,6 do
            local w=k<3 and (k-1)*.17 or sin(now*5+k*2.2+i)*.05*k
            local e=put(flame[floor(now*10+k*1.7+i)%4+1],b.x+w,b.y-w,z,15+(k<3 and 0 or (k-2)*8*a),.2+k*.01)
            if e then e.alpha,e.scale,e.flip=floor(240*a),(k<3 and 1.35 or 2.1-k*.2)*(.6+.4*a)*(1+.1*sin(now*9+k*1.9)),k%2==0 end
          end
          fire[4]=(118+14*sin(now*13+i))*a
          draw.lamp(b.x,b.y,z+34,fire)
        end
      end end
      local f=R.cellar.flames
      if f then for i=1,#f do
        local p=f[i]
        if near(p.x,p.y,12) then
          local a=min(1,p.t*5)*min(1,(4.2-p.t)*1.6)
          if i%4==1 then ember[4]=40+24*a draw.lamp(p.x,p.y,World.z(p.x,p.y)+8,ember) end
          for k=0,1 do
            local e=put(flame[floor(now*9+i*1.7+k*2)%4+1],p.x+k*.36-.18+sin(i*2.4)*.16,p.y-k*.34+.16,World.z(p.x,p.y),2+k,.1)
            e.alpha,e.scale=floor(235*a),(.95+.25*sin(now*7+i+k))
            if not ids.flame_1 then e.tint=hang end
          end
        end
      end end
    end
    -- The mire: a rock hangs, falls and rises again.
    local rocks=R.hydra.rocks
    if h.y<LAND and rocks then
      for i=1,#rocks do
        local r=rocks[i]
        if near(r.x,r.y,17) then
          local z=World.z(r.x,r.y)
          local swing=r.state=='up' and sin(now*1.3+i*2)*1.2 or 0
          local e=put(ids.root_rock,r.x,r.y,z,r.z,.2)
          if e then e.x,e.y=r.x+swing*.03,r.y-swing*.03 end
          -- The ropes, from the beam to the top of the rock.
          if r.state=='wind' or r.state=='up' then
            local from=r.z+38
            while from<80 do local k=put(ids.rope_line,r.x,r.y,z,from,.15) if not k then break end from=from+15 end
          end
          -- A shadow shows where it lands.
          local s=put(ids.shadow_4,r.x,r.y,z,0,-1.1)
          if s then s.alpha,s.scale,s.low=floor(110+70*(1-r.z/62)),1.1-.3*(r.z/62),20 end
        end
      end
      local m=R.hydra.find and R.hydra.find()
      if m and near(m.x,m.y,16) then
        for i=1,9 do
          local s,level=G.necks.state(m,i)
          if s=='stump' then
            -- The light in a stump beats faster until the new heads come.
            local x,y,z=G.necks.middle(m,i)
            wound[4]=34+level*6+10*sin(now*(5+level*2)+i)
            draw.lamp(x,y,z,wound)
          end
        end
      end
    end
    -- The valley: a sign above each head that sleeps.
    local m=R.serpent.find and h.y<LAND and valley and near(valley.cx,valley.cy,34) and R.serpent.find()
    if m and m.pool and m.hold~='sleep' then
      for i=1,8 do
        if G.necks.state(m,i)=='asleep' then
          local x,y=G.necks.place(m,i)
          red[4]=40+10*sin(now*6)
          draw.lamp(x,y,World.z(x,y)+10,red)
          local e=put(ids.wyrm_here,x,y,World.z(x,y),30+4*sin(now*6+i),1.6)
        end
      end
    end
    -- The leaves of the Green Staff fly around the hero.
    local n=R.gear.leaves or 0
    for i=1,n do
      local a=now*1.6+i*2*pi/n
      local e=put(ids.root_leaflet,h.x+cos(a)*.55,h.y+sin(a)*.55,h.z,(h.lift or 0)+20+3*sin(now*2+i*1.7),0)
      if e then e.flip=cos(a)<sin(a) end
    end
    for i=1,used do draw.push(pool[i]) end
  end,0.15)
end
return V
