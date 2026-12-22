-- Every figure in the game. Each model draws one pose into a sculpt surface.
local S=require 'sculpt'
local poses=require('motion').poses
local M={}
local sin,cos,pi,max=math.sin,math.cos,math.pi,math.max
local limb,ball,egg,tri,quad,box,dot=S.limb,S.ball,S.egg,S.tri,S.quad,S.box,S.dot
local ink,bone,steel,wood,gold=0x1a1026,0xf1e6c8,0xb9c4d6,0x8a5a34,0xf0b93a
local function pose(f) return poses[f] end

-- Weapons start at the hand and point along dx,dy,dz.
local function weapon(s,kind,x,y,z,dx,dy,dz,c,glow)
  local l=math.sqrt(dx*dx+dy*dy+dz*dz)
  dx,dy,dz=dx/l,dy/l,dz/l
  local function at(d) return x+dx*d,y+dy*d,z+dz*d end
  local function rod(a,b,r1,r2,col,g)
    local x1,y1,z1=at(a) local x2,y2,z2=at(b)
    limb(s,x1,y1,z1,x2,y2,z2,r1,r2,col,g)
  end
  c=c or steel
  if kind=='sword' then
    rod(-3,2,.85,.85,wood) rod(-3,-2,1,1,gold)
    rod(2,17,1.13,.32,c,glow)
    local a,b,d=at(2)
    limb(s,a-2.4*dz,b-1.5,d+2.4*dx,a+2.4*dz,b+1.5,d-2.4*dx,.8,.8,gold)
    local u,v,w=at(16)
    limb(s,a,b+.75,d+.55,u,v+.4,w+.3,.4,.28,0xfff7db,true)
  elseif kind=='knife' then rod(-1,1,.8,.8,wood) rod(1,8,1.1,.6,c,glow)
  elseif kind=='mace' then rod(-2,11,.9,.9,wood) local a,b,d=at(12) ball(s,a,b,d,2.9,c,glow) dot(s,a+1,b,d+1,0xffffff)
  elseif kind=='hammer' then
    rod(-3,13,.95,.95,wood) local a,b,d=at(13) limb(s,a,b-3.6,d,a,b+3.6,d,2.5,2.5,c,glow)
  elseif kind=='axe' or kind=='double' then
    rod(-3,14,.95,.95,wood)
    local a,b,d=at(11.5)
    local function edge(r,z) return {a+r*dz+z*dx,b,d-r*dx+z*dz} end
    for side=kind=='double' and -1 or 1,1,2 do
      quad(s,edge(-1,1.6),edge(4*side,2.6),edge(5*side,-4),edge(-1,-1.6),c,1,glow)
      quad(s,edge(4*side,2.6),edge(5*side,2),edge(6*side,-4),edge(5*side,-4),0xd6dada,1.2,true)
    end
    ball(s,a,b,d,1.7,c)
  elseif kind=='spear' then rod(-9,15,.85,.85,wood) rod(15,20,1.7,.4,c,glow)
  elseif kind=='staff' then
    rod(-9,12,.95,.95,wood) local a,b,d=at(13.5) ball(s,a,b,d,2.2,c,true)
  elseif kind=='bow' then
    local px,py,pz
    for i=-5,4 do
      local function q(j) local u=j/5 return x+2.4-u*u*4,y,z+u*9 end
      px,py,pz=q(i) local a,b,d=q(i+1)
      limb(s,px,py,pz,a,b,d,.9,.9,c)
    end
  elseif kind=='cross' then
    limb(s,x-2,y,z,x+7,y,z,1.1,1,wood) limb(s,x+6,y,z,x+3.5,y-5,z,.9,.7,c) limb(s,x+6,y,z,x+3.5,y+5,z,.9,.7,c)
  elseif kind=='pick' then
    rod(-3,11,.9,.9,wood) local a,b,d=at(11)
    limb(s,a+dz*5,b,d-dx*5-dz,a,b,d,.6,1.3,c) limb(s,a-dz*5,b,d+dx*5-dz,a,b,d,.6,1.3,c)
  elseif kind=='rod' then rod(-2,17,.8,.5,wood)
  elseif kind=='torch' then rod(-2,7,1,1.1,wood) local a,b,d=at(9) ball(s,a,b,d,2.4,0xffa531,true) ball(s,a,b,d+2,1.4,0xffe27a,true)
  end
end
M.weapon=weapon

