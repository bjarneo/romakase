-- Draw the scene. One vertex stream holds the ground, things and figures in painter's order.
local ffi=require 'ffi'
local D,A,World=require 'defs',require 'atlas',require 'world'
local R={}
local g=love.graphics
local floor,ceil,min,max,abs,sin=math.floor,math.ceil,math.min,math.max,math.abs,math.sin
local W,H,LAND=D.W,D.H,D.LAND
ffi.cdef[[
typedef struct { float x,y,u,v; uint8_t r,g,b,a; } tk_vertex;
typedef struct { float u0,v0,u1,v1; int16_t w,h,ox,oy; } tk_sprite;
]]
local MAXQ=7000
local data,verts,mesh,image,shader
local n=0
R.sprites={}
local S                         -- Sprite records.
local ids=R.sprites
local terrainUV=ffi.new('float[?]',16*4*16*2)
local floorUV=ffi.new('float[?]',32*16*2)
local U,V=1/A.w,1/A.h
local lightMap,lightImage,lightW,lightH
R.w,R.h=320,240
R.stats={quads=0,tiles=0}

function R.load()
  g.setDefaultFilter('nearest','nearest')
  image=g.newImage('atlas.png')
  image:setFilter('nearest','nearest')
  R.image=image
  local list={}
  for name,x,y,w,h,ox,oy in A.data:gmatch('(%S+) (%d+) (%d+) (%d+) (%d+) (%-?%d+) (%-?%d+)\n') do
    list[#list+1]={name,tonumber(x),tonumber(y),tonumber(w),tonumber(h),tonumber(ox),tonumber(oy)}
  end
  A.data=nil
  R.heroBase=#list+1
  S=ffi.new('tk_sprite[?]',#list+1+45)
  for i,r in ipairs(list) do
    ids[r[1]]=i
    local s=S[i]
    s.u0,s.v0,s.u1,s.v1=r[2]*U,r[3]*V,(r[2]+r[4])*U,(r[3]+r[5])*V
    s.w,s.h,s.ox,s.oy=r[4],r[5],r[6],r[7]
  end
  -- The hero owns a strip of nine frames by five directions.
  for d=0,4 do for f=0,8 do
    local s=S[R.heroBase+d*9+f]
    local x,y=f*60,d*64
    s.u0,s.v0,s.u1,s.v1=x*U,y*V,(x+60)*U,(y+64)*V
    s.w,s.h,s.ox,s.oy=60,64,30,52
  end end
  R.S=S
  for t,name in ipairs(D.terrain) do for f=0,3 do for k=0,15 do
    local s=S[ids[(ids[name..f..'_'..k] and name..f or name)..'_'..k]]
    local q=(t*64+f*16+k)*2
    terrainUV[q],terrainUV[q+1]=s.u0,s.v0
  end end end
  for f,name in ipairs(D.floors) do for k=0,15 do
    local src=name=='lavapool' and 'lava0' or name=='waterpool' and 'water0' or 'f_'..name
    local s=S[ids[src..'_'..k]]
    floorUV[(f*16+k)*2],floorUV[(f*16+k)*2+1]=s.u0,s.v0
  end end
  data=love.data.newByteData(ffi.sizeof('tk_vertex')*MAXQ*4)
  verts=ffi.cast('tk_vertex*',data:getFFIPointer())
  mesh=g.newMesh(MAXQ*4,'triangles','stream')
  local map={}
  for q=0,MAXQ-1 do local b,i=q*4,q*6 map[i+1],map[i+2],map[i+3],map[i+4],map[i+5],map[i+6]=b+1,b+2,b+3,b+1,b+3,b+4 end
  mesh:setVertexMap(map)
  mesh:setTexture(image)
  -- OpenGL ES gives a function argument medium precision, which is too coarse for this atlas.
  -- The varying has high precision, so both shaders read it directly.
  R.plain=g.newShader('vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { return Texel(t,VaryingTexCoord.xy)*c; }')
  -- Ground texels hold a noise value in alpha. The vertex alpha moves the border between two grounds.
  shader=g.newShader([[
    extern number grey;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p=Texel(t,VaryingTexCoord.xy);
      number a=p.a>0.95 ? c.a : (p.a>0.05 ? step(1.0,c.a+p.a) : 0.0);
      vec3 q=p.rgb*c.rgb;
      number l=dot(q,vec3(0.3,0.55,0.15));
      return vec4(mix(q,vec3(l*0.92,l*0.98,l*1.1),grey),a);
    }]])
  shader:send('grey',0)
  local id=love.image.newImageData(64,64)
  id:mapPixel(function(x,y) local d=math.sqrt((x-31.5)^2+(y-31.5)^2)/32 local v=max(0,1-d) v=v*v*(3-2*v) return v,v,v,1 end)
  lightImage=g.newImage(id) lightImage:setFilter('linear','linear')
end
function R.resize(w,h)
  R.w,R.h=w,h
  lightW,lightH=ceil(w/4)+1,ceil(h/4)+1
  if lightMap then lightMap:release() end
  lightMap=g.newCanvas(lightW,lightH)
  lightMap:setFilter('linear','linear')
end

local function sprite(id,x,y,r,gg,b,a,flip,k)
  if n>=MAXQ then return end
  local s=S[id]
  local u0,u1=s.u0,s.u1
  local w,h,ox,oy=s.w,s.h,s.ox,s.oy
  if flip then u0,u1=u1,u0 ox=w-ox end
  if k then w,h,ox,oy=w*k,h*k,ox*k,oy*k end
  x,y=floor(x-ox),floor(y-oy)
  local v=verts+n*4
  n=n+1
  v[0].x,v[0].y,v[0].u,v[0].v,v[0].r,v[0].g,v[0].b,v[0].a=x,y,u0,s.v0,r,gg,b,a
  v[1].x,v[1].y,v[1].u,v[1].v,v[1].r,v[1].g,v[1].b,v[1].a=x+w,y,u1,s.v0,r,gg,b,a
  v[2].x,v[2].y,v[2].u,v[2].v,v[2].r,v[2].g,v[2].b,v[2].a=x+w,y+h,u1,s.v1,r,gg,b,a
  v[3].x,v[3].y,v[3].u,v[3].v,v[3].r,v[3].g,v[3].b,v[3].a=x,y+h,u0,s.v1,r,gg,b,a
end
R.sprite=sprite
-- A plain rectangle in the same stream.
local function rect(x,y,w,h,r,gg,b,a)
  if n>=MAXQ then return end
  local s=S[ids.white]
  local u,q=(s.u0+s.u1)/2,(s.v0+s.v1)/2
  local v=verts+n*4
  n=n+1
  for i=0,3 do local p=v[i] p.x,p.y=(i==1 or i==2) and x+w or x,i>1 and y+h or y p.u,p.v,p.r,p.g,p.b,p.a=u,q,r,gg,b,a end
end
R.rect=rect
-- Rain, snow and ash follow the clock and the camera, so they need no state.
local function weather(scene,ox,oy)
  local kind,power=scene.weather,scene.weatherPower
  local vw,vh=R.w,R.h
  local count=floor(vw*vh/1500*power)
  local t=scene.time
  for i=1,count do
    local a,b=(i*73.13)%1,(i*37.71)%1
    a,b=(i*.61803)%1,(i*.75488)%1
    if kind=='rain' then
      local y=(b*vh+t*(300+i%5*30)+oy)%(vh+12)-12
      rect(floor((a*vw-t*60+ox)%vw),floor(y),1,6+i%4,170,196,236,120)
    else
      local fall=kind=='snow' and 26+i%7*5 or 14+i%5*4
      local x,y=(a*vw+sin(t*.9+i)*9-t*(kind=='snow' and 12 or 22)+ox)%vw,(b*vh+t*fall+oy)%vh
      local k=i%4==0 and 2 or 1
      if kind=='snow' then rect(floor(x),floor(y),k,k,240,246,255,220) else rect(floor(x),floor(y),k,k,i%9==0 and 255 or 120,i%9==0 and 150 or 108,i%9==0 and 60 or 118,190) end
    end
  end
end
-- A ground tile with four corner heights, four shades and four alphas.
local function tile(u,v0,x,y,h0,h1,h2,h3,s0,s1,s2,s3,a0,a1,a2,a3)
  if n>=MAXQ then return end
  local v=verts+n*4
  n=n+1
  v[0].x,v[0].y,v[0].u,v[0].v,v[0].r,v[0].g,v[0].b,v[0].a=x,y-h0,u+17*U,v0+1*V,s0,s0,s0,a0
  v[1].x,v[1].y,v[1].u,v[1].v,v[1].r,v[1].g,v[1].b,v[1].a=x+16,y+8-h1,u+33*U,v0+9*V,s1,s1,s1,a1
  v[2].x,v[2].y,v[2].u,v[2].v,v[2].r,v[2].g,v[2].b,v[2].a=x,y+16-h2,u+17*U,v0+17*V,s2,s2,s2,a2
  v[3].x,v[3].y,v[3].u,v[3].v,v[3].r,v[3].g,v[3].b,v[3].a=x-16,y+8-h3,u+1*U,v0+9*V,s3,s3,s3,a3
end

local thingSprite=ffi.new('int32_t[256][4]')
local thingCount=ffi.new('uint8_t[256]')
local lowSprite=ffi.new('int32_t[256]')
local isWall,isDoor=ffi.new('uint8_t[256]'),ffi.new('uint8_t[256]')
local roofSprite=ffi.new('int32_t[8][16]')
local shadows={}
function R.prepare()
  for i,t in ipairs(D.things) do
    local v=t.v or 1
    thingCount[i]=v
    for k=1,v do thingSprite[i][k-1]=assert(ids[v>1 and t.name..'_'..k or t.name],t.name) end
    if t.wall then lowSprite[i]=ids['low_'..D.walls[t.wall]] isWall[i]=1 isDoor[i]=t.door and 1 or 0 end
  end
  for s,name in ipairs(D.roofs) do for b=0,15 do roofSprite[s][b]=ids['roof_'..name..'_'..b] end end
  for k=1,4 do shadows[k]=ids['shadow_'..k] end
  R.looks={}
end
-- Return nine frames by five directions for a baked figure.
function R.look(name)
  local l=R.looks[name]
  if not l then
    l=ffi.new('int32_t[45]')
    for d=0,4 do for f=1,9 do
      l[d*9+f-1]=ids['c_'..name..'_'..(d*10+f)] or f==9 and ids['c_'..name..'_19'] or ids['c_'..name..'_'..(d*10+1)]
    end end
    R.looks[name]=l
  end
  return l
end

local roofStyle={}
for i,r in ipairs(D.roofs) do roofStyle[r]=i end
local white=255
-- Draw one frame. scene holds x, y, hero, list, count, time, ambient, inside and grey.
function R.draw(scene)
  local terrain,height,floors,thing,build,shade=World.terrain,World.height,World.floor,World.thing,World.build,World.shade
  local vw,vh=R.w,R.h
  local camx,camy=scene.camx,scene.camy
  local ox,oy=floor(vw/2-camx),floor(vh/2-camy)
  local frame=floor(scene.time*3)%4
  local under=scene.y>=LAND
  local ground=LAND
  local inside=scene.inside or 0
  local list,count=scene.list,scene.count
  n=0
  local d0,d1=floor((camx-vw/2)/16)-3,ceil((camx+vw/2)/16)+3
  local s0,s1=floor((camy-vh/2)/8)-3,ceil((camy+vh/2)/8)+(under and 9 or 22)
  local cursor=1
  local tiles=0
  local water=D.t.water
  local murk,lava=D.t.murk,D.t.lava
  local foam=(ids.snow_0)
  local buildings=World.places.buildings
  local wave=.3+.09*sin(scene.time*1.6)
  local HU=D.HEIGHT
  local dock=D.f.dock
  local lavaFloor=D.f.lavapool
  local minY,maxY=under and LAND or 0,under and H-2 or LAND-2
  for s=s0,s1+2 do
    -- Ground of this diagonal.
    if s<=s1 then
      for d=d0+(s+d0)%2,d1,2 do
        local x,y=(s+d)/2,(s-d)/2
        if x>=0 and y>=minY and x<W-1 and y<=maxY then
          local i=y*W+x
          local f=floors[i]
          local t0=terrain[i]
          if t0>0 or f>0 then
            local h0,h1,h2,h3=height[i]*HU,height[i+1]*HU,height[i+W+1]*HU,height[i+W]*HU
            local sx,sy=d*16+ox,s*8+oy
            local b=build[i]
            if sy-max(h0,h1,h2,h3)<vh and sy+16-min(h0,h1,h2,h3)>0 and (b==0 or b==inside) then
              local k=y%4*4+x%4
              tiles=tiles+1
              if f>0 then
                local lift=f==dock and 2 or 0
                local q=(f*16+k)*2
                if f==lavaFloor then q=nil end
                if q then tile(floorUV[q],floorUV[q+1],sx,sy,h0+lift,h1+lift,h2+lift,h3+lift,228,228,228,228,255,255,255,255)
                else q=(lava*64+frame*16+k)*2 tile(terrainUV[q],terrainUV[q+1],sx,sy,h0,h1,h2,h3,255,255,255,255,255,255,255,255) end
              else
                local t1,t2,t3=terrain[i+1],terrain[i+W+1],terrain[i+W]
                local a0,a1,a2,a3=shade[i],shade[i+1],shade[i+W+1],shade[i+W]
                local base=min(t0,t1,t2,t3)
                if base==0 then base=t0 end
                local q=(base*64+frame*16+k)*2
                tile(terrainUV[q],terrainUV[q+1],sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,255,255,255,255)
                if t0~=base or t1~=base or t2~=base or t3~=base then
                  if base<=murk then
                    local c=floor(wave*255)
                    local fs=S[foam]
                    tile(fs.u0,fs.v0,sx,sy,h0,h1,h2,h3,236,236,236,236,t0~=base and 255 or c,t1~=base and 255 or c,t2~=base and 255 or c,t3~=base and 255 or c)
                  end
                  local last=base
                  for _=1,3 do
                    local nxt=99
                    if t0>last and t0<nxt then nxt=t0 end if t1>last and t1<nxt then nxt=t1 end
                    if t2>last and t2<nxt then nxt=t2 end if t3>last and t3<nxt then nxt=t3 end
                    if nxt==99 then break end
                    q=(nxt*64+frame*16+k)*2
                    tile(terrainUV[q],terrainUV[q+1],sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,t0==nxt and 255 or 0,t1==nxt and 255 or 0,t2==nxt and 255 or 0,t3==nxt and 255 or 0)
                    last=nxt
                  end
                end
              end
            end
          end
        end
      end
    end
    -- Things lag two diagonals behind, so the ground in front never cuts their feet.
    local o=s-2
    while cursor<=count and list[cursor].depth<o+1 do
      R.figure(list[cursor],ox,oy)
      cursor=cursor+1
    end
    for d=d0+(o+d0)%2,d1,2 do
      local x,y=(o+d)/2,(o-d)/2
      if x>=0 and y>=minY and x<W-1 and y<=maxY then
        local i=y*W+x
        local th,b=thing[i],build[i]
        if th>0 or b>0 then
          local z=(height[i]+height[i+W+1])*HU/2
          if b>0 then local r=buildings[b] z=height[r.y0*W+r.x0]*HU end
          local sx,sy=d*16+ox,o*8+oy+8-z
          if sy>-8 and sy<vh+110 then
            local closed=b>0 and b~=inside
            if th>0 and (not closed or isWall[th]==1) then
              if isWall[th]==1 then
                local id=thingSprite[th][0]
                local open=under or b==inside and b>0
                if open then
                  -- A wall with floor behind it hides that floor, so it stays low.
                  local p,q,r=i-1,i-W,i-W-1
                  if floors[p]>0 and isWall[thing[p]]==0 or floors[q]>0 and isWall[thing[q]]==0 or floors[r]>0 and isWall[thing[r]]==0 then id=lowSprite[th] end
                  if isDoor[th]==1 then id=0 end
                end
                if id>0 then sprite(id,sx,sy,235,235,235,255) end
              else
                local v=thingCount[th]
                local id=thingSprite[th][v>1 and (x*7+y*13)%v or 0]
                local e=scene.fade
                local a=255
                -- A tree in front of the hero turns translucent.
                if e and o>=e.o and o<e.o+9 and abs(sx-e.x)<18 and D.things[th].tall then a=120 end
                sprite(id,sx,sy,235,235,235,a)
              end
            end
            if closed then
              local r=buildings[b]
              local st=roofStyle[r.roof]
              local x0,y0,x1,y1=x-r.x0,y-r.y0,r.x1+1-x,r.y1+1-y
              local hn,he,hs,hw=min(x0,y0,x1,y1),min(x0+1,y0,x1-1,y1),min(x0+1,y0+1,x1-1,y1-1),min(x0,y0+1,x1,y1-1)
              local m=min(hn,he,hs,hw)
              local bits=(hn>m and 1 or 0)+(he>m and 2 or 0)+(hs>m and 4 or 0)+(hw>m and 8 or 0)
              sprite(roofSprite[st][bits],sx,sy-D.WALL-m*D.PITCH,240,240,240,255)
            end
          end
        end
      end
    end
  end
  while cursor<=count do R.figure(list[cursor],ox,oy) cursor=cursor+1 end
  -- Draw the hero again with low alpha. The copy shows only where something covers the hero.
  if scene.hero then local s=scene.hero.shadow scene.hero.shadow=nil scene.hero.ghost=80 R.figure(scene.hero,ox,oy) scene.hero.ghost=nil scene.hero.shadow=s end
  for _,p in ipairs(scene.particles) do
    local sx,sy=(p.x-p.y)*16+ox,(p.x+p.y)*8+oy-p.z
    if sx>-8 and sy>-8 and sx<vw+8 and sy<vh+8 then sprite(ids.white,sx,sy,p.r,p.g,p.b,p.a or 255,false,(p.size or 1)/4) end
  end
  if scene.weather and scene.weatherPower>0 then weather(scene,ox,oy) end
  if n>0 then
    mesh:setVertices(data,1,n*4)
    mesh:setDrawRange(1,n*6)
    g.setShader(shader)
    shader:send('grey',scene.grey or 0)
    g.setColor(1,1,1)
    g.draw(mesh)
    g.setShader()
  end
  R.stats.quads,R.stats.tiles=n,tiles
  R.ox,R.oy=ox,oy
end
-- Draw one figure, item or effect from its record.
function R.figure(e,ox,oy)
  local sx,sy=(e.x-e.y)*16+ox,(e.x+e.y)*8+oy-(e.z or 0)
  if sx<-70 or sx>R.w+70 or sy<-40 or sy>R.h+110 then return end
  local a=e.ghost or e.alpha or 255
  if e.shadow then sprite(shadows[e.shadow],sx,sy,0,0,0,floor(80*a/255)) end
  if e.ring then sprite(ids.cursor,sx,sy,e.ring[1],e.ring[2],e.ring[3],230) end
  local id,flip=e.sprite,e.flip
  if e.look then
    local d=e.dir
    if d>4 then d,flip=8-d,true end
    id=e.look==true and R.heroBase+d*9+e.frame-1 or e.look[d*9+e.frame-1]
  end
  local r,gg,b=235,235,235
  if e.tint then r,gg,b=e.tint[1],e.tint[2],e.tint[3] end
  if e.flash and e.flash>0 then r,gg,b=255,120,110 end
  sprite(id,sx,sy-(e.lift or 0),r,gg,b,a,flip,e.scale)
  if e.bar and not e.ghost then
    local y=floor(sy-(e.lift or 0)-36-(e.tall or 0))
    rect(floor(sx)-9,y,18,3,20,14,30,210) rect(floor(sx)-8,y+1,floor(16*max(0,min(1,e.bar))+.5),1,e.pet and 130 or 226,e.pet and 220 or 64,90,255)
  end
end

-- Fill the small light map before the scene, so that the frame changes its target only once.
-- Return 0 for full daylight, 1 for plain dim light without lamps and 2 for a light map.
local lampN=0
local function lamp(x,y,l,z)
  local sx,sy=((x-y)*16+R.ox)/4,((x+y)*8+R.oy-(z or 0)-10)/4
  local r=l[4]/4*(1+.03*sin(R.lampTime*7+x*3+y*5))
  if sx>-r and sy>-r and sx<lightW+r and sy<lightH+r then
    local p=R.lampPower/255
    g.setColor(l[1]*p,l[2]*p,l[3]*p)
    g.draw(lightImage,sx,sy,0,r/32,r/32*.72,32,32)
    lampN=lampN+1
  end
end
function R.lights(scene)
  local am=scene.ambient
  if am[1]>.985 and am[2]>.985 and am[3]>.985 then R.lit=0 return end
  if scene.lampPower<=.02 then R.lit=1 return end
  local lights,built=World.lights,World.build
  R.ox,R.oy=floor(R.w/2-scene.camx),floor(R.h/2-scene.camy)
  R.lampPower,R.lampTime=scene.lampPower,scene.time
  g.setCanvas(lightMap)
  g.clear(am[1],am[2],am[3],1)
  g.setBlendMode('add')
  lampN=0
  local cx,cy=floor(scene.x/16),floor(scene.y/16)
  local inside=scene.inside or 0
  for j=cy-2,cy+2 do for i=max(0,cx-2),cx+2 do
    local c=lights[j*64+i]
    if c then for k=1,#c do
      local q=c[k]
      local at=floor(q.y)*W+floor(q.x)
      local b=built[at]
      -- A closed building hides its lamps. Its windows still glow.
      if b==0 or b==inside or D.things[q.id].win then lamp(q.x,q.y,q.l,World.height[at]*2) end
    end end
  end end
  for k=1,#scene.lights do local q=scene.lights[k] lamp(q.x,q.y,q.l,q.z) end
  g.setBlendMode('alpha')
  R.lit=2
  R.stats.lamps=lampN
end
-- Multiply the finished scene by the light.
function R.shade(scene)
  if R.lit==0 then return end
  g.setBlendMode('multiply','premultiplied')
  if R.lit==1 then
    local am=scene.ambient
    g.setColor(am[1],am[2],am[3],1) g.rectangle('fill',0,0,R.w,R.h)
  else g.setColor(1,1,1) g.draw(lightMap,0,0,0,4,4) end
  g.setBlendMode('alpha')
end
return R
