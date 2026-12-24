-- What the scene draws for the pack: the light of the gaze, the hero of stone, the shadow of a tiger in its leap, the cask of the herd,
-- the light at the next post of the race, and the drops of light at a person of stone. trial has the scene for the speed.
local V={}
function V.game(A,G,kit)
  local World,X=require 'world',require 'data'
  local floor,min,max,abs,sin,cos,sqrt,pi=math.floor,math.min,math.max,math.abs,math.sin,math.cos,math.sqrt,math.pi
  local S,H,Q=A.medusa,A.herd,A.wild
  local time=S.state

  -- The hero turns grey while the light is on him, and he becomes a statue of himself. ------------------------------------
  local grey={255,255,255}
  G.on('update',function()
    local work=false
    local h=G.hero
    local k=min(1,(time.look or 0)/S.LOOK)
    if k>.02 and not time.still then
      grey[1],grey[2],grey[3]=255-86*k,255-78*k,255-72*k
      h.tint=grey
    elseif h.tint==grey then h.tint=nil end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.greyT then work=true if m.greyT>G.time and not m.dead then m.tint=S.pale elseif m.tint==S.pale then m.tint,m.greyT=nil,nil end end
    end
    return k>.02 or work
  end,0.1)
  S.pale={150,150,160}
  if not love then return end
  local R=require 'render'
  local Models,Look=require 'models',require 'hero'
  local look=Look.look
  local base,stone
  -- The statue has the clothes that the hero wears. The game records it when the gaze begins, so it is ready for the moment.
  function S.statue()
    local h=G.hero
    local now=look(h,0)
    if now~=base then
      base=now
      local o={} for k,v in pairs(Look.options(h,0)) do o[k]=v end
      o.runes,o.flame,o.mist,o.glow,o.tip=nil,nil,nil,nil,nil
      stone=Models.look('stone',{of='human',look=o,still={act='flinch',u=.36}})
    end
    return stone
  end
  function Look.look(h,mount)
    if time.still and h==G.hero and not mount and not h.mount and not h.shade then return S.statue() end
    return look(h,mount)
  end

  local corner={} for i=0,15 do corner[i]=0 end
  -- A band of light between two places on the screen, soft at both sides. w1 and w2 are half of its width at its ends.
  local function band(x1,y1,x2,y2,w1,w2,r,g,b,a)
    local id=R.sprites.halo
    local s=R.S[id]
    local dx,dy=x2-x1,y2-y1
    local l=max(.01,sqrt(dx*dx+dy*dy))
    dx,dy=dx/l,dy/l
    local m=s.w/2
    corner[0],corner[1],corner[2],corner[3]=x1-dy*w1,y1+dx*w1,m,0
    corner[4],corner[5],corner[6],corner[7]=x2-dy*w2,y2+dx*w2,m,0
    corner[8],corner[9],corner[10],corner[11]=x2+dy*w2,y2-dx*w2,m,s.h
    corner[12],corner[13],corner[14],corner[15]=x1+dy*w1,y1-dx*w1,m,s.h
    R.patch(id,corner,r,g,b,a)
  end
  local now,mirror=0,nil
  local function shine(m,ox,oy)
    local g=m.gaze
    local ids=R.sprites
    local ex,ey=(m.x+m.fx*.3-m.y-m.fy*.3)*16+ox,(m.x+m.fx*.3+m.y+m.fy*.3)*8-m.z-(m.eyes or 39)+oy
    local t=g.t-S.WARN
    if t<0 then
      -- The eyes gather light before it opens.
      local k=max(0,min(1,g.t/S.WARN))
      k=k*k
      R.sprite(ids.halo,ex,ey,196,255,206,floor(220*k),false,.4+.7*k+.08*sin(now*30)*k)
      return
    end
    local k=min(1,t*5)*min(1,(S.OPEN-t)*3)
    if k<=0 then return end
    local q=g.mark
    local a0=math.atan2(q.dy,q.dx)
    -- Seven bands fill the cone, and they move a little, so the light seems to breathe.
    for i=-3,3 do
      local a=a0+i*q.half*.29+sin(now*1.7+i)*.02
      local far=q.r*(.95+.04*sin(now*3+i*1.7))
      local tx,ty=m.x+cos(a)*far,m.y+sin(a)*far
      local x,y=(tx-ty)*16+ox,(tx+ty)*8-World.z(tx,ty)-6+oy
      local soft=1-abs(i)*.13
      band(ex,ey,x,y,3,17,120,236,150,floor(50*k*soft))
      band(ex,ey,x,y,1.2,6,232,255,222,floor(34*k*soft))
    end
    -- Dust hangs in the light and runs away from her eyes.
    for j=0,11 do
      local u=(now*.42+j*.083)%1
      local a=a0+sin(j*2.4)*q.half*.8
      local tx,ty=m.x+cos(a)*q.r*u,m.y+sin(a)*q.r*u
      local x,y=(tx-ty)*16+ox,(tx+ty)*8-World.z(tx,ty)-8+oy
      R.sprite(ids.halo,x+(ex-x)*(1-u)*.5,y+(ey-y)*(1-u)*.8,236,255,226,floor(190*k*sin(u*pi)),false,.18)
    end
    R.sprite(ids.halo,ex,ey,214,255,214,floor(235*k),false,.72+.06*sin(now*27))
    -- A bright shield or the still water sends a thin line back.
    local h=G.hero
    if (time.back or 0)>0 then
      local x,y=(h.x+h.fx*.3-h.y-h.fy*.3)*16+ox,(h.x+h.fx*.3+h.y+h.fy*.3)*8-h.z-16+oy
      if time.pool then local w=time.pool x,y=(w.x-w.y)*16+ox,(w.x+w.y)*8-World.z(w.x-1.6,w.y)+oy end
      local n=min(1,time.back/.6)
      band(x,y,ex,ey,1.5+2*n,1.5+4*n,255,246,200,floor(190*n)) R.sprite(ids.halo,x,y,255,246,200,floor(220*n),false,.4+.4*n)
    end
  end
  local function glow(_,ox,oy)
    for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='medusa' and m.gaze then shine(m,ox,oy) end end
    local q=mirror
    if q then
      -- A column of light stands at the next post. The post is .7 tiles north of the point that the race counts.
      local x,y=(q.x-q.y+.7)*16+ox,(q.x+q.y-.7)*8-World.z(q.x,q.y)+oy
      local b=.8+.2*sin(now*4)
      band(x,y+2,x,y-96,9,3,255,206,110,floor(70*b)) band(x,y+2,x,y-96,3,1,255,240,190,floor(50*b))
      R.sprite(R.sprites.halo,x,y,255,206,110,floor(170*b),false,1.5)
    end
  end
  local pale,warm={206,255,214,70},{255,206,120,60}
  local dark={16,10,26}
  local function put(draw,x,y,z,id,scale,depth,tint,alpha)
    local e=draw.temp()
    e.x,e.y,e.z,e.sprite,e.scale,e.tint,e.alpha=x,y,z,id,scale,tint,alpha
    if depth then e.depth2=x+y+depth end
    draw.push(e)
    return e
  end
  G.on('scene',function(scene,draw)
    local ids=R.sprites
    local h=G.hero
    now=G.time
    if h.y>=require 'defs'.LAND then return end
    local lit=false
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='medusa' then
        if m.gaze then
          if not m.gaze.shown then m.gaze.shown=true S.statue() end
          lit=true
          m.eyes=(m.tall or 30)*1.32
          if m.gaze.t>S.WARN then draw.lamp(m.x+m.fx*2.5,m.y+m.fy*2.5,m.z+10,pale) end
        end
      elseif m.mob=='winged_tiger' then
        local deed=m.deed
        if deed and deed.row.id=='pounce' and not deed.done and deed.marks[1] then
          -- Its shadow lies in the mark before the tiger comes, and it grows.
          local q=deed.marks[1]
          local u=1-max(0,q.t)/q.time
          put(draw,q.x,q.y,World.z(q.x,q.y),ids.shadow_3,.5+2.3*u*u,-1.6,dark,floor(110+120*u))
        end
      elseif m.npc and m.npc.role=='plains_stone' and draw.visible(m) and G.count('gorgon_blood')>0 then
        local u=(now*.5+i*.3)%1
        put(draw,m.x+sin(now*2+i)*.2,m.y,m.z,ids.halo,.25,.5,pale,floor(230*sin(u*pi))).lift=6+u*30
      end
    end
    local K=H.cask
    if K and draw.visible(K) then put(draw,K.x,K.y,K.z,ids.herdjars_2 or ids.i_strong_wine,.8) end
    mirror=nil
    local r=H.race
    if r then mirror=H.mark() if mirror then draw.lamp(mirror.x,mirror.y,World.z(mirror.x,mirror.y)+10,warm) end end
    if lit or mirror then scene.glows[#scene.glows+1]=glow end
    return lit or mirror~=nil
  end,0.1)
end

function V.trial(A,T)
  local World,P,X=require 'world',require 'places',require 'data'
  T.scene('plains','5 centaurs in a charge on the steppe, and a herd of bison that runs',function()
    local q=P.plains.camp
    local h=T.go(q.x-24,q.y-2) T.hour(15) T.weather 'clear' T.alone()
    local G=require 'game'
    T.creatures('centaur_spear',4) T.creatures('centaur_bow',1)
    T.creatures('bison',5)
    -- The Headless Dancer belongs to the pack greek.
    if X.creatures.headless_giant then T.creatures('headless_giant',1) end
    local due=0
    return function(t)
      h.hp=h.max
      if t<due then return end
      due=t+5.4
      A.herd.lineT=G.time+5
      for _,m in ipairs(G.mobs) do
        if m.herd then m.turns={m.def.deeds[1]} elseif m.mob=='bison' then A.wild.flee(m,h,4) end
      end
    end
  end)
end
return V