-- A person. Options select the skin, clothes, armour and what the hands hold.
function M.human(s,o,f)
  local p=pose(f)
  s.k=(o.k or 1)*(s.density or 1)
  -- Turn a side pose just enough to separate the arms and feet.
  if math.abs(s.ca)<.01 then S.face(s,pi*(o.tusk and .38 or .41)) end
  if f==9 then s.lie=true end
  local skin,shirt,legs,boots=o.skin or 0xe0a878,o.shirt or 0x9a6a3c,o.legs or 0x5a4632,o.boots or 0x4a3222
  local arm=o.sleeve or shirt
  local human=not (o.tusk or o.bones or o.wings or o.horn or o.antler or o.snout)
  local w=(o.wide or 1)*(human and .88 or 1)
  local thin=o.thin and .62 or 1
  local lean=o.lean or 0
  local wind,hit,follow=p.wind,p.hit,p.follow
  local action=wind+hit+follow
  local b=p.bob-.7*wind-1.1*hit-1.5*follow
  local sw=p.swing
  local ride=o.mount and 1 or 0
  if ride==1 then b=b*.6+13 sw=0 end
  local hip,sh=13+b,24+b
  if human and ride==0 then hip,sh=hip+2.4,sh+2.5 end
  if o.tusk then sh=sh-1.4 end
  local fx=lean-1.6*wind+2.6*hit+1.7*follow
  -- Legs or the skirt of a robe.
  if o.robe and ride==0 then
    local function pleat(i,t)
      local a=i*pi/8
      local r=(t==0 and 5.75 or 3.95)*w+(i%2)*.48
      return {cos(a)*r+t*fx*.5+sw*(1-t)*.8,sin(a)*r,1+t*hip}
    end
    for i=0,15 do
      quad(s,pleat(i,0),pleat(i+1,0),pleat(i+1,1),pleat(i,1),o.robe)
      local a,b=pleat(i,0),pleat(i+1,0)
      limb(s,a[1],a[2],1,b[1],b[2],1,.7,.7,o.trim or o.robe)
    end
  else
    for d=-1,1,2 do
      if ride==1 then
        limb(s,0,d*3,hip,3,d*6,hip-2,2.1,2,legs) limb(s,3,d*6,hip-2,1,d*6.4,hip-8,1.8,1.6,boots)
      else
        local g=d*(sw*3.8-((f==1 or action>0) and 3.15 or 0)-hit-follow*.8)
        local up=max(0,p.lift*d)*2
        local knee=(human and 8 or 7)+b*.4+up
        limb(s,0,d*2.4*w,hip,g*.6+.6,d*2.6*w,knee,2.3*thin*w,1.9*thin*w,legs)
        limb(s,g*.6+.6,d*2.6*w,knee,g,d*2.7*w,1.8+up,1.9*thin,1.5*thin,o.greave or boots)
        if not o.bones then
          egg(s,g*.6+.6,d*2.6*w,knee,2.15,2.05,1.35,o.greave or boots)
          egg(s,g,d*2.7*w,2.9+up,1.9,1.75,.7,o.greave or wood)
          if o.greave then
            egg(s,g*.6+1,d*2.6*w,knee,2,2.1,.65,0x53505a)
            ball(s,g*.6+2,d*2.6*w,knee+.3,1.4,o.greave)
            egg(s,g,d*2.7*w,2.5+up,1.95,1.85,.45,0x54331c)
          end
        end
        egg(s,g+1.1,d*2.7*w,1.4+up,2.7*max(.8,thin),1.7*max(.8,thin),1.5,boots)
      end
    end
  end
  -- Cloak behind the back.
  if o.cloak then
    local function fold(i,t)
      local wave=sin(i*2.3+sw*.6-wind*.5+follow*.8)
      return {fx-2.2-t*(11+math.abs(sw)*3-i*.55+hit*4)+wave*(1+2*t)-sin(t*pi)*1.8,
              i*(1.25+t*1.45)+(sw*1.6+wind*2-follow*2)*t,sh+.5-t*(19+wave*2+i*1.1-hit*2-follow*3)+sin(t*pi)*wave*2}
    end
    for i=-3,2 do
      local c=i%2==0 and o.cloak or math.floor(o.cloak/65536*.68)*65536+o.cloak%65536
      local parts=s.density and 4 or 2
      for j=1,parts do
        local t,u=(j-1)/parts,j/parts
        quad(s,fold(i,t),fold(i+1,t),fold(i+1,u),fold(i,u),c)
      end
      local a,b=fold(i,1),fold(i+1,1)
      limb(s,a[1],a[2],a[3],b[1],b[2],b[3],.65,.6,o.cloak)
    end
  end
  -- Torso.
  if o.bones then
    limb(s,fx*.4,0,hip,fx,0,sh+1,1.1,1.1,shirt)
    for i=0,3 do
      local z=hip+3.5+i*2
      for d=-1,1,2 do limb(s,fx-1,d*.5,z,fx+1.2,d*3.2,z-.4,.75,.75,shirt) end
    end
    limb(s,0,-2.4,hip,0,2.4,hip,1.6,1.6,shirt)
  else
    egg(s,fx*.3,0,hip+1,3.3*w,4*w,3,o.belly or legs)
    limb(s,fx*.4,0,hip+2,fx,0,sh-1.6,3*w,3.9*w,shirt)
    egg(s,fx,0,sh-1.9,3.9*w,5.2*w,3.8,o.chest or shirt)
    if o.chest then
      for j=0,2 do egg(s,fx*.5,0,hip+3.2+j*1.45,3.6*w,4.05*w,.95,j==0 and shirt or o.chest) end
      if o.greave then
        for j=0,3 do
          egg(s,fx*.35,0,hip-1.7+j*.92,3.4*w,(5.3-j*.2)*w,.82,j%2==0 and 0x4e505d or 0x83858c)
        end
        for d=-1,1,2 do limb(s,fx+2,d*3.4,sh+.6,fx+3.65,0,sh-4,.32,.27,0xd7a448) end
      end
    end
    if o.quiver then
      limb(s,fx-4,-2,hip,fx-4,3,sh+1,1.7,1.9,0x724526)
      for j=-1,1 do limb(s,fx-4,3+j,sh+1,fx-4,5+j,sh+6-j%2,.48,.68,bone) end
    end
    if o.belt then
      for d=-1,1 do egg(s,fx*.4+.4,d*2,hip+2,3.6*w,2.6*w,.9,o.belt) end
      dot(s,fx*.4+4*w,0,hip+2,gold,3,2,1)
      if human then
        box(s,fx*.4+3.6*w,0,hip+2,.7,2.2,1.7,gold)
        egg(s,fx*.4+1.2,-3.6*w,hip+1.2,1.7,1.45,1.7,0x8b5029)
        dot(s,fx*.4+2,-4.6*w,hip+1.6,gold,1)
      end
    end
    if o.trim then dot(s,fx+4*w,-.5,sh-2,o.trim,3,2,3) end
  end
  if o.apron then
    local function apron(i,t)
      local a=i*pi/10
      local r=(3.8+1.9*t+i%2*.32)*w
      return {fx*.4+cos(a)*r+sw*t*.8,sin(a)*r,hip+1.5-t*(o.robe and 12 or 8)}
    end
    for i=-3,2 do quad(s,apron(i,0),apron(i+1,0),apron(i+1,1),apron(i,1),o.apron) end
    for d=-1,1,2 do limb(s,fx+2,d*3,sh+.5,fx*.4+3.5,d*1.8,hip+2,.65,.55,o.apron) end
  end
  if o.pauldron then for d=-1,1,2 do
    egg(s,fx,d*5.5*w,sh-2,3,2.7,1.2,o.pauldron)
    egg(s,fx,d*5.4*w,sh-.6,3.25,3,.56,0x393441)
    egg(s,fx,d*5.4*w,sh+.35,3.1,2.9,2.1,o.pauldron)
    dot(s,fx+1,d*7*w,sh+.7,0xffefcb,1.5,2)
    dot(s,fx+2.6,d*6.6*w,sh,gold,1)
  end end
  -- Keep the sword on the near side of the kite shield in the side and diagonal views.
  local hand=o.kite and -1 or 1
  local rx,ry,rz=2+sw*3.2,-6.6*w,14+b
  local lx,ly,lz=2-sw*3.2,6.6*w,14+b
  local dx,dy,dz=.5,-.1,.85
  local kind=o.weapon
  local ranged=kind=='bow' or kind=='cross'
  if o.weapon and not ranged then rx,rz=rx*.5+3,rz+1.5 end
  if ranged then lx,lz=4,14+b end
  if o.shield then lx,lz=o.kite and 5.5 or 5,(o.kite and 19 or 18)+b end
  if ride==1 then lx,ly,lz=6,2.4,14.5+b-1 if not o.weapon then rx,ry,rz=6,-2.4,13.5+b end end
  if kind=='spear' then dx,dz=.12,1 end
  if kind=='staff' then dx,dz=.1,1 end
  if kind=='sword' then rx,ry,rz,dx,dy,dz=rx-.8,-6*w,14+b,1,.23,-.44 end
  if kind=='axe' then rx,ry,dx,dz=rx+4,-2,.11,.99 end
  if o.tusk and kind=='axe' then lx,ly,lz=rx-1,1,rz-2 end
  if action>0 then
    local rest=1-action
    local function blend(idle,back,out,across) return rest*idle+wind*back+hit*out+follow*across end
    if ranged then
      lx,ly,lz=blend(lx,9,9,8)+fx,blend(ly,1,1,2),blend(lz,sh,sh,sh-3)
      rx,ry,rz=blend(rx,0,-1,2)+fx,blend(ry,-2,-3,-4),blend(rz,sh,sh,sh-4)
    elseif o.cast then
      rx,ry,rz=blend(rx,2,8,6),blend(ry,-5,-4,-4),blend(rz,sh+7,sh+2,sh-2)
      lx,ly,lz=blend(lx,2,8,6),blend(ly,5,4,4),blend(lz,sh+7,sh+2,sh-2)
      dx,dz=blend(dx,.3,.6,.45),blend(dz,1,1,1)
    elseif kind=='spear' or kind=='knife' or not kind then
      -- Keep the point level as the hand pulls back, then drive it straight ahead.
      rx,ry,rz=blend(rx,-3,10,7)+fx,blend(ry,-5,-1.5,-2),blend(rz,sh-5,sh-4,sh-5)
      dx,dy,dz=blend(dx,1,1,1),blend(dy,.2,.06,.06),blend(dz,.12,-.08,-.15)
      if kind=='spear' then lx,ly,lz=blend(lx,5,6,5),blend(ly,-3,-2,-2),blend(lz,sh-4,sh-4,sh-5) end
    else
      rx,ry,rz=blend(rx,-2.5,9,6)+fx,blend(ry,-7*w,-2,3),blend(rz,sh+4,sh-4,sh-11)
      -- Rotate the blade in an arc. Linear interpolation can reverse a blade at the top.
      local pitch=blend(math.atan2(dz,dx),2.13,-.13,-.57)
      dx,dy,dz=cos(pitch),blend(dy,-.22,.14,.63),sin(pitch)
      if o.tip and hit>.2 then S.sweep(s,rx,ry*hand,rz,pitch,dy*hand,o.tip,hit,o.glow and o.metal or 0xffefcd) end
      if kind=='double' or kind=='hammer' or kind=='staff' then
        lx,ly,lz=lx*rest+(rx-2*dx)*action,ly*rest+(ry-2*dy)*action,lz*rest+(rz-2*dz)*action
      end
    end
    if o.shield then lx,ly,lz=lx+wind-2*hit,ly+hit*2,lz+2*wind-1.5*follow end
  end
  if o.reach then lx,rx,lz,rz=lx+o.reach,rx+o.reach,lz+3,rz+3 end
  ly,ry,dy=ly*hand,ry*hand,dy*hand
  local ar=(o.bones and .95 or 1.75)*(o.arm or 1)
  local function armTo(hx,hy,hz,d)
    local sx,sy,sz=fx,d*5.3*w,sh-.6
    local ex,ey,ez=(sx+hx)/2-1.2,(sy+hy)/2+d*1.3,(sz+hz)/2-.6
    if human and not kind and not o.shield then
      local rest=1-action
      ex,hx,hz=ex-.9*rest,hx+1.35*rest,hz+1.8*rest
    end
    limb(s,sx,sy,sz,ex,ey,ez,ar*1.12,ar,arm)
    limb(s,ex,ey,ez,hx,hy,hz,ar,ar*.88,o.bracer or arm)
    if o.bracer or o.pauldron then
      local t=.63
      limb(s,ex,ey,ez,ex+t*(hx-ex),ey+t*(hy-ey),ez+t*(hz-ez),ar*1.15,ar*.95,o.bracer or boots)
    end
    ball(s,hx,hy,hz,ar*1.05,o.glove or skin)
  end
  if kind and not ranged then weapon(s,kind,rx,ry,rz,dx,dy,dz,o.metal,o.glow) end
  if ranged then weapon(s,kind,lx,ly,lz,1,0,0,o.metal or wood) end
  if ranged and wind>0 then limb(s,rx,ry+1,rz,lx+4,ly,lz,.6,.6,bone) end
  armTo(lx,ly,lz,hand) armTo(rx,ry,rz,-hand)
  if o.kite then
    local function point(u,v,k) return {lx+1.4-u*.32+k,ly-1+u*.95+k*.32,lz+v} end
    local function layer(w,h,k,col)
      quad(s,point(-w,h,k),point(w,h,k),point(w,-2,k),point(-w,-2,k),col)
      tri(s,point(-w,-2,k),point(w,-2,k),point(0,-h-2,k),col)
    end
    layer(5.1,6.3,0,0xd09642) layer(4.45,5.6,.48,o.shield)
    if s.density then
      local function branch(x,y,u,v)
        local a,b=point(x,y,.85),point(u,v,.85)
        limb(s,a[1],a[2],a[3],b[1],b[2],b[3],.35,.22,gold)
      end
      branch(0,-4,0,3.5)
      for d=-1,1,2 do branch(0,-1,2.65*d,1.8) branch(0,1,2.2*d,3.4) end
    end
    for d=-1,1,2 do
      local p=point(d*3.6,4.6,.7)
      dot(s,p[1],p[2],p[3],gold,1)
    end
  elseif o.shield then
    egg(s,lx+1.6,ly+.6,lz,1.3,4.6,5.4,o.shield) egg(s,lx+2.3,ly+.7,lz,1.2,2.6,3.2,o.crest or gold)
  end
  -- Head.
  local hx,hz=fx+.6+lean*.5,sh+5.1
  local hr=(o.head or 1)*(human and 2.78 or 3.35)
  egg(s,fx,0,sh+1.6,2.6,2.8,2.1,o.cloak or shirt)
  local function face(y)
    egg(s,hx,y,hz,hr*.95,hr*.92,hr*1.06,o.skull or skin)
    if o.tusk then egg(s,hx+hr*.5,y,hz-1.6,hr*.79,hr*.82,hr*.63,skin) end
    if o.snout then egg(s,hx+hr*.8,y,hz-1.2,hr*.55,hr*.55,hr*.42,o.snout) end
    for d=-1,1,2 do
      if o.bones or o.sockets then dot(s,hx+hr,y+d*hr*.42,hz+.3,ink,2,2,2) dot(s,hx+hr,y+d*hr*.42,hz+.1,o.eye or 0xff5a3c,3)
      else
        dot(s,hx+hr*.95,y+d*hr*.42,hz+.4,o.eye or ink,2,s.density or 1)
        if human and s.density then
          dot(s,hx+hr*.88,y+d*hr*.45,hz+1,0x5b3823,1.6,2)
          dot(s,hx+hr*.83,y+d*hr*.22,hz-1.15,0x733629,1.6,2)
        end
      end
      if o.tusk then
        if s.density then
          limb(s,hx+hr*.83,y+d*hr*.2,hz+1,hx+hr*.62,y+d*hr*.79,hz+1.55,.65,.44,skin)
          dot(s,hx+hr*1.2,y+d*.9,hz-1.4,ink,1.2,2)
          limb(s,hx+hr*.99,y+d*2,hz-2.6,hx+hr*1.24,y,hz-2.7,.23,.34,0x371f1a)
        end
        limb(s,hx+hr,y+d*2.3,hz-2.4,hx+hr*1.38,y+d*2.6,hz-.2,.89,.42,bone)
        dot(s,hx+hr*.8,y+d*2.5,hz+.3,ink,2,2,1)
        dot(s,hx+hr*.87,y+d*2.4,hz+.3,o.eye or gold,3)
      end
      if o.ear then tri(s,{hx,y+d*hr*.8,hz+1.4},{hx-.5,y+d*hr*.8,hz-1.2},{hx-1.4,y+d*(hr+o.ear),hz+2},skin,1) end
      if o.horn then
        limb(s,hx-.4,y+d*hr*.6,hz+2.6,hx-1,y+d*hr*1.3,hz+5,1.2,.9,o.horn) limb(s,hx-1,y+d*hr*1.3,hz+5,hx+.8,y+d*hr*1.15,hz+8,.9,.35,o.horn)
      end
      if o.antler then
        local a=o.antler
        limb(s,hx-.5,y+d*2,hz+3,hx-2,y+d*5,hz+8,.9,.7,a) limb(s,hx-2,y+d*5,hz+8,hx-1,y+d*8,hz+13,.7,.4,a)
        limb(s,hx-1.6,y+d*4,hz+6.4,hx+3,y+d*6,hz+9,.6,.4,a) limb(s,hx-2,y+d*5.4,hz+9,hx+2,y+d*8.5,hz+11,.6,.35,a)
      end
    end
    if o.beard then egg(s,hx+hr*.55,y,hz-hr*.8,hr*.55,hr*.7,hr*.8,o.beard) end
    if o.hair and not o.helm then
      egg(s,hx-1,y,hz+1.3,hr*1.02,hr*1.06,hr*.95,o.hair)
      if o.long then egg(s,hx-hr*.75,y,hz-2.2,hr*.5,hr*.95,hr*1.15,o.hair) end
    end
  end
  if o.twin then face(-4.4) face(4.4) else face(0) end
  local h=o.helm
  local hc=o.helmc or steel
  if h=='hood' then
    egg(s,hx-1.1,0,hz+.7,hr*1.16,hr*1.2,hr*1.2,hc) limb(s,hx-2,0,hz+3,hx-5.5,0,hz+1,2.2,.8,hc)
  elseif h=='cap' then egg(s,hx-.7,0,hz+1.8,hr*1.12,hr*1.14,hr*.86,hc)
  elseif h=='helm' then
    egg(s,hx-.5,0,hz+.25,hr*1.2,hr*1.18,hr*1.36,hc)
    egg(s,hx,0,hz+.36,hr*1.32,hr*1.31,.6,0x292936)
    egg(s,hx+.1,0,hz+1,hr*1.32,hr*1.3,.72,hc)
    egg(s,hx+1,0,hz-1.1,hr,hr*1.13,hr*.87,hc)
    limb(s,hx+3.4,-2.45,hz,hx+3.4,2.45,hz,.62,.62,ink)
    limb(s,hx+3.5,-2.6,hz+.85,hx+3.5,2.6,hz+.85,.36,.36,hc)
    for d=-1,1,2 do
      for j=1,3 do dot(s,hx+3.8-j*.3,d*j*.77,hz-1.7,ink,1,1,2) end
      dot(s,hx+.5,d*3.8,hz-.65,gold,1)
      dot(s,hx+2.15,d*3.35,hz,ink,2)
    end
    limb(s,hx+4,0,hz+.5,hx+4,0,hz-2.5,.32,.4,hc)
  elseif h=='great' then
    egg(s,hx-.3,0,hz+.4,hr*1.2,hr*1.2,hr*1.3,hc)
    for i=-2,2 do dot(s,hx+hr*1.15,i*.8,hz+.2,ink,3) end
    for i=0,4 do egg(s,hx-1-i*1.3,0,hz+5.4+sin(i*.8)*1.6,1.5,1.1,1.7,o.plume or 0xc93a3a) end
  elseif h=='dragon' then
    egg(s,hx-.4,0,hz+.8,hr*1.18,hr*1.18,hr*1.14,hc)
    for d=-1,1,2 do limb(s,hx-1,d*3,hz+3,hx-4,d*5.6,hz+7,1.2,.4,bone) dot(s,hx+hr*1.1,d*1.6,hz,0xffd34a,3,2,1) end
  elseif h=='hat' then
    for i=0,7 do egg(s,hx-.5-i*.35,0,hz+2.8+i*1.15,hr*(1.0-i*.115),hr*(1.0-i*.115),1.1,hc) end
    egg(s,hx-.2,0,hz+2.3,hr*1.65,hr*1.65,.8,hc)
  elseif h=='brim' then egg(s,hx,0,hz+2.4,hr*1.6,hr*1.6,.8,hc) egg(s,hx-.2,0,hz+3.4,hr*.95,hr*.95,2.2,hc)
  elseif h=='crown' then
    for i=0,7 do local a=i*pi/4 limb(s,hx+cos(a)*3.5,sin(a)*3.5,hz+2.6,hx+cos(a)*4.1,sin(a)*4.1,hz+(i%2==0 and 7 or 4.6),.95,.45,hc,o.crownGlow) end
  end
  if o.wings then
    local flap=(p.atk>0 and 5 or 0)+p.bob*3
    for d=-1,1,2 do
      local a={fx-2,d*2,sh} local b1={fx-6,d*13,sh+9+flap}
      local c1,c2,c3={fx-7,d*21,sh+1+flap*.8},{fx-6,d*14,sh-5+flap*.4},{fx-4,d*7,sh-8}
      tri(s,a,b1,c1,o.wings) tri(s,a,c1,c2,o.wings) tri(s,a,c2,c3,o.wings)
      limb(s,a[1],a[2],a[3],b1[1],b1[2],b1[3],1.1,.9,shirt) limb(s,b1[1],b1[2],b1[3],c1[1],c1[2],c1[3],.9,.4,shirt)
    end
  end
  if o.tail then
    limb(s,-3,0,hip,-8,sw*2,hip-6,1.5,1,o.tail) limb(s,-8,sw*2,hip-6,-12,sw*3+1,hip-3,1,.4,o.tail)
  end
