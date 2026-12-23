-- What this pack adds to the picture. It reads the state of core.lua, works.lua and surtar.lua, and it changes no rule.
local V={}
local floor,min,max,abs,sin,cos,pi,sqrt,atan2=math.floor,math.min,math.max,math.abs,math.sin,math.cos,math.pi,math.sqrt,math.atan2
local rnd=math.random
local COL=16
-- The depth of each column of a large picture, so that a figure stands before or behind the right part of it.
local function columns(b)
  if b.columns then return b.columns end
  local l={}
  local f=b.foot
  for c=1,b.w/COL do
    -- The middle of the column on the screen, from the point of the picture.
    local sx=(c-.5)*COL-(b.left or b.w/2)
    local best
    for j=f[2],f[4] do for i=f[1],f[3] do
      if not (b.free and b.free(i,j)) then
        local mid=(i-j)*16
        if abs(sx-mid)<=17 then best=max(best or -9,i+j+1) end
      end
    end end
    if not best then
      -- A column over free tiles, such as an arch, has the depth of its row.
      local i=max(f[1],min(f[3],floor(sx/16+f[2]+.5))) best=i+f[4]+1
    end
    l[c]=best
  end
  b.columns=l
  return l
end

function V.game(G,kit,P)
  if not love then return end
  local C,W,S,K=P.rules.core,P.rules.works,P.rules.surtar,P.rules.court
  local World,D,q=C.World,require 'defs',C.q
  local Stage,Motion=require 'stage',require 'motion'
  local flag=C.flag
  local R,ids,cells
  local port,flame,blaze,bow,rim,toll,gates={},{},{},{},{},{},{}
  local function cut(name,x,y,list)
    local b=P.big[name]
    local z,depth=World.base(World.at(x,y)),columns(b)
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
      local b,l=P.big[p.s],nil
      if b.flat then l={{x=p.x,y=p.y,z=World.base(World.at(p.x+1,p.y+2)),sprite=ids[p.s],depth2=p.x+p.y+4.6}} else l=cut(p.s,p.x,p.y,{}) end
      cells[c][#cells[c]+1]=l
    end
    cut('ff_port',q.port.x,q.port.y,port)
    for k=0,7 do flame[k],blaze[k]=ids['flame_'..k],ids['blaze_'..k] or ids['flame_'..k] end
    for k=0,4 do bow[k],toll[k]=ids['ff_bow_'..k],ids['ff_toll_'..k] end
    for k=0,3 do rim[k]=ids['ff_rim_'..k] end
    for k=1,3 do gates[k]=ids['ff_door_'..k] end
  end
  -- A pool of pictures. No table is new in a frame. A flat picture on the ground lies below the figures, and low draws the ground in front of
  -- it first, so that no tile cuts it.
  local pool,used={},0
  local hang
  local function put(sprite,x,y,z,lift,alpha,scale,flip,tint,depth)
    if not sprite or used>=420 then return end
    used=used+1
    local e=pool[used]
    if not e then e={} pool[used]=e end
    e.sprite,e.x,e.y,e.z,e.lift,e.alpha,e.scale,e.flip,e.tint,e.depth2,e.low,e.rise=sprite,x,y,z,lift or 0,alpha,scale,flip,tint,depth or x+y,nil,nil
    return e
  end
  local function lay(sprite,x,y,z,alpha,scale,tint,deep,low)
    local e=put(sprite,x,y,z,0,alpha,scale,nil,tint,x+y-(deep or 1.2))
    if e then e.low=low or (scale or 1)*10+(deep or 1.2)*8 end
    return e
  end
  local coal,span,cool,lava,dawn,throat,eye={255,120,40,60},{255,206,130,64},{255,226,150,84},{255,104,34,90},{255,222,164,120},{255,110,44,90},{255,120,50,120}
  local pale2={255,240,200}
  local gold,warm,red,pale,dark={255,214,130},{255,170,80},{255,96,40},{190,220,255},{20,12,22}
  local function burn(x,y,z,k,size,lift,depth) return put((size>1 and blaze or flame)[(floor(G.time*11)+k)%8],x,y,z,lift or 0,235,size>1 and size*.8 or size,k%2==0,nil,depth) end

  -- The stair and its stone -------------------------------------------------------------------------------------------
  local function stair(hx,hy,draw)
    local g=q.gate
    if abs(g.x-hx)+abs(g.y-hy)>30 then return end
    local z=World.base(World.at(g.x,g.y))
    put(ids.ff_mouth,g.x-1,g.y-1,z,0,255,1,nil,nil,g.x+g.y-.4)
    if flag 'open' then
      local up=max(0,C.openT or 0)
      for k=0,2 do burn(g.x+.2+k*.4,g.y+.8-k*.3,z,k*3,.9+up*.4,2,g.x+g.y+.9) end
      draw.lamp(g.x+.5,g.y+.5,z+10,throat)
      if up>0 then for k=0,7 do local a=k*pi/4+G.time*3 put(ids.halo,g.x+.5+cos(a)*(3-up),g.y+.5+sin(a)*(3-up),z,20+60*(1-up/2.6),floor(200*min(1,up)),.4,nil,gold,g.x+g.y+3) end end
    end
    local s=q.stone
    local b=World.base(World.at(s.x,s.y))
    for i=1,3 do
      if C.has(i) then
        local beat=.42+.05*sin(G.time*3+i*2)
        put(ids.halo,s.x+.5,s.y+.5,b,28.6-(i-1)*9.6,235,beat,nil,warm,s.x+s.y+1.3) put(ids.halo,s.x+.5,s.y+.5,b,28.6-(i-1)*9.6,255,beat*.4,nil,gold,s.x+s.y+1.31)
      end
    end
  end

  -- A chain from the dark down to the height z. run moves it, and each link gets darker on its way up.
  function hang(x,y,z,size,run,depth,n)
    for k=0,n do
      local up=k*22*size+run
      local u=max(0,1-up/(n*22*size))
      local e=put(ids.ff_links,x,y,z,up,floor(255*min(1,u*1.6)),size,nil,nil,depth)
    end
  end
  -- The chains of the works: they run up and down through the gorge, and nobody sees their ends.
  local works
  local function runs(hx,hy)
    if not works then
      works={}
      local v=q.level[2]
      for y=5,59,6 do for x=5,59,6 do
        local a,b=v[1]+x+y%5,v[2]+y+x%3
        local free=true
        for j=-1,2 do for i=-1,2 do local t=World.at(a+i,b+j) if World.floor[t]>0 or World.height[t]>0 or World.thing[t]>0 then free=false end end end
        if free then works[#works+1]={a+.5,b+.5} end
      end end
    end
    for i=1,#works do
      local p=works[i]
      if abs(p[1]-hx-p[2]+hy)<14 and abs(p[1]-hx+p[2]-hy)<34 then
        local run=(G.time*(18+i%3*9)*(i%2==0 and 1 or -1))%(22*1.7)
        hang(p[1],p[2],-60,1.7,run,p[1]+p[2]+1,6)
      end
    end
  end

  -- The wheels on their stands, and the bells of the lake on their posts.
  local function turns(l,hx,hy)
    for i=1,4 do
      local p=W.wheels[i]
      if C.levelOf(p.x,p.y)==l and abs(p.x-hx)+abs(p.y-hy)<34 then
        put(rim[floor(W.angle[i])%4],p.x+.5,p.y+.5,World.base(World.at(p.x,p.y)),0,255,1,nil,nil,p.x+p.y+1.2)
      end
    end
    if l==4 then for i=1,2 do
      local p=q.ferryBells[i]
      local t=W.bellN==i and W.bell or 0
      put(toll[2+floor(sin(t*8)*min(2,t*1.6)+.5)],p.x+.5,p.y+.5,World.base(World.at(p.x,p.y)),0,255,1,nil,nil,p.x+p.y+1.2)
    end end
  end

  local function gorge(x,y) local t=World.at(x,y) return World.floor[t]==0 and World.height[t]==0 end
  -- The deck of a float covers the ground, and with it each mark. So the tiles of a deck that a blow reaches get the colour of its mark.
  local function warned(f,z,lift)
    for i=1,#G.zones do
      local m=G.zones[i]
      if m.age<0 and not m.mine and (m.x-f.px-1.5)^2+(m.y-f.py-1.5)^2<(m.r+2.2)^2 then
        for k=0,8 do
          local x,y=f.px+k%3+.5,f.py+floor(k/3)+.5
          if G.inMark(m,x,y,.2) then
            local e=lay(ids.diamond,x,y,z,floor(105+45*sin(G.time*9)),.92,m.look.hot,-3,20)
            if e then e.lift=lift end
          end
        end
      end
    end
  end
  -- What floats --------------------------------------------------------------------------------------------------------------
  local names={platform='ff_platform',stone='ff_slab',ferry='ff_ferry'}
  local function floats(l,hx,hy,draw)
    for i=1,#q.floats do
      local f=q.floats[i]
      if f.l==l and abs(f.px-hx)+abs(f.py-hy)<34 then
        local z=l==4 and 20 or World.z(f.px+1.5,f.py+1.5)
        if f.kind=='span' then
          if f.up>0 then
            local n,all=0,f.w*f.h
            for y=0,f.h-1 do for x=0,f.w-1 do
              local u=(f.w>f.h and x or y)/max(f.w,f.h)
              if u<f.up then
                local t=World.z(f.px+x+.5,f.py+y+.5)
                -- Light in the shape of flat stones: a soft ground, a bright edge, and a spark that runs over it.
                local a=min(1,(f.up-u)*3)
                local beat=.5+.5*sin(G.time*1.7-(f.w>f.h and x or y)*.6)
                lay(ids.halo,f.px+x+.5,f.py+y+.5,t,floor(130*a),1.5,warm,1.2,24)
                lay(ids.diamond,f.px+x+.5,f.py+y+.5,t,floor((70+50*beat)*a),.9,gold,1.1,20)
                lay(ids.diamond,f.px+x+.5,f.py+y+.5,t,floor((60+90*beat)*a),.5,pale2,1.05,20)
                n=n+1
                if n%5==1 then draw.lamp(f.px+x+.5,f.py+y+.5,t+4,span) end
              end
            end end
          end
        elseif f.up>.01 or f.kind~='stone' then
          local x,y,lift,a=f.px,f.py,0,255
          if f.kind=='stone' then
            lift=-(1-f.up)*15 a=floor(255*min(1,f.up*2.4))
            if f.warn then lift=lift+sin(G.time*38+i)*1.1 end
          elseif f.kind=='ferry' then lift=1.2*sin(G.time*1.7) elseif f.s==2 then lift=.8*sin(G.time*9) end
          local e=put(ids[names[f.kind]],x,y,z,lift,a,1,nil,nil,x+y-.6)
          if e then e.low=78 end
          if f.on or f.s==2 then warned(f,z,lift) end
          if f.kind=='stone' then if f.warn or f.up<1 then draw.lamp(x+1.5,y+1.5,z,lava) end
          elseif f.kind=='ferry' then draw.lamp(x+2.8,y+.3,z+34,throat)
          else
            -- Four chains go up into the dark. They run with the platform.
            for c=0,3 do hang(x+(c%2==0 and .25 or 2.75),y+(c<2 and .25 or 2.75),z+2,1,f.y%2==0 and (f.go or 0)*32%22 or 0,x+y+(c==0 and -.5 or c==3 and 6.2 or 3.4),5) end
          end
        end
      end
    end
  end

  -- The hall of the last fight ---------------------------------------------------------------------------------------------
  local function chain(x0,y0,z0,x1,y1,z1,slack)
    local n=max(3,floor(sqrt((x1-x0)^2+(y1-y0)^2)*4.4))
    for k=0,n do
      local u=k/n
      local x,y=x0+(x1-x0)*u,y0+(y1-y0)*u
      put(ids.ff_ring,x,y,World.z(x,y),z0+(z1-z0)*u-slack*u*(1-u)*4,255,1,k%2==0,nil,x+y+.6)
    end
  end
  local function hearth(hx,hy,draw)
    local cx,cy=q.hearth.x,q.hearth.y
    if abs(cx-hx)+abs(cy-hy)>44 then return end
    local f,m=S.floor,S.lord()
    -- The pillars. The light in two of them shows the next cool places.
    for i=1,8 do
      local p=q.columns[i]
      local z=World.base(World.at(p.x,p.y))
      local on=f.s and f.s~='calm' and ((i-1)%4==(f.safe-1)%4)
      local a=on and .75+.25*sin(G.time*9) or .16+.05*sin(G.time*1.3+i)
      for k=0,5 do put(ids.halo,p.x+.5,p.y+.5,z,20+k*17,floor(230*a),on and .62 or .4,nil,on and gold or red,p.x+p.y+1.2) end
      if on then draw.lamp(p.x+.5,p.y+.5,z+30,cool) elseif i%2==0 then draw.lamp(p.x+.5,p.y+.5,z+20,coal) end
    end
    if f.s and f.s~='calm' then
      local show=f.s=='show' and min(1,(S.STEP.show-f.t)*2.5) or 1
      for k=0,4,4 do
        local p=S.places[(f.safe-1+k)%8+1]
        local z=World.z(p.x,p.y)
        for j=0,15 do local a=j*pi/8+G.time*.5 lay(ids.diamond,p.x+cos(a)*S.COLD,p.y+sin(a)*S.COLD,z,floor(220*show),.42,gold,1,14) end
        lay(ids.halo,p.x,p.y,z,floor(120*show),3.2,pale,1.3,40)
        draw.lamp(p.x,p.y,z+4,cool)
      end
      -- A trail of light runs from the hero to the closer one of the two places, because it can lie outside of the picture.
      if f.s=='show' then
        local best,far
        for k=0,4,4 do local p=S.places[(f.safe-1+k)%8+1] local d=(p.x-hx)^2+(p.y-hy)^2 if not far or d<far then best,far=p,d end end
        far=sqrt(far)
        if far>S.COLD and not S.up() then
          local dx,dy=(best.x-hx)/far,(best.y-hy)/far
          for j=0,floor(far/.7) do
            local d=.8+j*.7+(G.time*2.8)%.7
            if d<far-S.COLD+.4 then local x,y=hx+dx*d,hy+dy*d lay(ids.diamond,x,y,World.z(x,y),floor(235*show),.4,gold,1,14) end
          end
        end
      end
      -- Before the fire comes, the joints of the floor get bright. Then the whole floor burns.
      local n=0
      for y=floor(hy)-9,floor(hy)+9 do for x=floor(hx)-9,floor(hx)+9 do
        local u,v=x+.5,y+.5
        if abs((u-hx)-(v-hy))<11.5 and abs((u-hx)+(v-hy))<17 and (x*7+y*13)%3==0 and (u-cx)^2+(v-cy)^2<q.hearth.r^2-6 then
          local safe=false
          for k=0,4,4 do local p=S.places[(f.safe-1+k)%8+1] if (p.x-u)^2+(p.y-v)^2<(S.COLD+.3)^2 then safe=true end end
          if not safe then
            n=n+1
            local z=World.z(u,v)
            if f.s=='burn' then
              local r=(x*31+y*17)%11/11
              local k=min(1,(S.STEP.burn-f.t)*5+.2)*min(1,f.t*4)
              if n%4==0 then lay(ids.halo,u,v,z,floor(150*k),3.4,red,1.3,30) end
              burn(u+(r-.5)*.9,v+((x*13+y*7)%9-4)*.1,z,x*5+y*3,(1+1.15*r)*k,0,u+v)
              if n%7==0 then draw.lamp(u,v,z+4,lava) end
            else lay(ids.halo,u,v,z,floor((60+90*(1-f.t/S.STEP.show))*(.7+.3*sin(G.time*10+x+y))),.7,red,1.2,14) end
          end
        end
      end end
    end
    for i=1,#S.lines do
      local l=S.lines[i]
      local k=min(1,l.t*1.5)*min(1,(l.all-l.t)*6)
      for d=.4,l.long,.75 do
        local j=floor(d*4)
        local x,y=l.x+l.dx*d-l.dy*((j*7)%5-2)*.14,l.y+l.dy*d+l.dx*((j*7)%5-2)*.14
        if abs(x-hx)+abs(y-hy)<16 then burn(x,y,World.z(x,y),j*3+i,1.05*k) if j%8==0 then draw.lamp(x,y,World.z(x,y)+4,coal) end end
      end
    end
    -- The ballistas turn to Surtar, and a winch with a tight chain leads to his wrist.
    for i=1,3 do
      local b=q.ballistas[i]
      local x,y=b.x+.5,b.y+.5
      local tx,ty=cx,cy if m then tx,ty=m.x,m.y end
      local dx,dy=tx-x,ty-y
      local a=floor(atan2((dx+dy)*.5,dx-dy)/(pi/4)-2+.5)%8
      -- Number 0 looks down on the screen, and the numbers go against the clock. The numbers 5 to 7 are mirrored.
      local v=a>4 and 8-a or a
      put(bow[v],x,y,World.z(x,y),S.shot[i]>0 and 2 or 0,S.loads[i]>0 and 190 or 255,1,a>4,nil,x+y+.1)
      if S.loads[i]<=0 and m and m.air then local e=put(ids.halo,x,y,World.z(x,y),26,floor(150+80*sin(G.time*6)),.4,nil,gold,x+y+.4) end
    end
    for i=1,2 do
      if S.arms[i]>0 and m then
        local w=q.winches[i]
        local s=i==1 and -1 or 1
        chain(w.x+.5,w.y+.5,14,m.x+s*.9,m.y-s*.2,m.hold=='bound' and 66 or 52,S.arms[3-i]>0 and 2 or 10)
      elseif S.cool[i]<=0 and m and not m.air and not m.intro then local w=q.winches[i] put(ids.halo,w.x+.5,w.y+.5,World.z(w.x,w.y),22,floor(120+60*sin(G.time*4+i)),.4,nil,gold,w.x+w.y+1.4) end
    end
    for i=1,#S.bolts do
      local b=S.bolts[i]
      put(ids.ff_shaft,b.x,b.y,World.z(b.x,b.y),b.z,255,1.2,(b.m.x-b.x0)-(b.m.y-b.y0)<0,nil,b.x+b.y+2)
      draw.lamp(b.x,b.y,World.z(b.x,b.y)+b.z,coal)
    end
    -- The way up lies behind a curtain of fire until Surtar falls. After that the morning shines down.
    if not flag 'won' then
      for i,p in ipairs(C.curtain or {}) do for k=0,1 do burn(p.x+.3+k*.4,p.y+.5,World.z(p.x+.5,p.y+.5),i*3+k*5,1.6,0,p.x+p.y+1+k*.1) end if i%2==0 then draw.lamp(p.x+.5,p.y+.5,World.z(p.x,p.y)+14,lava) end end
    end
  end
  local function morning(hx,hy,draw)
    local p=q.path
    for i=0,40 do
      local u=i/40
      for ring=0,1 do
        local r=ring==0 and p.inner or p.outer
        local a=ring==0 and p.a0+(p.a1-p.a0)*u or p.a1+(p.a2-p.a1)*u
        local x,y=p.x+cos(a)*r,p.y+sin(a)*r
        if abs(x-hx)+abs(y-hy)<18 and i%2==0 then
          local k=(ring+u)/2
          dawn[1],dawn[2],dawn[3]=150+105*k,120+106*k,96+90*k
          draw.lamp(x,y,World.z(x,y)+6,V.tone(i+ring*41,k))
          -- A beam of light through a gap in the rock. It is wider and brighter near the door.
          if i%4==0 then
            local z=World.z(x,y)
            local a=(30+55*k)*(.86+.14*sin(G.time*.5+i))
            for j=0,8 do local t=j/8 put(ids.halo,x+t*1.5,y-t*1.5,z,6+t*84,floor(a*(1-.6*t)),(1.05-.45*t)*(1+.4*k),nil,k>.45 and pale2 or gold,x+y+2) end
            lay(ids.halo,x,y,z,floor(26+44*k),1.5+k,k>.45 and pale2 or gold,1.1,24)
          end
        end
      end
    end
  end
  -- The fire of a lamp, a bowl and a resting place.
  do
    local r=require 'render'
    local tongue={}
    for k=0,7 do tongue[k]='blaze_'..k end
    local function fire(x,y,seed,k)
      local flick=sin(G.time*9+seed)*.6+sin(G.time*23+seed*2)*.4
      r.sprite(r.sprites.halo,x,y-4,255,140,44,80+14*flick,false,.95*k)
      r.sprite(r.sprites[tongue[(floor(G.time*11)+seed)%8]],x,y,250,250,250,255,seed%2==0,.8*k)
    end
    function r.stirs.ff_lamp(x,y,seed) fire(x,y-20,seed,1) end
    function r.stirs.ff_camp(x,y,seed) fire(x+9,y-2,seed,.9) end
  end
  local tones={}
  function V.tone(i,k) local t=tones[i] if not t then t={0,0,0,0} tones[i]=t end t[1],t[2],t[3],t[4]=120+135*k,96+126*k,80+96*k,60+44*k return t end

  -- The camera looks up to a rider in the air. lean.lua moves it to Surtar, and the field view in his row holds the longest way.
  local up=0
  local function look(h)
    local want=(h.deep or 0)*.5
    if up==0 and want<1 then return end
    up=up+(want-up)*.035
    if want<1 and up<.6 then up=0 end
    G.lookUp=up
  end
  local snow,glint={up=-6,life=2.6,fall=6},{up=26,life=1.6,fall=-10}
  local flakeT=0
  G.on('scene',function(scene,draw)
    if not R then build() end
    used=0
    local h,l=G.hero,C.level
    local hx,hy=h.x,h.y
    if hy>=D.LAND then stair(hx,hy,draw) end
    look(h)
    if l then
      local cx,cy=floor(hx/16),floor(hy/16)
      for b=cy-1,cy+1 do for a=cx-1,cx+1 do
        local c=cells[b*64+a]
        if c then for i=1,#c do local p=c[i] for k=1,#p do draw.push(p[k]) end end end
      end end
      if l<6 then floats(l,hx,hy,draw) end
      if l==2 then runs(hx,hy) end
      if l<6 then turns(l,hx,hy) end
      if l==1 then
        -- The port goes up into the arch.
        local k=flag 'port' and 1-min(1,W.portT/1.8) or 0
        if k<1 then for i=1,#port do local e=port[i] e.lift,e.alpha=k*52,floor(255*min(1,(1-k)*2.2)) draw.push(e) end end
        draw.lamp(q.port.x+2.5,q.port.y+1.2,64,eye)
        for i=1,#q.vents do
          local v=q.vents[i]
          local t=(G.time+i*W.TURN.vent/4)%W.TURN.vent
          local z=World.z(v.x+.5,v.y+.5)
          if t<1.25 then put(ids.halo,v.x+.5,v.y+.5,z,3,floor(200*t/1.25),.5+t*.3,nil,warm,v.x+v.y+1)
          elseif t<1.95 then
            local u=(t-1.25)/.7
            put(ids.halo,v.x+.5,v.y+.5,z,26,floor(220*(1-u)),1.7,nil,warm,v.x+v.y+1)
            for j=0,11 do
              local w=(j/12+u*1.4)%1
              burn(v.x+.5+cos(j*2.4+u*5)*.24*(1-w*.5),v.y+.5+sin(j*2.4+u*5)*.24*(1-w*.5),z,j*3,(1.75-1.1*w)*(1-u*u*u),w*50,v.x+v.y+1.4-w*.3)
            end
            draw.lamp(v.x+.5,v.y+.5,z+20,lava)
          end
        end
      elseif l==3 then
        for i=1,3 do
          local d=q.doors[i]
          local z=World.base(World.at(d.x,d.y))
          put(gates[i],d.x,d.y,z,0,255,1,nil,nil,d.x+d.y+1)
          if flag(C.door[i]) then
            local up=max(0,C.doorN==i and C.doorT or 0)
            put(ids.halo,d.x+.31,d.y+.69,z,25,250,.55+up*.5,nil,warm,d.x+d.y+1.2) put(ids.halo,d.x+.31,d.y+.69,z,25,255,.24,nil,gold,d.x+d.y+1.21)
            draw.lamp(d.x+.5,d.y+1.4,z+18,coal)
          end
        end
      elseif l==5 then
        -- Nothing in the air has a shadow on the deep.
        if (h.air or 0)>0 and gorge(hx,hy) then h.shadow=nil end
        for i=1,#G.mobs do
          local m=G.mobs[i]
          if m.sky then m.shadow0=m.shadow0 or m.shadow if (m.air or 0)>0 and gorge(m.x,m.y) then m.shadow=nil else m.shadow=m.shadow0 end end
        end
        for i=1,#q.pillars do local p=q.pillars[i] local x,y=p[1],p[2] if abs(x-hx)+abs(y-hy)<34 then put(ids.ff_pillar,x,y,48,0,255,1,nil,nil,x+y+1) end end
      elseif l==6 then
        hearth(hx,hy,draw)
        if flag 'won' then morning(hx,hy,draw) end
      end
      for i=1,#C.actors do
        local e=C.actors[i]
        if draw.visible(e) then
          e.lift=e.air or 0
          Stage.show(Motion.update(e,e.look,G.time,32))
          draw.push(e)
          if e.light then draw.lamp(e.x,e.y,e.z+(e.air or 0)+16,e.light) end
        end
      end
      flakeT=flakeT-1/60
      if flakeT<=0 then
        flakeT=l==1 and .07 or l==6 and .06 or .16
        local a,b=(rnd()-.5)*20,(rnd()-.5)*20
        local x,y=hx+a,hy+b
        if l==1 or l==5 then G.burst(x,y,h.z+70+rnd(50),1,176,168,176,.25,snow)
        elseif l~=3 then G.burst(x,y,World.z(x,y)+4,1,255,130+rnd(70),50,.4,glint) end
      end
    end
    P.rules.dawn.scene(put,burn,draw,ids)
    for i=1,used do draw.push(pool[i]) end
  end)
end
return V
