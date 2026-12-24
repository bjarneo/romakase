-- What the pack of the wyrms adds to the picture: large things, trails, the door of ice, the bell, cracks, stones that fall, and the
-- shadow of Orm below the ice. The rules fill the lists of this module, and this module changes no rule.
local S={}
local floor,min,max,abs,sin,cos,pi,sqrt,atan2=math.floor,math.min,math.max,math.abs,math.sin,math.cos,math.pi,math.sqrt,math.atan2
local COL=16
S.falls={}                 -- Stones and ice on the way down: x, y, t, time, v, high and scale.
S.cracks={}                -- Tiles of white ice below a load: x, y and n, the picture 1 or 2.
S.door=1                   -- 1 is a closed door of ice, and 0 is an open one.
S.ring=0                   -- The seconds that the bell on the isle still swings.
S.shade=nil                -- The body below the ice: a list of places p, its length n, and a from 0 to 1.
S.soft=nil                 -- The wyrm that shows its soft link now. A red light and three signs above it lead the eye there.
S.tracks={}                -- The trails of today and of yesterday: soil, trail and old.

function S.game(G,P,L)
  local World,D=require 'world',require 'defs'
  local q=World.places.wyrms
  if not q or not love then return end
  local R,ids,cells
  local door,bell,frames,stones,crack={},{},{},{},{}
  local function columns(name,x,y,list)
    local b=P.big[name]
    local z,depth=World.base(World.at(x,y)),P.columns(b)
    for k=1,b.w/COL do
      local e={x=x,y=y,z=z,depth2=x+y+depth[k]-.02,sprite=ids[name..'_'..k]}
      if e.sprite then list[#list+1]=e end
    end
    return list
  end
  local function build()
    R=require 'render'
    ids,cells=R.sprites,{}
    for _,p in ipairs(q.props) do
      local c=floor(p.y/16)*64+floor(p.x/16)
      cells[c]=cells[c] or {}
      local l=columns(p.s,p.x,p.y,{})
      if p.s=='wyrm_skull' then l.lamp={x=p.x+2.5,y=p.y+3,z=l[1].z+10} end
      cells[c][#cells[c]+1]=l
    end
    for i=1,3 do stones[i]=ids['wyrm_fall_'..i] end
    for i=1,2 do crack[i]=ids['wyrm_crack_'..i] end
    columns('wyrm_door',q.door.x,q.door.y,door)
    if q.bell then
      local x,y=q.bell.x,q.bell.y
      bell={x=x,y=y,z=World.base(World.at(floor(x),floor(y))),lift=27,depth2=x+y+.3}
      for i=1,3 do frames[i]=ids['wyrm_bellbody_'..i] end
    end
  end
  -- A pool of flat pictures for the trails, the cracks and the shadow. No table is new in a frame.
  -- A flat picture comes before the figures that stand on it. low tells the renderer to draw the ground in front of it first, so no tile cuts it.
  local flat,used={},0
  local function lay(sprite,x,y,z,alpha,flip,scale,tint,deep)
    if not sprite then return end
    used=used+1
    local e=flat[used]
    if not e then e={} flat[used]=e end
    e.sprite,e.x,e.y,e.z,e.alpha,e.flip,e.scale,e.tint,e.lift,e.depth2=sprite,x,y,z,alpha,flip,scale,tint,0,x+y-(deep or 1.2)
    e.low=max(0,(scale or 1)*10+(deep or 1.2)*8)
    return e
  end
  local glow,dust={255,70,50,60},{136,104,255,20}
  local throat,cold,dark={96,190,255,70},{120,205,255,70},{8,18,34}
  G.on('scene',function(scene,draw)
    if not R then build() end
    used=0
    local h=G.hero
    local hx,hy=h.x,h.y
    local cx,cy=floor(hx/16),floor(hy/16)
    for b=cy-1,cy+1 do for a=cx-1,cx+1 do
      local l=cells[b*64+a]
      if l then for i=1,#l do
        local p=l[i]
        for k=1,#p do draw.push(p[k]) end
        if p.lamp then draw.lamp(p.lamp.x,p.lamp.y,p.lamp.z,throat) end
      end end
    end end
    -- The door of ice loses its height and its body while it melts.
    if S.door>0 and abs(q.door.x-hx)+abs(q.door.y-hy)<30 then
      local a=floor(255*min(1,S.door*1.6))
      for k=1,#door do local e=door[k] e.alpha,e.lift=a,-(1-S.door)*26 draw.push(e) end
      draw.lamp(q.door.x+1.5,q.door.y+.5,door[1].z+18,cold)
    end
    if q.bell and abs(q.bell.x-hx)+abs(q.bell.y-hy)<30 then
      local a=S.ring>0 and sin(S.ring*7)*min(1,S.ring/2) or 0
      bell.sprite=frames[a<-.3 and 1 or a>.3 and 3 or 2]
      draw.push(bell)
    end
    -- The trails. Fresh ones are clear, and the one of yesterday is almost full of snow again.
    for i=1,#S.tracks do
      local t=S.tracks[i]
      local p,n=t.trail,#t.trail/2
      -- The picture of each step follows the direction of the trail there.
      if not t.pics then
        t.pics={}
        for k=1,n do
          local j=min(n-1,k)
          t.pics[k]=ids['wyrm_track_'..t.soil..'_'..(floor(atan2(p[j*2+2]-p[j*2],p[j*2+1]-p[j*2-1])/pi*4+.5)%4)]
        end
      end
      for k=1,n do
        local x,y=p[k*2-1],p[k*2]
        if abs(x-hx)<15 and abs(y-hy)<15 then
          local far=(k-1)/n
          lay(t.pics[k],x,y,World.z(x,y),floor((t.old and 84 or 235)*(1-.4*far)*min(1,(n-k+2)/3)),nil,nil,nil,1.6)
          -- The Gloam Wyrm loses the light that it ate. Its fresh trail shines softly at night.
          if t.soil=='ash' and not t.old and k%2==0 then draw.lamp(x,y,World.z(x,y)+2,dust) end
        end
      end
    end
    for i=1,#S.cracks do local c=S.cracks[i] lay(crack[c.n],c.x+.5,c.y+.5,World.z(c.x+.5,c.y+.5),255,(c.x+c.y)%2==0,1.3) end
    -- Orm below the ice: a row of dark spots, thick in the middle, and one pale eye.
    local w=S.shade
    if w and w.n>0 then
      for i=1,w.n do
        local x,y=w.p[i*2-1],w.p[i*2]
        local u=i/w.n
        local s=.42+.6*sin(min(1,u*1.05+.2)*pi)
        lay(ids.shadow_4,x,y,World.z(x,y)-1,floor(200*w.a),nil,s,dark,2.4)
      end
      local e=lay(ids.shadow_1 or ids.shadow_2,w.p[1],w.p[2],World.z(w.p[1],w.p[2])-1,floor(230*w.a),nil,.6,S.eye,2.3)
      if e then draw.lamp(w.p[1],w.p[2],e.z,S.gleam) end
    end
    local m=S.soft
    if m and m.soft and not m.dead then
      local l,i=m.links,m.soft*3
      local beat=.5+.5*sin(G.time*7)
      glow[4]=54+26*beat
      draw.lamp(l[i],l[i+1],World.z(l[i],l[i+1])+12,glow)
      local e=lay(ids.wyrm_here,l[i],l[i+1],World.z(l[i],l[i+1]),255,nil,1,nil,-1.5)
      if e then e.lift=23+5*beat end
    end
    for i=1,#S.falls do
      local f=S.falls[i]
      local u=max(0,f.t/f.time)
      -- A stone falls faster and faster, and it shows only in the last part of its way.
      local up=f.high*(1-(1-u)^2)
      if u<.8 then
        local e=lay(stones[f.v],f.x,f.y,World.z(f.x,f.y),floor(255*min(1,(.8-u)*5)),f.v==2,f.scale or 1,nil,-.4)
        e.lift=up
      end
    end
    -- The stone that the hero threw.
    local s=L and L.stone
    if s then
      local u=1-s.t/s.time
      local x,y=s.x0+(s.x-s.x0)*u,s.y0+(s.y-s.y0)*u
      local e=lay(stones[1],x,y,World.z(x,y),255,nil,.3,nil,-.2)
      if e then e.lift=18*(1-u)+90*u*(1-u) end
    end
    for i=1,used do draw.push(flat[i]) end
    return #S.falls>0
  end,0.15)
end
S.eye={255,196,96}
S.gleam={255,170,60,26}
return S