end

-- A four-legged animal.
function M.beast(s,o,f)
  local p=pose(f)
  s.k=(o.k or 1)*(s.density or 1)
  if f==9 then s.lie=false end
  local L,R,H=o.len or 9,o.girth or 4,o.leg or 8
  local c,belly=o.c,o.belly or o.c
  local horse=o.tail=='hair'
  local b=p.bob
  local lung=-2*p.wind+4*p.hit+p.follow
  if f==9 then H,b=1.5,0 end
  local z=H+R*.5+b
  for i=-1,1,2 do for d=-1,1,2 do
    local g=(p.swing*3+((f==1 or p.wind+p.hit+p.follow>0) and 1.75 or 0))*i*d
    if f==9 then limb(s,i*L*.6,d*R*.7,R*.7,i*L*.6+2,d*(R+4),1.2,o.lr or 1.5,1,o.legs or c)
    else
      local up=max(0,p.lift*i*d)*1.6
      limb(s,i*L*.68+lung*.3,d*R*.62,z,i*L*.68+g*.5+(i<0 and -1 or .4),d*R*.68,H*.5+up,(o.lr or 1.5)*1.35,o.lr or 1.5,o.legs or c)
      if horse then
        local x,y=i*L*.68+g,d*R*.7
        egg(s,i*L*.6+lung*.3,d*R*.48,z-.8,3,2.24,4.7,c)
        limb(s,x-g*.5+(i<0 and -1 or .4),d*R*.68,H*.5+up,x,y,1.1+up,1.12,.8,o.mane2)
        limb(s,x,y,3.8+up,x+.1,y,1.2+up,.88,1,o.sock)
        egg(s,x+.4,y,.72+up,1.44,1.25,.79,0x332829)
      else
        limb(s,i*L*.68+g*.5+(i<0 and -1 or .4),d*R*.68,H*.5+up,i*L*.68+g,d*R*.7,1.1+up,o.lr or 1.5,(o.lr or 1.5)*.9,o.sock or o.legs or c)
      end
      if o.tail=='bush' then egg(s,i*L*.68+g+.6,d*R*.7,1+up,1.65,1.1,.9,belly) end
    end
  end end
  limb(s,-L*.6+lung*.3,0,z+(o.rump or 0),L*.55+lung*.6,0,z+(o.hump or 0),R*(o.hind or 1),R*(o.front or 1.05),c)
  if o.tail=='bush' then
    for i=-1,1,2 do
      egg(s,i*L*.58+lung*.4,0,z-.75,R*1.08,R*1.07,R*1.29,c)
      for j=0,18 do
        local a=j*.39-3.3
        local x=i*L*.55+lung*.4+a
        local t=z+R*.92-(j%4)*.71
        limb(s,x,R*.72,t,x-1.2,R*.92,t-1,.72,.44,j%3==1 and belly or o.crest or c)
      end
    end
  end
  if belly~=c then egg(s,lung*.4,0,z-R*.45,L*.75,R*.75,R*.62,belly) end
  if o.wool then for i=-2,2 do for d=-1,1 do ball(s,i*L*.32,d*R*.55,z+R*.45-math.abs(d)*1.2+(i%2)*.5,R*.62,o.wool) end end end
  if o.stripe then for i=-2,2 do limb(s,i*2.6,-R*.7,z+R*.65,i*2.6,R*.7,z+R*.65,.8,.8,o.stripe) end end
  local nx,nz=L*.7+lung,z+(o.hump or 0)+R*.3
  local hx,hz=nx+(o.neck or 4),nz+(o.neckz or 3)
  if f==9 then hz=R*.8 nz=R end
  hz,hx=hz+2*p.wind-2*p.hit,p.hit+hx
  limb(s,nx-1,0,nz,hx,0,hz,(o.nr or R*.62)*1.2,o.nr or R*.62,o.mane or c)
  if horse then
    -- The mane follows the neck as the head moves forward.
    for i=0,12 do
      local u=i/12
      local x,y,t=nx-2.8+(hx-nx+.9)*u,2+i%3*.19,nz+2.3+(hz-nz)*u
      limb(s,x,0,t,x-1,y,t-3.8+i%3*.46,1.32,.38,i%4==0 and c or o.crest)
    end
  elseif o.crest then
    for i=0,9 do
      local u=i/9
      local x=nx-2+(hx-nx)*u
      local top=nz+(hz-nz)*u+R*.78
      limb(s,x,0,top,x-2-i%2,0,top+1,1.45,.45,o.crest)
      for d=-1,1,2 do limb(s,x,d,top,x-2,d*R*.83,top-R*.95,1.2,.6,i%3==0 and o.crest or c) end
    end
  end
  local hr=o.head or 3
  egg(s,hx+hr*.3,0,hz,hr*1.05,hr*.88,hr*.92,o.face or c)
  local nose=hx+hr*(o.snout or 1.7)
  local muzzle=hz-hr*(horse and 1.14 or .45)
  limb(s,hx+hr*.7,0,hz-hr*.25,nose,0,muzzle,hr*.62,hr*.45,o.muzzle or o.face or c)
  if horse then egg(s,nose,0,muzzle,1.4,1.6,1.5,o.crest) end
  dot(s,nose+hr*.4,0,muzzle+hr*.1,o.nose or ink,2,1,1)
  for d=-1,1,2 do
    dot(s,hx+hr*.95,d*hr*.55,hz+hr*.3,o.eye or ink,2.4)
    if o.ears=='long' then limb(s,hx-.5,d*hr*.4,hz+hr*.7,hx-2,d*hr*.6,hz+hr*2.4,.95,.7,c)
    elseif o.ears=='round' then ball(s,hx-hr*.2,d*hr*.75,hz+hr*.8,hr*.36,c)
    elseif o.ears=='flop' then limb(s,hx,d*hr*.8,hz+hr*.4,hx-.6,d*hr*1.5,hz-hr*.1,1,.7,c)
    else tri(s,{hx+.6,d*hr*.3,hz+hr*.6},{hx-.9,d*hr*.8,hz+hr*.5},{hx-.4,d*hr*.75,hz+hr*1.6},c,1) end
    if o.horn=='antler' then
      local a=bone
      limb(s,hx-.5,d*1.2,hz+hr*.8,hx-2,d*4,hz+7,.8,.6,a) limb(s,hx-2,d*4,hz+7,hx-1,d*5.6,hz+11,.6,.4,a)
      limb(s,hx-1.6,d*3.2,hz+5.4,hx+2.4,d*4.6,hz+8,.55,.4,a)
    elseif o.horn=='bull' then limb(s,hx,d*hr*.8,hz+hr*.6,hx,d*hr*1.7,hz+hr*.9,1,.8,bone) limb(s,hx,d*hr*1.7,hz+hr*.9,hx+1.4,d*hr*1.8,hz+hr*1.9,.8,.35,bone)
    elseif o.horn=='ram' then limb(s,hx-.5,d*hr*.7,hz+hr*.7,hx-2.4,d*hr*1.3,hz+hr*.2,1.2,1,0xc9b48a) limb(s,hx-2.4,d*hr*1.3,hz+hr*.2,hx+.2,d*hr*1.5,hz-hr*.7,1,.5,0xc9b48a) end
    if o.tusk then limb(s,hx+hr*1.3,d*1.5,hz-hr*.7,hx+hr*1.7,d*2.3,hz+hr*.2,.7,.35,bone) end
  end
  local tz=z+(o.rump or 0)
  if o.tail=='bush' then
    limb(s,-L*.8,0,tz+R*.3,-L-4,p.swing*1.5,tz-2,1.55,2.2,o.tailc or c)
    limb(s,-L-4,p.swing*1.5,tz-2,-L-8,p.swing*2,tz-3.5,2,.45,o.crest or belly)
  elseif horse then
    for j=-2,2 do
      local x,y=-L-2.2+j*.25,p.swing*1.6+j*.53
      limb(s,-L*.85,0,tz+R*.62,x,y,tz-5,.93,.78,o.mane2)
      limb(s,x,y,tz-5,x-p.swing-1.5,y,tz-10+j*.7,.84,.22,o.mane2)
    end
  elseif o.tail=='thin' then limb(s,-L*.8,0,tz,-L-6,p.swing*2,tz-2,.9,.7,o.tailc or c) limb(s,-L-6,p.swing*2,tz-2,-L-11,-p.swing*2,tz-3,.7,.4,o.tailc or c)
  elseif o.tail=='tuft' then ball(s,-L*.95,0,tz+R*.6,1.7,o.tailc or bone) end
  if o.saddle then
    local strap=0x361e17
    egg(s,-.5,0,z+R*.87,4.7,R*.94,1.7,o.saddle)
    for d=-1,1,2 do
      local y=d*R
      box(s,-.8,y,z+1.6,8.2,.8,4.8,0x66311d)
      box(s,-.8,y+d*.46,z-.5,8.3,.4,.55,0xd09b55)
      limb(s,0,y,z+3.2,0,y+d*.8,z-R,.67,.5,strap)
      box(s,-3.3,y+d*.7,z+1,3.4,1.5,3.5,o.saddle)
      dot(s,-3.3,y+d*1.5,z+1,gold,2,2,2)
      limb(s,hx,d*hr*.82,hz+2,nose,d*1.5,muzzle,.42,.45,strap)
      limb(s,nose,d*1.5,muzzle,nx-1,y,z+1,.32,.34,strap)
      limb(s,nx-1,y,z+1,0,y,z+3.2,.34,.38,strap)
      ball(s,nose,d*1.5,muzzle,.59,gold)
    end
    limb(s,nose,-1.5,muzzle,nose,1.5,muzzle,.63,.63,strap)
  end
  if o.flame then for i=0,4 do local u=i/4 limb(s,nx-2+(hx-nx)*u,0,nz+3+(hz-nz)*u,nx-5+(hx-nx)*u,0,nz+7+(hz-nz)*u,1.4,.4,i%2==0 and 0xff7a2a or 0xffc93c,true) end end
