-- What the scene draws for the pack: the large pictures, the teeth in the ground, stones and jars, the rock at the door,
-- the red thread, the beats of the drum, and the light of an open eye.
local V={}
local C=require 'more.greek.core'
local floor,min,max,sin,cos,pi,abs,sqrt=math.floor,math.min,math.max,math.sin,math.cos,math.pi,math.abs,math.sqrt
local COL=16                   -- The art script cuts a large picture into columns of 16 pixels.
-- The depth of each column of a large picture is the depth of the closest tile of its foot that this column covers.
local function columns(b)
  local n,out,f=b.w/COL,{},b.foot
  for k=1,n do
    local x0=(k-1)*COL-b.left
    for j=f[2],f[4] do for i=f[1],f[3] do
      local c=(i-j)*16
      if c-16<x0+COL and c+16>x0 then out[k]=max(out[k] or -99,i+j+1) end
    end end
  end
  for k=1,n do if not out[k] then for d=1,n do local q=out[k+d] or k>d and out[k-d] if q then out[k]=q break end end end end
  return out
end
V.columns=columns
local G,World,P,D
local cells,pic
local W
local function build(big)
  local ids=require('render').sprites
  local function row(name,n) local l={} for i=1,n do l[i]=ids[name..i] end return l end
  pic={teeth=row('greek_teeth_',3),thread=row('greek_thread_',6),ball=ids.greek_yarn,stone=ids.greek_stone,jar=ids.greek_jar,jarout=ids.greek_jar_out,
    rock=row('greek_doorrock_',2),glint=ids.greek_glint,here=ids.greek_here,pulse=row('greek_pulse_',4),crack=ids.greek_crack,ash=ids.greek_ash,thrown=row('greek_rock_',8)}
  require('more.greek.cyclops').rock=#pic.thrown==8 and pic.thrown or nil
  V.pic=pic
  cells={}
  for _,q in ipairs(P.props) do
    local b=big[q.s]
    local c=floor(q.y/16)*64+floor(q.x/16)
    cells[c]=cells[c] or {}
    local z=World.base(World.at(q.x,q.y))
    local depth=columns(b)
    for k=1,b.w/COL do
      local e={x=q.x,y=q.y,z=z,depth2=q.x+q.y+depth[k]-.02,sprite=ids[q.s..'_'..k]}
      if e.sprite then e.px,e.py=q.x,q.y cells[c][#cells[c]+1]=e end
    end
  end
end
local function props(draw,h)
  local cx,cy=floor(h.x/16),floor(h.y/16)
  for b=cy-1,cy+1 do for a=cx-1,cx+1 do
    local l=cells[b*64+a]
    if l then for i=1,#l do draw.push(l[i]) end end
  end end
end
local function sprite(draw,x,y,id,depth,lift,alpha)
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.depth2,e.lift,e.alpha=x,y,World.z(x,y),id,x+y+depth,lift,alpha
  draw.push(e)
  return e
end
V.sprite=sprite

-- The teeth. They stand up and shake, and then the ground opens.
local function teeth(draw,h,time)
  local S=require 'more.greek.sown'
  for i=1,#S.rows do
    local r=S.rows[i]
    if r.state~='up' and (r.x-h.x)^2+(r.y-h.y)^2<260 and S.ready(r) then
      for k=1,r.n do
        local x,y=S.slot(r.x,r.y,r.fx,r.fy,k,r.n)
        local s=r.shake
        local big=r.captain and k==floor((r.n+1)/2)
        local e=sprite(draw,x+sin(time*47+k)*.035*s,y,pic.teeth[big and 3 or k%2+1],-.1,s*3+abs(sin(time*31+k*2))*3*s)
        e.shadow=s>.2 and 1 or nil
      end
    end
  end
end
local function small(draw,h,time)
  for i=1,#C.stones do local s=C.stones[i] if s.t>0 then local e=sprite(draw,s.x,s.y,pic.stone,.3,s.lift) e.shadow=1 end end
  for i=1,#C.jars do local j=C.jars[i] sprite(draw,j.x,j.y,j.empty and pic.jarout or pic.jar,0,0,j.t<3 and floor(85*j.t) or nil) end
end

-- The door of the shepherd. The rock comes from the side and rolls.
local function door(draw,h,time)
  local Y=require 'more.greek.cyclops'
  local d,u=P.door,Y.door.u
  if (d.x-h.x)^2+(d.y-h.y)^2>420 then return end
  local k=u*u*(3-2*u)
  local x,y=d.x+.9+(1-k)*.4,d.y+4.2-k*3.4
  local e=sprite(draw,x,y,pic.rock[u>0 and u<1 and floor(time*9)%2+1 or 1],.8,u>0 and u<1 and abs(sin(time*20))*1.5 or 0)
  e.flip=u>0 and u<1 and floor(time*4.5)%2==1
end

-- The thread. Each tile has a piece by the sides of its neighbours. A light runs along it to the way out.
-- The pieces: 1 along x, 2 along y, 3 to 6 the corners east and south, south and west, west and north, north and east.
local turn={[1*16+2]=3,[2*16+1]=3,[2*16+4]=4,[4*16+2]=4,[4*16+8]=5,[8*16+4]=5,[8*16+1]=6,[1*16+8]=6}
local function side(a,b) local d=b-a return d==1 and 1 or d==W and 2 or d==-1 and 4 or 8 end
local function piece(p,i,n)
  local a=p and side(i,p) or n and side(i,n)
  local b=n and side(i,n) or a
  if not a then return 1 end
  if a==b or a+b==5 or a+b==10 then return (a==1 or a==4) and 1 or 2 end
  return turn[a*16+b] or 1
end
V.piece=function(p,i,n) W=W or require('defs').W return piece(p,i,n) end
local red={255,70,64,26}
local pale={255,236,150}
local function thread(draw,h,time)
  local M=require 'more.greek.minotaur'
  local l=M.thread()
  if not l or not M.inside(h.x,h.y) then return end
  local n=#l
  -- The light starts at the hero and goes back. It passes 9 tiles in a second.
  local wave=n-(time*9)%26
  for k=1,n do
    local i=l[k]
    local x,y=i%W+.5,floor(i/W)+.5
    if (x-h.x)^2+(y-h.y)^2<190 then
      local v=(k-wave)%26
      local e=sprite(draw,x,y,pic.thread[piece(l[k-1],i,l[k+1])],-1.6,0,v<4 and 255 or 200)
      if v<1.6 then e.tint=pale red[4]=20 draw.lamp(x,y,e.z+2,red) end
    end
  end
  if n>0 and not h.under then local e=sprite(draw,h.x-h.fx*.28,h.y-h.fy*.28,pic.ball,-.4,0) e.shadow=nil end
end

local eye={255,226,140,60}
local function eyes(draw,h,time)
  local Y=require 'more.greek.cyclops'
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.mob=='cyclops' and not m.dead and (m.x-h.x)^2+(m.y-h.y)^2<300 then
      if not m.blindT and G.time>=(m.eyeT or 0) and not m.wine and Y.bare(m,true) then
        -- The eye shines while a hit can find it.
        local low=m.deed.row.id=='club'
        -- His head goes down with the club, and it goes forward when the rock leaves his hands.
        local t=m.deed.t
        local far,up=.3,50
        if low then far,up=1.45,27 elseif t<.85 then far,up=1.15,38 elseif t>1.15 then far,up=.9,28 end
        local x,y=m.x+m.fx*far,m.y+m.fy*far
        local e=sprite(draw,x,y,pic.glint,m.fx+m.fy<-.4 and -.9 or 2.2,up,170+floor(85*sin(time*16)))
        e.scale=1+.18*sin(time*16)
        draw.lamp(x,y,m.z+up-2,eye)
      end
    end
  end
end
-- The hero hangs below the wool, so a sign over the ram shows where he is.
local own={240,232,210,40}
local function rider(draw,h,time)
  if not C.ride then return end
  sprite(draw,h.x,h.y,pic.here,1.4,58+sin(time*4)*2.5) draw.lamp(h.x,h.y,h.z+10,own)
end
-- A ring runs over the ground at each beat of the drum, and the fourth one is the largest.
local function beats(draw,h)
  local J=require 'more.greek.giant'
  -- A line of white ash. Who steps over it dances.
  local r=P.ring
  if (r[1]-h.x)^2+(r[2]-h.y)^2<420 then for k=0,43 do local a=k*pi/22 sprite(draw,r[1]+cos(a)*J.LINE,r[2]+sin(a)*J.LINE,pic.ash,-3,0,k%3==0 and 255 or 170) end end
  local p=J.pulse
  if not p or not p.x or p.t>.55 then return end
  local u=p.t/.55
  local e=sprite(draw,p.x,p.y,pic.pulse[min(4,1+floor(u*4))],-3,0,floor(230*(1-u)))
  e.scale=(p.n==4 and 1.5 or 1)*(1+u*.25)
end
-- The marks of the horns stay on a pillar for a minute.
local function pillars(draw,h)
  for i=1,#P.pillars do
    local q=P.pillars[i]
    if q.hit and G.time-q.hit<60 and (q[1]-h.x)^2+(q[2]-h.y)^2<260 then sprite(draw,q[1],q[2],pic.crack,.9,14,floor(255*min(1,(60-G.time+q.hit)/20))) end
  end
end

function V.game(game,big)
  G,World,P,D=game,C.World,C.P,C.D
  W=D.W
  -- The rules test has no screen, so it does not draw.
  if not love then return end
  local Models,Cast,H=require 'models',require 'cast',require 'hero'
  local plain,look,hang=H.look
  function H.look(h,mount)
    if not C.ride or h~=G.hero then return plain(h,mount) end
    local l=plain(h,mount)
    if l~=look then
      look=l
      local o=H.options(h)
      o.weapon,o.shield,o.mount=nil,nil,Cast.mounts.great_ram
      hang=Models.look('human',o)
    end
    return hang
  end
  G.on('scene',function(scene,draw)
    if not cells then build(big) end
    local h=G.hero
    local time=scene.time
    props(draw,h) teeth(draw,h,time) small(draw,h,time) eyes(draw,h,time) rider(draw,h,time)
    if h.y>=C.LAND then
      local l=C.level(P.court)
      if l==3 then thread(draw,h,time) pillars(draw,h) elseif C.level(P.hollow) then door(draw,h,time) end
    elseif P.ring then beats(draw,h) end
  end,.1)
end
return V