end

local function many(n,fn) for i=0,n-1 do fn(i) end end
function M.slime(s,o,f)
  s.k=o.k or 1
  local sq=({1,1.12,.9,1.12,.9,.78,1.3,1,.35})[f]
  local r=8/math.sqrt(sq)
  egg(s,0,0,5*sq,r,r,6*sq,o.c)
  if f~=9 then
    ball(s,-2,2,6*sq,2.6,o.core or 0xf4ffd2,true)
    for d=-1,1,2 do dot(s,r,d*2.6,6*sq,ink,3,2,2) end
    dot(s,r,0,4*sq,ink,3,2,1)
  end
end
function M.spider(s,o,f)
  s.k=o.k or 1
  local p=pose(f)
  local z=f==9 and 2.5 or 6+p.bob*.5
  local lung=p.atk==2 and 3 or p.atk==1 and -2 or 0
  for d=-1,1,2 do many(4,function(i)
    local a=(i-1.5)*.55
    local g=p.swing*(i%2==0 and 1 or -1)*d*1.6
    local kx,ky=sin(a)*8+g+lung,d*(cos(a)*7+2)
    local tx,ty=sin(a)*14+g*1.6+lung*.4,d*(cos(a)*11+3)
    if f==9 then tx,ty=tx*.5,ty*.5 end
    local up=i==0 and p.atk==1 and 6 or 0
    limb(s,2+lung,d*1.5,z,kx,ky,z+4+up,1.1,.9,o.leg or o.c) limb(s,kx,ky,z+4+up,tx,ty,.6+up,.9,.5,o.leg or o.c)
  end) end
  egg(s,-6+lung*.5,0,z+2,6.2,5.4,5,o.c) egg(s,-7+lung*.5,0,z+5,3,2.4,2.6,o.mark or 0xd94f4f)
  egg(s,3+lung,0,z+.6,3.8,3.4,3,o.c)
  many(4,function(i) dot(s,7+lung,(i-1.5)*1.3,z+1.4,o.eye or 0xff4949,3) end)
  if o.sting then
    local px,pz=-10,z+3
    many(6,function(i) local a=i*.42 local nx,nz=-12+sin(a)*3+i*1.6*(p.atk==2 and 1.5 or 1),z+3+i*2.8 limb(s,px,0,pz,nx,0,nz,1.6,1.4,o.c) px,pz=nx,nz end)
    limb(s,px,0,pz,px+4,0,pz-2,1.3,.4,o.mark)
    for d=-1,1,2 do limb(s,5+lung,d*3,z,11+lung,d*6,z,1.3,1.4,o.c) egg(s,13+lung,d*5,z,2.8,1.8,1.6,o.c) end
  end
end
function M.serpent(s,o,f)
  s.k=o.k or 1
  local t=(f>=2 and f<=5) and (f-1)*pi/2 or 0
  local up=(f==6 and 5 or f==7 and -2 or 0)+(o.rise or 0)
  if f==9 then up=-6 end
  local px,py,pz
  many(12,function(i)
    local u=i/11
    local x=-16+i*2.5
    local y=sin(i*.85+t)*3.4*(1-u*.4)
    local z=1.8+max(0,u-.55)*(16+up*2.2)
    if f==9 then z=1.8 end
    if i>0 then limb(s,px,py,pz,x,y,z,.7+u*2,.9+u*2.1,i%2==0 and o.c or o.band or o.c) end
    px,py,pz=x,y,z
  end)
  local lung=f==7 and 5 or 0
  if o.fin then many(5,function(i) tri(s,{-8+i*4,0,3+i*1.5},{-5+i*4,0,3+i*1.5},{-8+i*4,0,8+i*2.4},o.fin,1) end) end
  egg(s,px+1.5+lung,py,pz+.6,3.6,2.7,2.2,o.c)
  for d=-1,1,2 do dot(s,px+4+lung,py+d*1.7,pz+1.6,o.eye or 0xffd34a,3) end
  if f~=9 then limb(s,px+4+lung,py,pz,px+7.5+lung,py,pz-.4,.5,.4,0xe8455a) end
end
function M.bat(s,o,f)
  s.k=o.k or 1
  local w=({4,8,2,-5,2,9,-4,2,0})[f]
  local z=f==9 and 2 or 16+({0,1,0,-1,0,2,-3,0,0})[f]
  for d=-1,1,2 do
    tri(s,{1.5,d*1.5,z+1},{0,d*8,z+w},{-3,d*1.5,z-1},o.wing or o.c) tri(s,{0,d*8,z+w},{-1,d*15,z+w*.4},{-3,d*7,z+w*.3-2},o.wing or o.c)
    tri(s,{0,d*8,z+w},{-3,d*7,z+w*.3-2},{-3,d*1.5,z-1},o.wing or o.c)
  end
  egg(s,0,0,z,3,2.6,3,o.c) ball(s,1.8,0,z+3,2.4,o.c)
  for d=-1,1,2 do tri(s,{1.6,d*.7,z+5},{1.6,d*2.2,z+4.6},{1,d*2.2,z+8},o.c,1) dot(s,4.2,d*1,z+3.4,o.eye or 0xffd34a,2) end
end
function M.bird(s,o,f)
  s.k=o.k or 1
  local p=pose(f)
  local dip=p.atk==2 and -3 or 0
  if f~=9 then for d=-1,1,2 do limb(s,p.swing*d*1.6,d*1.2,4,p.swing*d*2.4+.6,d*1.2,.7,.6,.6,0xe8a13c) end end
  local z=f==9 and 2.4 or 5.4+p.bob*.4
  egg(s,-.5,0,z,4.2,2.9,3.1,o.c) tri(s,{-3,-1,z+1},{-3,1,z+1},{-7.5,0,z+4},o.tail or o.c,1)
  for d=-1,1,2 do egg(s,-.6,d*2.5,z+.3,2.9,.9,2,o.wing or o.c) end
  limb(s,2.6,0,z+1,4,0,z+4+dip,1.7,1.5,o.neck or o.c)
  limb(s,5.2,0,z+4+dip,7.2,0,z+3.6+dip,.8,.4,0xf0a83a)
  dot(s,5.2,-1,z+5+dip,ink,2) dot(s,5.2,1,z+5+dip,ink,2)
  if o.comb then many(3,function(i) ball(s,2.6+i*1.1,0,z+6+dip,.9,o.comb) end) end
end
function M.ghost(s,o,f)
  s.k=o.k or 1
  local p=pose(f)
  local z=6+p.bob*1.2
  if f==9 then z=1 end
  many(8,function(i)
    local u=i/7
    egg(s,-3+u*3+sin(i*1.2+f)*.8*(1-u),sin(i*1.5+f*1.6)*1.6*(1-u),z+u*13,1.2+u*3.2,1.4+u*4,2.2,o.c)
  end)
  local r=p.atk==2 and 9 or p.atk==1 and 1 or 5
  for d=-1,1,2 do limb(s,.5,d*4.4,z+12.5,r,d*5,z+10+(p.atk==1 and 6 or 0),1.6,.9,o.c) many(3,function(i) limb(s,r,d*5,z+10+(p.atk==1 and 6 or 0),r+3,d*5+(i-1)*1.6,z+9+(p.atk==1 and 7 or 0),.6,.35,o.claw or bone) end) end
  egg(s,1,0,z+18,3.6,3.5,4.2,o.hood or o.c) egg(s,2.6,0,z+17.6,2.6,2.5,3,0x181024)
  for d=-1,1,2 do dot(s,5.4,d*1.2,z+18,o.eye or 0x8ff7ff,3,1,2) end
  if o.crown then many(6,function(i) local a=i*pi/3 limb(s,1+cos(a)*3.2,sin(a)*3.2,z+21,1+cos(a)*3.8,sin(a)*3.8,z+25,.9,.4,o.crown) end) end
end
function M.golem(s,o,f)
  s.k=o.k or 1
  local p=pose(f)
  local c,h=o.c,o.core or 0x74f2ff
  local b=p.bob
  if f==9 then
    many(7,function(i) box(s,sin(i*2.2)*8,cos(i*1.7)*8,2.4,6,5,5,c,i*.8) end) return
  end
  for d=-1,1,2 do
    local g=p.swing*d*3
    box(s,g,d*4.4,3.4+max(0,(p.lift or 0)*d)*1.5,6,5,7,c) 
  end
  local lean=p.atk==2 and 3 or 0
  box(s,lean*.4,0,11+b,7,10,7,c) box(s,lean,0,19+b,9,15,10,c)
  local u=p.atk==1 and 13 or p.atk==2 and -1 or 0
  for d=-1,1,2 do
    local x=lean+(p.atk==2 and 8 or 1)-p.swing*d*2.4
    box(s,lean,d*9.6,20+b,6,6,6,c) box(s,x,d*10.4,12.5+b+u,6.4,6.4,8.6,c)
  end
  box(s,lean+2,0,26.5+b,7,8,6,c)
  for d=-1,1,2 do dot(s,lean+6.6,d*1.8,27+b,h,3,2,1) end
  ball(s,lean+4.4,0,19.5+b,2,h,true)
  if o.spike then for i=-1,1 do limb(s,lean-2,i*5,24+b,lean-4,i*6.4,31+b-math.abs(i)*2,2,.4,o.spike) end end
  if o.flame then many(9,function(i) local a=i*2.4 limb(s,lean+cos(a)*4,sin(a)*6,24+b,lean+cos(a)*4-1,sin(a)*6,29+b+(i*5+f*3)%5,1.8,.4,i%2==0 and 0xff7a2a or 0xffc93c,true) end) end
end
function M.treant(s,o,f)
  s.k=o.k or 1
  local p=pose(f)
  local b=p.bob*.5
  local c,l=o.c or 0x6b4a2e,o.leaf or 0x5f8f3a
  if f==9 then limb(s,-8,0,3,8,0,3,3.4,4,c) many(5,function(i) ball(s,8+sin(i)*3,(i-2)*3,3,3,l) end) return end
  many(4,function(i) local a=i*pi/2+.6 limb(s,0,0,6,cos(a)*7+p.swing*cos(i*pi)*2,sin(a)*6,.8,2,1,c) end)
  limb(s,0,0,5,0,0,22+b,3.6,4.2,c)
  local r,u=p.atk==2 and 12 or 5,p.atk==1 and 12 or p.atk==2 and 0 or -2
  for d=-1,1,2 do
    limb(s,0,d*3,19+b,3,d*9,17+b+u*.5,1.8,1.4,c) limb(s,3,d*9,17+b+u*.5,r,d*8,13+b+u,1.4,1.1,c)
    many(3,function(i) limb(s,r,d*8,13+b+u,r+4,d*8+(i-1)*2.6,11+b+u,.8,.4,c) end)
  end
  many(9,function(i) local a=i*2.4 ball(s,cos(a)*(i%3+2)*1.7-1,sin(a)*(i%3+2)*1.9,26+b+i%3*2.2,3.3,i%2==0 and l or o.leaf2 or l) end)
  for d=-1,1,2 do dot(s,4,d*1.7,17.5+b,0xffd34a,3,2,2) end
  dot(s,4,-1,13.5+b,ink,3,3,1)
end
-- A dragon with a long neck and two wings.
function M.dragon(s,o,f)
  s.k=o.k or 1
  local p=pose(f)
  local c,b=o.c,o.belly or 0xe8c070
  local z=f==9 and 4 or 9+p.bob
  local fly=f==9 and -6 or ({6,12,4,-3,4,14,2,6})[f]
  for i=-1,1,2 do for d=-1,1,2 do
    local g=p.swing*i*d*2.6
    if f~=9 then limb(s,i*6,d*4,z,i*6+g*.4+1.5,d*6,z*.5,2.6,1.8,c) limb(s,i*6+g*.4+1.5,d*6,z*.5,i*6+g,d*6,1.2,1.8,1.4,c) end
  end end
  limb(s,-7,0,z+1,7,0,z+2,4.6,5.2,c) egg(s,1,0,z-1,8,3.8,3.4,b)
  local px,py,pz,pr=-9,0,z+1,3.6
  many(7,function(i)
    local x,y,zz,r=-12-i*2.8,sin(i*.6+f*.7)*(i*.55),max(1.2,z-i*1.7),3.2-i*.4
    limb(s,px,py,pz,x,y,zz,pr,r,c) if i%2==0 then limb(s,x,y,zz+r,x-1,y,zz+r+2.6,.9,.3,o.spike or bone) end
    px,py,pz,pr=x,y,zz,r
  end)
  local a1=p.atk==1 and 6 or p.atk==2 and -6 or 0
  local ax=p.atk==2 and 4 or p.atk==1 and -4 or 0
  px,py,pz,pr=8,0,z+4,3.8
  many(5,function(i)
    local u=(i+1)/5
    local x,zz=8+u*8+ax*u,z+4+sin(u*1.7)*12+a1*u
    if f==9 then x,zz=8+u*13,3.4 end
    limb(s,px,0,pz,x,0,zz,pr,3.6-u*1,c) limb(s,x-1.4,0,zz+2.4,x-3,0,zz+5,.9,.3,o.spike or bone)
    px,pz,pr=x,zz,3.6-u*1
  end)
  egg(s,px+2,0,pz+.4,4,3,2.8,c) limb(s,px+4,0,pz,px+9,0,pz-1.2,2.3,1.6,c)
  if p.atk==2 then limb(s,px+4,0,pz-2.6,px+8,0,pz-4.6,1.4,1,c) ball(s,px+9,0,pz-3,1.7,0xffc93c,true) end
  for d=-1,1,2 do
    limb(s,px,d*2,pz+2,px-5,d*3.4,pz+5.6,1.1,.3,o.spike or bone) dot(s,px+5,d*2,pz+1.6,o.eye or 0xffe14a,3,1,1)
    local sh={3,d*4,z+5} local el={-2,d*15,z+13+fly} local w1,w2,w3={-7,d*28,z+5+fly},{-11,d*19,z+1+fly*.4},{-9,d*9,z+1}
    tri(s,sh,el,w2,o.wing or c) tri(s,el,w1,w2,o.wing or c) tri(s,sh,w2,w3,o.wing or c)
    limb(s,sh[1],sh[2],sh[3],el[1],el[2],el[3],1.5,1.2,c) limb(s,el[1],el[2],el[3],w1[1],w1[2],w1[3],1.1,.5,c) limb(s,el[1],el[2],el[3],w2[1],w2[2],w2[3],.8,.4,c)
  end
end
function M.wisp(s,o,f)
  s.k=o.k or 1
  local z=f==9 and 2 or 13+({0,1,2,1,0,3,-1,0,0})[f]
  many(7,function(i) local a=i*.9+f*.8 ball(s,cos(a)*(3+i*.6),sin(a)*(3+i*.6),z-i*1.1+sin(a*2)*2,1.8-i*.18,o.c2 or o.c,true) end)
  ball(s,0,0,z,4,o.c,true) ball(s,1,0,z+.6,2.2,0xffffff,true)
end
-- Rider and mount in one sprite.
function M.rider(s,o,f)
  local m={} for k,v in pairs(o.mount) do m[k]=v end
  M.beast(s,m,f)
  local r={} for k,v in pairs(o) do r[k]=v end
  M.human(s,r,f)
end
return M
