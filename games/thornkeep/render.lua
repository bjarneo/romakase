-- Draw the scene. One vertex stream holds the ground, things and figures in painter's order.
local ffi=require 'ffi'
local D,A,World,Sky=require 'defs',require 'atlas',require 'world',require 'sky'
local motion,Stage,Models,Cast=require 'motion',require 'stage',require 'models',require 'cast'
local Marks,Map,Art,Wardrobe=require 'marks',require 'markmap',require 'markart',require 'wardrobe'
local R={}
local g=love.graphics
local floor,ceil,min,max,sin,cos=math.floor,math.ceil,math.min,math.max,math.sin,math.cos
local W,H,LAND=D.W,D.H,D.LAND
ffi.cdef[[
typedef struct { float x,y,u,v; uint8_t r,g,b,a; } tk_vertex;
typedef struct { float u0,v0,u1,v1,w,h,ox,oy; } tk_sprite;
typedef struct { int16_t id,lift,tone,smoke; } tk_roof;
]]
local MAXQ=7040
local GLOWS=600                 -- The most quads of the lights that the dark does not dim.
local lightMesh
local data,verts,image,shader,ashen
local meshes,turn={},1               -- The buffers for the quads of a frame. The next frame uses the next one, so the graphics chip still reads its own.
-- The same memory as plain numbers: 5 floats and 20 bytes for each vertex. The colour is in the last 4 bytes.
-- A reference such as verts[i] is a new object until the compiler knows the code. A number that goes into an array never is,
-- so the writers that run hundreds of times in a frame use these two and leave no garbage.
local dots,tints,cells
local n=0
local moving                    -- 1 for each terrain whose picture changes with the time.
R.sprites={}
local S                         -- Sprite records.
local ids=R.sprites
local terrainSprite=ffi.new('int32_t[?]',(#D.terrain+1)*64)
local floorSprite=ffi.new('int32_t[?]',(#D.floors+1)*16)
local U,V=1/A.w,1/A.h
local lightMap,lightImage,lightW,lightH,lightQuad,lightX,lightY
local Lamps=require 'lamps'
local RIM=2                -- The light map has so many pixels more at each side, because it can serve one more frame while the view moves.
local cloudImage,cloudQuad,mistImage,mistQuad
R.w,R.h,R.density=320,240,1
R.stats={quads=0,tiles=0}

function R.load()
  g.setDefaultFilter('nearest','nearest')
  local most=g.getSystemLimits().texturesize
  assert(most>=math.max(A.w,A.h),'Norn needs textures of '..math.max(A.w,A.h)..' pixels, and this graphics chip has a limit of '..most..'.')
  image=g.newImage('atlas.png')
  image:setFilter('nearest','nearest')
  R.image=image
  local list={}
  for hi,name,x,y,w,h,ox,oy in A.data:gmatch('(@?)(%S+) (%d+) (%d+) (%d+) (%d+) (%-?%d+) (%-?%d+)\n') do
    local k=hi=='@' and .5 or 1
    list[#list+1]={name,x*U,y*V,(x+w)*U,(y+h)*V,w*k,h*k,ox*k,oy*k}
  end
  Art.sprites(list)
  A.data=nil
  S=ffi.new('tk_sprite[?]',#list+1+Stage.MAXCELLS)
  for i,r in ipairs(list) do
    ids[r[1]]=i
    local s=S[i]
    s.u0,s.v0,s.u1,s.v1=r[2],r[3],r[4],r[5]
    s.w,s.h,s.ox,s.oy=r[6],r[7],r[8],r[9]
  end
  -- The page of figures uses the same vertex stream. Its texture coordinates start at 1.
  local page=Stage.load(S,#list+1)
  R.S=S
  for t,name in ipairs(D.terrain) do for f=0,3 do for k=0,15 do
    terrainSprite[t*64+f*16+k]=ids[name..f..'_'..k] or ids[name..'_'..k]
  end end end
  moving=ffi.new('uint8_t[?]',#D.terrain+1)
  for t=1,#D.terrain do for f=1,3 do for k=0,15 do if terrainSprite[t*64+f*16+k]~=terrainSprite[t*64+k] then moving[t]=1 end end end end
  for f,name in ipairs(D.floors) do for k=0,15 do
    local src=name=='lavapool' and 'lava0' or name=='waterpool' and 'water0' or 'f_'..name
    floorSprite[f*16+k]=ids[src..'_'..k]
  end end
  data=love.data.newByteData(ffi.sizeof('tk_vertex')*MAXQ*4)
  verts=ffi.cast('tk_vertex*',data:getFFIPointer())
  dots,tints,cells=ffi.cast('float*',verts),ffi.cast('uint8_t*',verts),ffi.cast('int32_t*',verts)
  -- LÖVE sends only the changed part of a static buffer, and the whole of a stream buffer.
  meshes={}
  for k,count in ipairs{MAXQ,MAXQ,MAXQ,MAXQ,MAXQ,GLOWS} do
    local map=ffi.new('uint16_t[?]',count*6)
    for q=0,count-1 do local b,i=q*4,q*6 map[i],map[i+1],map[i+2],map[i+3],map[i+4],map[i+5]=b,b+1,b+2,b,b+2,b+3 end
    local mesh=g.newMesh(count*4,'triangles','static')
    local bytes=love.data.newByteData(ffi.sizeof(map))
    ffi.copy(bytes:getFFIPointer(),map,ffi.sizeof(map))
    mesh:setVertexMap(bytes,'uint16')
    mesh:setTexture(image)
    meshes[k]=mesh
  end
  lightMesh=table.remove(meshes)
  R.bed.n,R.bed.w,R.bed.meshes=0,0,{table.remove(meshes),table.remove(meshes)}
  -- OpenGL ES gives a function argument medium precision, which is too coarse for this atlas.
  -- The varying has high precision, so both shaders read it directly.
  R.plain=g.newShader('vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) { return Texel(t,VaryingTexCoord.xy)*c; }')
  -- Low alpha holds light or shadow falloff, up to 12 of 255. Midrange alpha, from 24 on, holds ground edge noise.
  -- These lines run for each layer of each pixel, so a frame has time for few of them. A dead hero sees grey, and a mark has patterns:
  -- both have shaders of their own. The first two pictures are the same in each of them, so that they have the same texture units.
  -- The result already has its alpha, because the map of the marks holds such colours.
  local function scene(before,sheet,after,grey,head)
    local code=(head or '')..([[
    #ifdef PIXEL
    extern Image figures;
    extern Image chart;
    extern highp vec2 spots;
    #endif
    BEFORE
    #ifdef PIXEL
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p;
      if (VaryingTexCoord.x<1.0) p=Texel(t,VaryingTexCoord.xy);
      else if (VaryingTexCoord.x<2.0) p=Texel(figures,VaryingTexCoord.xy-vec2(1.0,0.0));
      SHEET
      else { p=Texel(chart,(floor((VaryingTexCoord.xy-vec2(64.0,0.0))*spots)+0.5)/spots); GREY return p; }
      number a=abs(p.a-0.5)<0.45 ? clamp((c.a+p.a)*6.25-5.75,0.0,1.0) : min(1.0,p.a*21.25)*c.a;
      vec3 q=p.rgb*c.rgb;
      AFTER
      return vec4(q*a,a);
    }
    #endif]]):gsub('BEFORE',function() return before end):gsub('SHEET',function() return sheet end):gsub('AFTER',function() return after end):gsub('GREY',function() return grey end)
    local made=g.newShader(code)
    made:send('figures',page)
    return made
  end
  -- The pictures of a blow, such as an arrow or a stone, have their light and their alpha in the picture.
  local signs='#ifdef PIXEL\nextern Image signs;\n#endif'
  local blow='else if (VaryingTexCoord.x<34.0) { p=Texel(signs,VaryingTexCoord.xy-vec2(2.0,0.0))*c; GREY return vec4(p.rgb*p.a,p.a); }'
  shader=scene(signs,blow,'','')
  ashen=scene(signs,blow,'q=dot(q,vec3(0.3,0.55,0.15))*vec3(0.92,0.98,1.1);','p.rgb=vec3(dot(p.rgb,vec3(0.3,0.55,0.15)));')
  -- This shader also draws the shapes of a blow.
  local new=g.getSupported().glsl3
  local grey='if (grey>0.0) p.rgb=vec3(dot(p.rgb,vec3(0.3,0.55,0.15)));'
  R.marked=scene('extern highp float grey;'..Art.sheet(#Marks.kinds,new),[[
      else if (VaryingTexCoord.x<64.0) { p=VaryingTexCoord.x<34.0 ? Texel(signs,VaryingTexCoord.xy-vec2(2.0,0.0))*c : heat(c); ]]..grey..[[ return vec4(p.rgb*p.a,p.a); }]],
      'if (grey>0.0) q=dot(q,vec3(0.3,0.55,0.15))*vec3(0.92,0.98,1.1);',grey,new and '#pragma language glsl3\n')
  Art.send(R.marked,Marks.kinds)
  shader:send('signs',Art.load()) ashen:send('signs',Art.load())
  Map.load(new)
  local id=love.image.newImageData(64,64)
  id:mapPixel(function(x,y) local d=math.sqrt((x-31.5)^2+(y-31.5)^2)/32 local v=max(0,1-d) v=v*v*(3-2*v) return v,v,v,1 end)
  lightImage=g.newImage(id) lightImage:setFilter('linear','linear')
  Lamps.load(lightImage)
  -- Soft noise for the shadows of the clouds and for the mist. It repeats without a seam.
  local function soft(low,high,least)
    local image=love.image.newImageData(64,64)
    local function grid(x,y,cells)
      x,y=x/64*cells,y/64*cells
      local a,b=floor(x),floor(y)
      local u,v=x-a,y-b
      u,v=u*u*(3-2*u),v*v*(3-2*v)
      local function at(i,j) local h=sin(i%cells*127.1+j%cells*311.7+cells*7.3)*43758.5453 return h-floor(h) end
      local p,q=at(a,b),at(a,b+1)
      p,q=p+(at(a+1,b)-p)*u,q+(at(a+1,b+1)-q)*u
      return p+(q-p)*v
    end
    image:mapPixel(function(x,y)
      local v=grid(x,y,4)*.55+grid(x,y,9)*.3+grid(x,y,20)*.15
      v=max(0,min(1,(v-low)/(high-low)))
      return 1,1,1,least+(1-least)*v*v*(3-2*v)
    end)
    image=g.newImage(image) image:setFilter('linear','linear') image:setWrap('repeat','repeat')
    return image
  end
  cloudImage,mistImage=soft(.42,.66,0),soft(.2,.8,.3)
  cloudQuad,mistQuad=g.newQuad(0,0,1,1,64,64),g.newQuad(0,0,1,1,64,64)
end
function R.resize(w,h)
  R.w,R.h=w,h
  lightW,lightH=ceil(w/4)+1+RIM*2,ceil(h/4)+1+RIM*2
  local chart,W,H,x,y=Map.resize(w,h,R.density,lightW,lightH)
  for _,s in ipairs{shader,ashen,R.marked} do s:send('chart',chart) s:send('spots',{W,H}) end
  lightMap,lightX,lightY=chart,x,y
  R.last.on=false
  lightQuad=g.newQuad(x,y,lightW,lightH,W,H)
end

-- True when the picture has a flame of a blow. Its texture coordinates start at 34, and only the shader of the marks knows its colours.
local heat=false
-- Write the corner k of the quad q.
local function put(q,k,x,y,u,v,r,gg,b,a)
  local i=q*20+k*5
  local j=i*4+16
  dots[i],dots[i+1],dots[i+2],dots[i+3]=x,y,u,v
  tints[j],tints[j+1],tints[j+2],tints[j+3]=r,gg,b,a
end
-- One quad with free corners. Each corner has a place and a texture coordinate. a is the alpha of the first two corners and a2 of the last two. a1 and a3 change the second and the fourth corner.
function R.corners(x0,y0,u0,v0,x1,y1,u1,v1,x2,y2,u2,v2,x3,y3,u3,v3,r,gg,b,a,a2,a1,a3)
  if n>=MAXQ then return end
  if u0>=34 then heat=true end
  put(n,0,x0,y0,u0,v0,r,gg,b,a)
  put(n,1,x1,y1,u1,v1,r,gg,b,a1 or a)
  put(n,2,x2,y2,u2,v2,r,gg,b,a2 or a)
  put(n,3,x3,y3,u3,v3,r,gg,b,a3 or a2 or a)
  n=n+1
end
-- A pack can take each upright quad for a time, for example to cut a person at the edge of a column. nil ends it.
local taker
function R.take(fn) taker=fn end
local function sprite(id,x,y,r,gg,b,a,flip,k)
  if n>=MAXQ then return end
  local s=S[id]
  local u0,u1=s.u0,s.u1
  local w,h,ox,oy=s.w,s.h,s.ox,s.oy
  if flip then u0,u1=u1,u0 ox=w-ox end
  if k then w,h,ox,oy=w*k,h*k,ox*k,oy*k end
  x,y=x-ox,y-oy
  if taker then return taker(x,y,w,h,u0,s.v0,u1,s.v1,r,gg,b,a) end
  local i,j,v0,v1=n*20,n*80,s.v0,s.v1
  if u0>=34 then heat=true end
  n=n+1
  dots[i],dots[i+1],dots[i+2],dots[i+3]=x,y,u0,v0
  dots[i+5],dots[i+6],dots[i+7],dots[i+8]=x+w,y,u1,v0
  dots[i+10],dots[i+11],dots[i+12],dots[i+13]=x+w,y+h,u1,v1
  dots[i+15],dots[i+16],dots[i+17],dots[i+18]=x,y+h,u0,v1
  tints[j+16],tints[j+17],tints[j+18],tints[j+19]=r,gg,b,a
  tints[j+36],tints[j+37],tints[j+38],tints[j+39]=r,gg,b,a
  tints[j+56],tints[j+57],tints[j+58],tints[j+59]=r,gg,b,a
  tints[j+76],tints[j+77],tints[j+78],tints[j+79]=r,gg,b,a
end
R.sprite=sprite
-- Draw a part of a sprite on four free corners, such as a mirror image on the tiles of a lake.
-- q holds x,y on the screen and i,j in the pixels of the sprite for each corner, in the order of a circle.
function R.patch(id,q,r,gg,b,a)
  if n>=MAXQ then return end
  local s=S[id]
  local du,dv=(s.u1-s.u0)/s.w,(s.v1-s.v0)/s.h
  if s.u0>=34 then heat=true end
  for k=0,3 do local c=k*4 put(n,k,q[c],q[c+1],s.u0+q[c+2]*du,s.v0+q[c+3]*dv,r,gg,b,a) end
  n=n+1
end
-- A plain rectangle in the same stream.
local function rect(x,y,w,h,r,gg,b,a)
  if n>=MAXQ then return end
  local s=S[ids.white]
  local u,q=(s.u0+s.u1)/2,(s.v0+s.v1)/2
  if taker then return taker(x,y,w,h,u,q,u,q,r,gg,b,a) end
  local i,j=n*20,n*80
  n=n+1
  dots[i],dots[i+1],dots[i+2],dots[i+3]=x,y,u,q
  dots[i+5],dots[i+6],dots[i+7],dots[i+8]=x+w,y,u,q
  dots[i+10],dots[i+11],dots[i+12],dots[i+13]=x+w,y+h,u,q
  dots[i+15],dots[i+16],dots[i+17],dots[i+18]=x,y+h,u,q
  tints[j+16],tints[j+17],tints[j+18],tints[j+19]=r,gg,b,a
  tints[j+36],tints[j+37],tints[j+38],tints[j+39]=r,gg,b,a
  tints[j+56],tints[j+57],tints[j+58],tints[j+59]=r,gg,b,a
  tints[j+76],tints[j+77],tints[j+78],tints[j+79]=r,gg,b,a
end
R.rect=rect
-- A plain quad around a place. ax,ay is half of its length and bx,by half of its width. With tip, it is a leaf with a point at both ends:
-- its widest place is at the part tip of its length, and the end behind it is longer.
local function slab(x,y,ax,ay,bx,by,r,gg,b,a,tip)
  if n>=MAXQ then return end
  local s=S[ids.white]
  local u,q=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  if tip then
    put(n,0,x-ax*(1+tip),y-ay*(1+tip),u,q,r,gg,b,a)
    put(n,1,x+ax*tip-bx,y+ay*tip-by,u,q,r,gg,b,a)
    put(n,2,x+ax,y+ay,u,q,r,gg,b,a)
    put(n,3,x+ax*tip+bx,y+ay*tip+by,u,q,r,gg,b,a)
  else
    put(n,0,x-ax-bx,y-ay-by,u,q,r,gg,b,a)
    put(n,1,x+ax-bx,y+ay-by,u,q,r,gg,b,a)
    put(n,2,x+ax+bx,y+ay+by,u,q,r,gg,b,a)
    put(n,3,x-ax+bx,y-ay+by,u,q,r,gg,b,a)
  end
  n=n+1
end
-- Draw a piece that a blow knocks from a body. sheds.lua tells the forms and moves the pieces.
local shard do
local forms=require('sheds').forms
local DROP,CHIP,SPLINTER,MIST,SPARK=forms.drop,forms.chip,forms.splinter,forms.mist,forms.spark
function shard(p,x,y)
  local form,k,r,gg,b,a=p.form,p.size,p.r,p.g,p.b,p.a
  if form==MIST then sprite(ids.halo,x,y,r,gg,b,a,false,k*(.55+.75*p.t/p.life))
  elseif form==DROP and p.down>0 then slab(x,y,k*.95,0,0,max(.6,k*.45),r,gg,b,a,0)
  elseif form==DROP or form==SPARK then
    -- A drop and a spark stretch along their way on the screen.
    local vx,vy=(p.vx-p.vy)*16,(p.vx+p.vy)*8-p.vz
    local l=math.sqrt(vx*vx+vy*vy)+.01
    if form==DROP then
      local long,thin=(k*.7+l*.012)/l,k*.62/l
      slab(x,y,vx*long,vy*long,-vy*thin,vx*thin,r,gg,b,a,.35)
    else
      local long,thin=(k*.5+l*.02)/l,k*.5/l
      slab(x,y,vx*long,vy*long,-vy*thin,vx*thin,r,gg,b,a)
    end
  else
    -- The other forms turn in the air, so their width and their light change.
    local c,s,turn,flat=cos(p.spin),sin(p.spin),sin(p.spin*1.7+k),p.down>0 and .6 or 1
    local tone=.84+.3*turn
    local red,green,blue=min(255,r*tone),min(255,gg*tone),min(255,b*tone)
    if form==CHIP then
      -- A chip has a dark side below, so it looks like a block.
      local long,thin=k*.55,k*.42*(.5+.5*turn*turn)
      slab(x,y+.26*k,c*long,s*long*flat,-s*thin,c*thin*flat,red*.5,green*.5,blue*.5,a)
      slab(x,y,c*long,s*long*flat,-s*thin,c*thin*flat,red,green,blue,a)
    elseif form==SPLINTER then
      local long,thin=k*1.25,.5+.12*k
      slab(x,y,c*long,s*long*flat,-s*thin,c*thin*flat,red,green,blue,a)
    else
      local long,thin=k*(p.slim>0 and 1.25 or .95),k*(p.slim>0 and p.slim or .75)*(.25+.75*turn*turn)
      slab(x,y,c*long,s*long*flat,-s*thin,c*thin*flat,red,green,blue,a,.1)
    end
  end
end
end
-- Small movements ---------------------------------------------------------------
-- Fire, smoke, cloth and leaves follow the clock, the wind and their place, so they need no state.
local now,wind,drift,haze=0,0,0,0         -- drift is the way of the wind until now, in pixels. haze is the way of the mist.
local blaze,flame,wick=ffi.new('int32_t[8]'),ffi.new('int32_t[8]'),ffi.new('int32_t[8]')
local cloth=ffi.new('int32_t[3][6]')
local cold=ffi.new('int32_t[20]')          -- The pictures of lamps and fires that are out.
local moves=ffi.new('uint8_t[?]',D.MOST)       -- How a thing moves.
local bends=ffi.new('float[?]',D.MOST)         -- How far the wind moves the top of a plant, in pixels.
-- Bend the last sprite. Its foot stays in place.
local function lean(dx) if n>=MAXQ then return end local i=(n-1)*20 dots[i],dots[i+5]=dots[i]+dx,dots[i+5]+dx end
-- The trunk of a thin tree still blocks the way, so the foot of a tree in front of a mark or of the hero stays solid.
-- y is the place of the foot on the screen, and a is its alpha.
-- The last sprite splits 16 pixels above that place. The lower part fades out toward the crown.
function R.foot(y,a)
  if n>=MAXQ then return end
  local v=(n-1)*20
  local k=(y-16-dots[v+1])/(dots[v+11]-dots[v+1])
  if k<=0 then return end
  for i=0,1 do
    local top,low=v+i*5,v+15-i*5
    local j=low*4+16
    local lx,ly,lu,lv,r,gg,b=dots[low],dots[low+1],dots[low+2],dots[low+3],tints[j],tints[j+1],tints[j+2]
    put(n,3-i,lx,ly,lu,lv,r,gg,b,a)
    dots[low],dots[low+1],dots[low+3]=dots[top]+(lx-dots[top])*k,dots[top+1]+(ly-dots[top+1])*k,dots[top+3]+(lv-dots[top+3])*k
    put(n,i,dots[low],dots[low+1],lu,dots[low+3],r,gg,b,tints[j+3])
  end
  if dots[v+2]>=2 then hot() end
  n=n+1
end
-- Waves of wind go over the land from right to left.
local function gust(x,y) return sin(now*1.8+(x-y)*.55+(x+y)*.21)*(.4+.35*wind)-wind*.45 end
local function burn(list,x,y,seed,k) sprite(list[floor(now*11+seed)%8],x,y,250,250,250,255,seed%2==0,k) end
local function sparks(x,y,seed,count,high,wide)
  for j=1,count do
    local u=(now*.7+seed*.17+j*.618)%1
    rect(x+sin(j*17+seed+u*4)*wide*(.4+u)-wind*7*u*u,y-u*high,.5,1,255,226-110*u,90-60*u,255*(1-u))
  end
end
local function smoke(x,y,seed,count,high,tone,a)
  for j=1,count do
    local u=(now*.15+seed*.13+j/count)%1
    sprite(ids.halo,x+sin(u*6+j*2+seed)*1.6-(4+high*wind*.5)*u*u,y-u*high,tone,tone,tone+8,a*min(1,u*6)*(1-u*u),false,.26+.62*u)
  end
end
R.smoke=smoke
-- Bend the last sprite, and return the wind at a place of the map. The packs use both for their own pictures.
R.lean,R.gust=lean,gust
local stirs={}                          -- The names of the movements that the packs bring.
-- Move one thing. x and y hold its foot on the screen. seed differs from place to place.
local function stir(kind,x,y,seed,light)
  local flick=sin(now*9+seed)*.6+sin(now*23+seed*2)*.4
  if kind==1 then                         -- Campfire
    sprite(ids.halo,x,y-7,255,132,40,84+14*flick,false,1.2)
    burn(blaze,x,y-1,seed) sparks(x,y-10,seed,6,24,4) smoke(x,y-15,seed,6,38,138,120)
  elseif kind==2 then                     -- Brazier
    sprite(ids.halo,x,y-20,255,140,44,76+14*flick,false,.9)
    burn(blaze,x,y-15,seed,.8) sparks(x,y-24,seed,4,16,3)
  elseif kind==3 then                     -- Hearth
    burn(flame,x-5,y-1.5,seed,.8) burn(flame,x-2,y,seed+3,.7)
    sprite(ids.halo,x-4,y-4,255,140,44,66+16*flick,false,.6)
  elseif kind==4 then                     -- Forge
    burn(flame,x-2,y-11.5,seed,.7) burn(flame,x+3,y-11,seed+5,.8)
    sprite(ids.halo,x+1,y-13,255,120,40,96+22*flick,false,.8) sparks(x+1,y-14,seed,5,20,5)
  elseif kind==5 then                     -- Cauldron
    burn(wick,x-3,y+1.5,seed) burn(wick,x+1,y+2.5,seed+3) burn(wick,x+4,y+1,seed+5)
    for j=1,4 do
      -- A bubble grows on the brew and breaks.
      local u=(now*.9+j*.618+seed*.1)%1
      local k=floor(now*.9+j*.618+seed*.1)*5+j*3
      local size=u<.8 and .5+1.5*u or 2.5
      rect(x-3+k%7-size/2,y-13+k%3-size/2,size,size*.7,200,255,214,u<.8 and 235 or 110)
    end
    smoke(x,y-15,seed,4,22,168,90)
  elseif kind==6 then                     -- Candles
    for j=0,3 do local a,b=cos(j*2)*4,sin(j*2)*4 burn(wick,x+(a+b)*.707,y+(a-b)*.354-(5+j%3*2)*.866,seed+j*3,.9) end
    sprite(ids.halo,x,y-7,255,196,96,52+10*flick,false,.6)
  elseif kind==7 then                     -- Altar
    burn(wick,x-.7,y-14.3,seed,.9) burn(wick,x+7.8,y-18.5,seed+3,.9)
    sprite(ids.halo,x-.7,y-17,255,214,130,54+10*flick,false,.4) sprite(ids.halo,x+7.8,y-21,255,214,130,54+10*flick,false,.4)
    sprite(ids.halo,x-1.4,y-26,255,240,180,60+26*sin(now*1.6),false,.45)
  elseif kind==8 then                     -- The torches of a cave
    for j=0,1 do
      local a,b=x-17+j*21.2,y-18.4+j*10.6
      sprite(ids.halo,a,b-4,255,140,44,82+16*flick,false,.75) burn(flame,a,b,seed+j*3) sparks(a,b-7,seed+j*5,3,14,2)
    end
  elseif kind==9 then                     -- Street lamp
    sprite(ids.halo,x,y-32,255,200,100,(32+116*light)*(1+.09*flick),false,.8)
    -- Moths come to the light.
    if light>.45 then for j=1,2 do local a=now*(2.1+j*.7)+seed+j*2 rect(x+sin(a)*(6+2*sin(a*.7)),y-33+cos(a*1.3)*5,1,sin(now*30+j)>0 and 1 or .5,244,232,206,210) end end
  elseif kind==10 then                    -- Fountain
    for j=1,16 do
      local u=(now*1.15+j*.618)%1
      local a=j*2.4
      rect(x+cos(a)*(1+11*u),y-22+sin(a)*5*u-12*u+27*u*u,j%3==0 and 1 or .5,u<.75 and 1.5 or .5,u<.4 and 240 or 196,u<.4 and 252 or 234,255,230-90*u)
    end
    for j=1,5 do
      local t=now*.8+j*.618
      local u,k=t%1,floor(t)*3+j*5
      local a=k*2.4
      rect(x+cos(a)*8-1-2*u,y-5.5+sin(a)*3,2+4*u,.5,236,250,255,240*(1-u))
    end
  elseif kind==12 then                    -- Ghost lamp
    local beat=1+.22*sin(now*1.7+seed)
    sprite(ids.halo,x,y-23,96,244,240,67*beat,false,.75) sprite(ids.halo,x,y-23,192,255,254,150*beat,false,.16)
    for j=1,3 do local u=(now*.3+j*.333+seed*.07)%1 rect(x+sin(u*7+j*2)*4,y-22-u*15,.5,.5,176,255,236,220*(1-u)) end
  elseif kind==13 then                    -- Pedestal
    for j=1,5 do local u=(now*.4+j*.618)%1 rect(x+sin(j*11)*6,y-15-u*20,.5,1,255,226,130,230*(1-u)*min(1,u*4)) end
  elseif kind==14 then                    -- A spark of light on crystals, ore and herbs
    local t=now*.45+seed*.137
    local u=t%1
    if u<.2 then
      local k=floor(t)*7+seed
      local a,b,c=x+k*3%9-4,y-4-k*5%9,255*sin(u*15.7)
      rect(a-1,b,2.5,.5,255,255,240,c) rect(a,b-1,.5,2.5,255,255,240,c)
    end
  elseif kind==15 then                    -- The fire of an arch
    sprite(ids.halo,x-4,y-68,255,154,24,76+floor(21*sin(now*4)))
    sprite(ids.halo,x-4,y-68,255,255,190,230,false,.16)
    for j=1,21 do
      local t=(now*.56+j*.618)%1
      rect(x-4+floor(sin(17*j+t*3)*(6+8*t)),y-65-floor(t*17),.5,1,255,215,74,255*(1-t))
    end
  elseif kind==20 then                    -- Steam over warm water
    for j=1,3 do
      local u=(now*.11+seed*.137+j/3)%1
      sprite(ids.halo,x+sin(u*5+j*2.3+seed)*4-(3+9*wind)*u,y-2-u*30,238,246,250,120*min(1,u*4)*(1-u),false,.5+1.1*u)
    end
  elseif kind==21 then stir(2,x,y-11,seed,light)          -- The fire of a high bowl of stone
  elseif kind>31 then
    -- A pack can move its own things. The field stir in the row of the thing is the name of a function in R.stirs.
    local f=R.stirs[stirs[kind-31]]
    if f then f(x,y,seed,light) end
  elseif kind>15 then                     -- A lamp or a fire that is out: 16 brazier, 17 campfire, 18 lamp, 19 candles
    sprite(cold[kind],x,y,34,30,52,158)
    if kind<18 then
      -- The coals breathe below the ash.
      local beat=.55+.45*sin(now*1.4+seed)
      local top=y-(kind==16 and 15.5 or 2)
      sprite(ids.halo,x,top,255,64,20,34+44*beat,false,.42)
      for j=0,4 do local v=.5+.5*sin(now*2.1+j*2.3+seed) rect(x-3.5+j*3%5*1.6,top-.5+j%2*1.4,1,.5,255,86+70*v,30,90+150*v*beat) end
      smoke(x,top-2,seed,3,22,126,74)
    else smoke(x,y-(kind==18 and 32 or 8),seed,2,13,120,46) end
  end
end
R.stirs={}
local function prepareMoves()
  for k=0,7 do blaze[k],flame[k],wick[k]=ids['blaze_'..k],ids['flame_'..k],ids['wick_'..k] end
  for v=1,2 do for k=0,5 do cloth[v][k]=ids['banner_'..v..(k>0 and '_wave'..k or '')] end end
  for name,k in pairs{campfire=1,brazier=2,hearth=3,forge=4,cauldron=5,candles=6,altar=7,cavemouth=8,lamp=9,fountain=10,banner=11,ghostlamp=12,pedestal=13,
    crystal=14,ember_rock=14,frost_rock=14,silver_rock=14,moonbell=14,emberbloom=14,frostfern=14,arch=15,
    brazier_out=16,campfire_out=17,lamp_out=18,candles_out=19} do
    local t=D.things[name]
    moves[t.id]=k
    if t.like then cold[k]=ids[t.like] end
  end
  for _,t in ipairs(D.things) do if t.use=='chop' then bends[t.id]=1.5 end if t.move then moves[t.id]=t.move end end
  for name,k in pairs{bush=.9,berries=.9,flowers=.8,fern=.9,reeds=1.4,tallgrass=1.3,wheat=1.2,redcap=.3,moonbell=.7,frostfern=.6,emberbloom=.6,web=.5} do bends[D.things[name].id]=k end
  -- The thing of a pack moves like the thing that its field moves names, such as moves='brazier'.
  for _,t in ipairs(D.things) do if t.moves then moves[t.id]=moves[D.things[t.moves].id] end end
  -- The row of a rock can ask for the glint of a crystal.
  for _,t in ipairs(D.things) do if t.glint then moves[t.id]=14 end end
  local own={}
  for _,t in ipairs(D.things) do
    bends[t.id]=t.bend or bends[t.id]
    if t.stir then
      if not own[t.stir] then stirs[#stirs+1]=t.stir own[t.stir]=31+#stirs end
      moves[t.id]=own[t.stir]
    end
  end
end
-- Rain, snow, ash and sand follow the clock and the camera.
local function weather(scene,ox,oy)
  local kind,power=scene.weather,scene.weatherPower
  local vw,vh=R.w,R.h
  -- A pack can bring what falls from the sky of its lands.
  local own=Sky.falls[kind]
  if own then return own(rect,vw,vh,power,scene.time,ox-drift,oy,wind) end
  local count=floor(vw*vh/(kind=='snow' and 850 or kind=='ash' and 500 or 1200)*power)
  local t=scene.time
  if kind=='rain' then
    for i=1,count do
      local a,b=(i*.61803)%1,(i*.75488)%1
      local long=6+i%4+floor(power*1.5)
      rect(floor((a*vw-drift*1.3+ox)%(vw+12)),floor((b*vh+t*(300+i%5*30)+oy)%(vh+12)-12),1,long,170,196,236,120)
      lean(long*(.08+.2*wind))
    end
    -- The drops break on the ground. On water they leave a ring.
    local terrain=World.terrain
    local water,murk=D.t.water,D.t.murk
    for i=1,floor(count*.45) do
      local k=t*2.7+i*.618
      local u=k%1
      k=floor(k)*13+i*7
      local x,y=((k*.61803%1)*vw+ox)%vw,((k*.75488%1)*vh+oy)%vh
      local a,b=(x-ox)/32,(y-oy)/16
      a,b=floor(a+b),floor(b-a)
      local under=a>=0 and b>=0 and a<W and b<H and terrain[b*W+a] or 0
      if under==water or under==murk then rect(x-1-3*u,y-.5-u,2+6*u,.5,214,236,255,150*(1-u)) rect(x-1-3*u,y+u,2+6*u,.5,214,236,255,110*(1-u))
      elseif u<.55 then rect(x-1-3*u,y-3*u,.5,.5,206,224,250,210) rect(x+1+3*u,y-3*u,.5,.5,206,224,250,210) end
    end
  elseif kind=='dust' then
    for i=1,count*2 do
      local a,b=(i*.61803)%1,(i*.75488)%1
      local x,y=(a*vw-drift*(1.5+i%5*.4)+ox)%(vw+8)-8,(b*vh+sin(t*2+i)*4+oy)%vh
      rect(x,y,3+i%8,i%3==0 and 1 or .5,255,236,190,110+i%4*30)
    end
  else
    local snow=kind=='snow'
    local fast=snow and 1+wind*.8 or 1
    for i=1,count do
      local a,b=(i*.61803)%1,(i*.75488)%1
      local fall=snow and 26+i%7*5 or 14+i%5*4
      local x,y=(a*vw+sin(t*.9+i)*9-drift*(snow and .5+i%3*.12 or .5)+ox)%vw,(b*vh+t*fall*(snow and 1.2 or 1)+oy)%vh
      local k=i%4==0 and 2 or 1
      if snow then rect(floor(x),floor(y),k*(fast>2 and 2 or 1),k,240,246,255,220)
      elseif i%6==0 then
        -- An ember glows and fades while it falls.
        rect(floor(x),floor(y),1,1,255,150,60,150+105*sin(t*5+i))
      else
        -- A flake turns while it falls, so it is wide and then narrow.
        local w=i%3==0 and 2 or 1.5 local tone=i%3*22
        rect(floor(x*2)*.5,floor(y*2)*.5,w,.5+.5*floor(1.5+sin(t*4+i*2)),168+tone,160+tone,164+tone,215)
      end
    end
  end
end
-- A ground tile with four corner heights, four shades and four alphas.
local function tile(id,x,y,h0,h1,h2,h3,s0,s1,s2,s3,a0,a1,a2,a3)
  if n>=MAXQ then return end
  -- The diamond occupies 32 by 16 logical pixels with one pixel of padding.
  local s=S[id]
  local u,v0=s.u0,s.v0
  local du,dv=(s.u1-u)/34,(s.v1-v0)/18
  local i,j=n*20,n*80
  n=n+1
  dots[i],dots[i+1],dots[i+2],dots[i+3]=x,y-h0,u+17*du,v0+dv
  dots[i+5],dots[i+6],dots[i+7],dots[i+8]=x+16,y+8-h1,u+33*du,v0+9*dv
  dots[i+10],dots[i+11],dots[i+12],dots[i+13]=x,y+16-h2,u+17*du,v0+17*dv
  dots[i+15],dots[i+16],dots[i+17],dots[i+18]=x-16,y+8-h3,u+du,v0+9*dv
  tints[j+16],tints[j+17],tints[j+18],tints[j+19]=s0,s0,s0,a0
  tints[j+36],tints[j+37],tints[j+38],tints[j+39]=s1,s1,s1,a1
  tints[j+56],tints[j+57],tints[j+58],tints[j+59]=s2,s2,s2,a2
  tints[j+76],tints[j+77],tints[j+78],tints[j+79]=s3,s3,s3,a3
end

-- Marks lie on the ground. Each tile draws its marks directly after its ground, so the ground in front never covers them.
-- The corners carry their place in the mark, and the pixel shader finds the exact edge.
-- markmap.lua draws the marks into a map of the view, and the tile here shows its part of this map.
local grid,GRID=Marks.grid,Marks.GRID
local function paint(x,y,sx,sy,h0,h1,h2,h3)
  if n>=MAXQ or not Map.tile(x,y,sx,sy,h0,h1,h2,h3) then return end
  local u,v,su,sv=Map.u,Map.v,Map.su,Map.sv
  local i,j=n*20,n*20+4
  n=n+1
  local x1,x3,y0,y1,y2,y3=sx+16,sx-16,sy-h0,sy+8-h1,sy+16-h2,sy+8-h3
  dots[i],dots[i+1],dots[i+2],dots[i+3]=sx,y0,u+sx*su,v+y0*sv
  dots[i+5],dots[i+6],dots[i+7],dots[i+8]=x1,y1,u+x1*su,v+y1*sv
  dots[i+10],dots[i+11],dots[i+12],dots[i+13]=sx,y2,u+sx*su,v+y2*sv
  dots[i+15],dots[i+16],dots[i+17],dots[i+18]=x3,y3,u+x3*su,v+y3*sv
  cells[j],cells[j+5],cells[j+10],cells[j+15]=-1,-1,-1,-1
end
local eyeX,eyeY=0,0
local function near(q)
  local r=q.r+1
  return math.abs((q.x-q.y)*16-eyeX)<R.w/2+r*23 and math.abs((q.x+q.y)*8-eyeY)<R.h/2+r*12+60
end
-- Collect the marks of one frame. Return the function that draws them, or nil when the view has none.
function R.lay(scene)
  local zones,traces=scene.zones,scene.traces
  R.dim=0                  -- The part of the glow around the hero that gives way to a mark.
  if not zones or #zones+#traces==0 then
    if Marks.on then Marks.lay({},{},near) end
    return nil,scene.sheet and R.marked or shader
  end
  eyeX,eyeY=scene.camx,scene.camy
  Marks.lay(zones,traces,near)
  if scene.lampPower>0 then R.dim=Marks.strength(zones,traces,scene.x,scene.y) end
  return Marks.on and paint or nil,scene.sheet and R.marked or shader
end
-- Show only the upper part k of the last sprite, so that it rises from the ground.
local function rise(k)
  if n>=MAXQ then return end
  local v=(n-1)*20
  local y,t=dots[v+1]+(dots[v+11]-dots[v+1])*(1-k),dots[v+3]+(dots[v+13]-dots[v+3])*k
  dots[v+1],dots[v+6],dots[v+13],dots[v+18]=y,y,t,t
end

-- Press the last sprite down to the part k of its height. Smoke grows in this way, because a straight cut shows at its foot.
local function grow(k)
  if n>=MAXQ then return end
  local v=(n-1)*20
  local y=dots[v+1]+(dots[v+11]-dots[v+1])*(1-k)
  dots[v+1],dots[v+6]=y,y
end
-- Turn the last sprite upside down.
local function over()
  if n>=MAXQ then return end
  local v=(n-1)*20
  local t,b=dots[v+3],dots[v+13]
  dots[v+3],dots[v+8],dots[v+13],dots[v+18]=b,b,t,t
end

-- Decks and rock faces -----------------------------------------------------------
-- 1 is a deck that hides the ground below it, and 2 is an open one.
local decks=ffi.new('uint8_t[256]')
local faces=ffi.new('int32_t[256][4]')    -- The near side at high x and at high y, and the rail in both directions.
local rock=ffi.new('int32_t[256][6]')     -- The picture of the rock, the height of its upper edge, the smallest drop, and the three lips.
-- Move the lower end of the last sprite down by dy pixels. left names the end that lies on the left.
local function slant(left,dy)
  if dy==0 or n>=MAXQ then return end
  local v=(n-1)*20
  if left then dots[v+1],dots[v+16]=dots[v+1]+dy,dots[v+16]+dy else dots[v+6],dots[v+11]=dots[v+6]+dy,dots[v+11]+dy end
end
-- Draw the sides of the decks around the tile i. A side starts at its upper end. The deck in front of a rail comes later,
-- and a figure on the deck behind a near side came earlier, so both stand in the right order.
local function sides(i,sx,sy,bits)
  local deck,floors=World.deck,World.floor
  local HU=D.HEIGHT
  local a,b,c,d=deck[i]*HU,deck[i+1]*HU,deck[i+W+1]*HU,deck[i+W]*HU
  if bits%2>=1 then local id=faces[floors[i-1]][0] if id>0 then sprite(id,sx,sy-a,224,220,232,255) slant(true,a-d) end end
  if bits%4>=2 then local id=faces[floors[i-W]][1] if id>0 then sprite(id,sx,sy-a,246,244,240,255) slant(false,a-b) end end
  if bits%8>=4 then local id=faces[floors[i+1]][2] if id>0 then sprite(id,sx+16,sy+8-b,224,220,232,255) slant(true,b-c) end end
  if bits>=8 then local id=faces[floors[i+W]][3] if id>0 then sprite(id,sx-16,sy+8-d,246,244,240,255) slant(false,d-c) end end
end
-- Draw the deck on the tile i. Water makes the light on a deck too dark, so a deck has a light of its own.
local function plank(i,k,sx,sy,marks,x,y)
  local deck,shade,terrain=World.deck,World.shade,World.terrain
  local HU,murk=D.HEIGHT,D.t.murk
  local a,b,c,d=deck[i]*HU,deck[i+1]*HU,deck[i+W+1]*HU,deck[i+W]*HU
  local tone=226+(x*7+y*13)%21
  tile(floorSprite[World.floor[i]*16+k],sx,sy,a,b,c,d,terrain[i]>murk and shade[i] or tone,terrain[i+1]>murk and shade[i+1] or tone,terrain[i+W+1]>murk and shade[i+W+1] or tone,terrain[i+W]>murk and shade[i+W] or tone,255,255,255,255)
  if marks then marks(x,y,sx,sy,a,b,c,d) end
end
local function flat(i)
  local height=World.height
  local a,b,c,d=height[i],height[i+1],height[i+W],height[i+W+1]
  return (max(a,b,c,d)-min(a,b,c,d))*D.HEIGHT<=10
end
-- Draw the surf at the foot of a face of rock. It climbs 7 pixels, and it is bright only where the rock leaves the water.
local function surf(i,sx,sy,h0,h1,h2,h3)
  local terrain,water=World.terrain,D.t.water
  local w0,w1,w2,w3=terrain[i]==water,terrain[i+1]==water,terrain[i+W+1]==water,terrain[i+W]==water
  if not (w0 or w1 or w2 or w3) then return end
  local top=min(h0,h1,h2,h3)+7
  local c=112+floor(44*sin(now*1.6+sx*.02))
  -- The corner across from a single dry one lies in the open water.
  tile(ids.snow_0,sx,sy,min(top,h0),min(top,h1),min(top,h2),min(top,h3),214,228,232,222,
    w0 and (w2 or not (w1 and w3)) and c or 0,w1 and (w3 or not (w0 and w2)) and c or 0,
    w2 and (w0 or not (w1 and w3)) and c or 0,w3 and (w1 or not (w0 and w2)) and c or 0)
end
-- Return how much rock shows at the corner j: 255 on a wall and 0 on soft ground.
local function crag(j)
  local height=World.height
  local h=height[j]
  local d=max(h-height[j-1],height[j-1]-h,h-height[j+1],height[j+1]-h,h-height[j-W],height[j-W]-h,h-height[j+W],height[j+W]-h)*D.HEIGHT
  return d>=13 and 255 or d<=7 and 0 or floor((d-7)*42)
end
-- Return the rock of a steep tile, or nil when its ground has no picture of a rock face. The highest corner gives the rock.
local function stone(i,h0,h1,h2,h3)
  local terrain=World.terrain
  local high=max(h0,h1,h2,h3)
  local q=rock[terrain[h0==high and i or h1==high and i+1 or h3==high and i+W or i+W+1]]
  if q[0]==0 then q=rock[terrain[h0==high and i+W+1 or i]] end
  if q[0]>0 and high-min(h0,h1,h2,h3)>=q[2] then return q end
end
-- Draw a face of rock. The layers of the rock follow the height, so they run on from tile to tile. a0 to a3 are the alphas.
local function face(q,i,x,y,sx,sy,h0,h1,h2,h3,a0,a1,a2,a3)
  if n>=MAXQ then return end
  local high,low=max(h0,h1,h2,h3),min(h0,h1,h2,h3)
  local s=S[q[0]]
  local du,dv=(s.u1-s.u0)/s.w,(s.v1-s.v0)/s.h
  local u,v0,top,most=s.u0+(x-y-1)%4*16*du,s.v0,q[1],s.h
  -- The left face looks into the light and the right one lies in the shade.
  local left,right=max(0,h0+h1-h2-h3),max(0,h0+h3-h1-h2)
  local l=left+right>0 and (left*243+right*158)/(left+right) or 196
  l=l+(x*13+y*7)%9-4
  local k=l*.26/(high-low)
  l=l*.74
  local a,b,c,d=floor(l+k*(h0-low)),floor(l+k*(h1-low)),floor(l+k*(h2-low)),floor(l+k*(h3-low))
  put(n,0,sx,sy-h0,u+16*du,v0+max(0,min(most,top-h0))*dv,a,a,a,a0)
  put(n,1,sx+16,sy+8-h1,u+32*du,v0+max(0,min(most,top-h1))*dv,b,b,b,a1)
  put(n,2,sx,sy+16-h2,u+16*du,v0+max(0,min(most,top-h2))*dv,c,c,c,a2)
  put(n,3,sx-16,sy+8-h3,u,v0+max(0,min(most,top-h3))*dv,d,d,d,a3)
  n=n+1
  -- Plants hang over the upper edge, where the tile behind it is not steep.
  if q[3]>0 then
    if h0-h3>7 and h1-h2>7 then if flat(i-W) then sprite(q[4],sx,sy-h0,a,a,a,255) slant(false,h0-h1) end
    elseif h0-h1>7 and h3-h2>7 then if flat(i-1) then sprite(q[3],sx,sy-h0,a,a,a,255) slant(true,h0-h3) end
    elseif h1-h2>7 and h3-h2>7 and h0-h1<8 and h0-h3<8 then sprite(q[5],sx,sy+8-floor((h1+h3)/2),b,b,b,255) end
  end
end
-- Draw a steep tile as a face of rock. Return 4 when its ground has no such face, and 0 when the face covers the tile.
-- The two triangles of a tile meet in a line from its upper to its lower corner. When three corners are level, one triangle is flat
-- ground, and the number of the odd corner comes back, 1 or 3. The number 2 is for a tile where the rock fades into the ground.
-- For these numbers the caller draws the ground of the tile and then calls weld.
local function cliff(i,x,y,sx,sy,h0,h1,h2,h3)
  local q=stone(i,h0,h1,h2,h3)
  if not q then return 4 end
  local odd=max(h0,h1,h2)-min(h0,h1,h2)<6 and 3 or max(h0,h2,h3)-min(h0,h2,h3)<6 and 1
  if not odd then
    local a,b,c,d=crag(i),crag(i+1),crag(i+W+1),crag(i+W)
    -- Rock that is almost clear needs no quad, and the ground below rock that is almost full needs none.
    if max(a,b,c,d)<40 then return 4 end
    -- Rock never fades into water.
    local terrain,water=World.terrain,D.t.water
    if min(a,b,c,d)<215 and terrain[i]~=water and terrain[i+1]~=water and terrain[i+W]~=water and terrain[i+W+1]~=water then return 2 end
  end
  face(q,i,x,y,sx,sy,h0,h1,h2,h3,255,255,255,255)
  if odd then return odd end
  surf(i,sx,sy,h0,h1,h2,h3)
  return 0
end
-- Join the ground of a tile with its face of rock. from is the number of quads before the ground.
local function weld(from,odd,i,x,y,sx,sy,h0,h1,h2,h3)
  if odd==2 then face(stone(i,h0,h1,h2,h3),i,x,y,sx,sy,h0,h1,h2,h3,crag(i),crag(i+1),crag(i+W+1),crag(i+W))
  elseif odd<4 then for q=from,n-1 do local v=verts+q*4 v[odd]=v[2] end end
  surf(i,sx,sy,h0,h1,h2,h3)
end

R.still=0
local thingSprite=ffi.new('int32_t[?][8]',D.MOST)
local thingCount=ffi.new('uint8_t[?]',D.MOST)
local lowSprite=ffi.new('int32_t[?]',D.MOST)
local isWall,isDoor=ffi.new('uint8_t[?]',D.MOST),ffi.new('uint8_t[?]',D.MOST)
local roofSprite=ffi.new('int32_t[32][16]')
local shadows,meadow={},{}
local baseShadow=ffi.new('uint8_t[?]',D.MOST)
function R.prepare()
  for i,t in ipairs(D.things) do
    local v=t.v or 1
    thingCount[i]=v
    baseShadow[i]=t.shadow or t.tall and 3 or (t.solid or t.name=='bush') and 2 or t.use=='pick' and 1 or 0
    -- A thing can use the picture of another one, such as a lamp that is out.
    local name=t.like or t.name
    for k=1,v do thingSprite[i][k-1]=assert(ids[v>1 and name..'_'..k or name],name) end
    if t.wall then lowSprite[i]=ids['low_'..D.walls[t.wall]] isWall[i]=1 isDoor[i]=t.door and 1 or 0 end
  end
  for s,name in ipairs(D.roofs) do for b=0,15 do roofSprite[s][b]=ids['roof_'..name..'_'..b] end end
  for name,q in pairs(D.decks) do
    local f=D.f[name]
    decks[f]=q.open and 2 or 1
    faces[f][0],faces[f][1]=ids['side_'..(q.face or '')..'_1'] or 0,ids['side_'..(q.face or '')..'_2'] or 0
    faces[f][2],faces[f][3]=ids['rail_'..(q.rail or '')..'_1'] or 0,ids['rail_'..(q.rail or '')..'_2'] or 0
  end
  for name,q in pairs(D.cliffs) do
    local r=rock[D.t[name]]
    r[0],r[1],r[2]=assert(ids['cliff_'..(q.face or name)],name),q.top*D.HEIGHT,q.least*D.HEIGHT
    for k=1,3 do r[2+k]=ids['lip_'..(q.lip or '')..'_'..k] or 0 end
  end
  for k=1,4 do
    shadows[k]=ids['shadow_'..k]
    meadow[k]=ids['meadow_'..k]
  end
  R.looks={}
  prepareMoves()
end
-- Record the shapes of a creature or a person at the first use.
local function record(name)
  local l=R.looks[name]
  if not l then
    local c=Cast[name]
    l=Models.measure(Models.look(c.model,c.o))
    R.looks[name]=l
  end
  return l
end
-- A row with other looks gives them in turn, so the members of a group are not all the same.
local turns={}
local people={}
-- Tell if the look of a person is ready.
function R.drawn(p) return people[p]~=nil end
-- Record the look of one person near x,y before the scene needs it. Return false when all of them are ready.
function R.company(x,y)
  for _,p in ipairs(World.places.people) do
    if people[p]==nil and math.abs(p.x-x)<56 and math.abs(p.y-y)<56 then R.look(p.look,p) return true end
  end
  return false
end
function R.look(name,person)
  -- A person of a town has clothes, hair and a face of his own.
  if person and person.role then
    local l=people[person]
    if l==nil then
      -- A pack can give one person a look of the cast by the name of the person.
      local own=Cast.persons and Cast.persons[person.name]
      local o=not own and Wardrobe.dress(person)
      l=own and record(own) or o and Models.measure(Models.look('human',o)) or false
      people[person]=l
    end
    if l then return l end
  end
  local others=Cast[name].others
  if others then
    local k=(turns[name] or 0)%(#others+1)
    turns[name]=k+1
    name=others[k] or name
  end
  return record(name)
end
-- The larger look of a champion. It shares the shapes of the normal one, so it is ready at once.
local grown={}
function R.grow(look,k)
  local t=grown[look]
  if not t then t={} grown[look]=t end
  if not t[k] then t[k]=Models.grow(look,k) end
  return t[k]
end
-- Record one more look before a figure needs it. Return false when all are ready.
local recorded=0
function R.record()
  if recorded>=#Cast then return false end
  recorded=recorded+1
  record(Cast[recorded].name)
  return true
end

local roofStyle={}
for i,r in ipairs(D.roofs) do roofStyle[r]=i end
local arch,ghostlamp,banner=D.things.arch.id,D.things.ghostlamp.id,D.things.banner.id
local stone,pillar,stall=D.things.wall_stone.id,D.things.pillar.id,D.things.stall.id
-- The walls and the roof of a building do not change. Its record keeps what each of its tiles needs.
local function survey(r)
  local kind=r.kind
  r.framed=r.wall=='timber' or r.wall=='stone' and kind~='smith' and kind~='heal'
  r.upstairs=kind=='inn' or kind=='bank' or kind=='hall' or kind=='goods' or kind=='mage'
  local wide=r.x1-r.x0+1
  local style=roofSprite[roofStyle[r.roof]]
  -- The field high of a building gives it a second floor. Its doors stay below, so a window or a wall stands above them.
  if r.high then r.above=thingSprite[(D.things['win_'..r.wall] or D.things['wall_'..r.wall]).id][0] end
  local wall=(r.high or r.framed and r.upstairs) and 2*D.WALL or D.WALL
  -- Homes, inns and smiths have a chimney near the top of the roof.
  local hearth=kind=='smith' or kind=='inn' or kind=='home' and r.roof~='adobe'
  local pitch=D.pitch[r.roof] or D.PITCH
  r.base=World.base(r.y0*W+r.x0)
  r.fringe=ids['fringe_'..r.roof..'_1'] and {ids['fringe_'..r.roof..'_1'],ids['fringe_'..r.roof..'_2']}
  r.flat=pitch==0
  -- The field tint of a building gives its roof another tone, such as {.9,1,.86}. No part is larger than 1.
  local tint=r.tint
  r.red,r.green,r.blue=tint and min(1,tint[1]) or 1,tint and min(1,tint[2]) or 1,tint and min(1,tint[3]) or 1
  local midX,midY=floor((r.x0+r.x1)/2),floor((r.y0+r.y1)/2)
  r.tiles=ffi.new('tk_roof[?]',wide*(r.y1-r.y0+1))
  for y=r.y0,r.y1 do for x=r.x0,r.x1 do
    local x0,y0,x1,y1=x-r.x0,y-r.y0,r.x1+1-x,r.y1+1-y
    local hn,he,hs,hw=min(x0,y0,x1,y1),min(x0+1,y0,x1-1,y1),min(x0+1,y0+1,x1-1,y1-1),min(x0,y0+1,x1,y1-1)
    local m=min(hn,he,hs,hw)
    local t=r.tiles[y0*wide+x0]
    t.id=style[(hn>m and 1 or 0)+(he>m and 2 or 0)+(hs>m and 4 or 0)+(hw>m and 8 or 0)]
    t.lift=wall+m*pitch
    t.tone=217+(x*29+y*7)%34
    t.smoke=hearth and x==midX and y==midY and (kind=='smith' and 92 or 196) or 0
  end end
end
local function facade(r,th,x,y,sx,sy)
  local front=y==r.y1
  local corner=(x==r.x1 or x==r.x0) and (front or y==r.y0)
  local door=isDoor[th]==1
  local span=front and x-r.x0 or y-r.y0
  local nearDoor=math.abs(x-r.dx)+math.abs(y-r.dy)==1
  local win=D.things[th].win and not nearDoor
  local timber=corner or span%5==0 and not nearDoor
  local light=233+(7*x+19*y)%23
  local hall=r.kind=='hall'
  if front or x==r.x1 then sprite(shadows[3],sx,sy+3,30,19,20,145) end
  local id=door and ids.entry or win and ids.pane or timber and ids.brace or ids.plaster
  sprite(id,sx,sy,light,light,light,255)
  if r.upstairs then
    local brace=span%4<2 and ids.upperbrace or ids.uppercross
    id=(door or win) and ids.upperpane or (timber or nearDoor) and brace or ids.upper
    sprite(id,sx,sy-D.WALL,light,light,light,255)
  end
  -- These details sit against the walls and leave the door clear.
  if door then
    sprite(ids.steps,sx+(front and -8 or 8),sy+4,246,242,240,255,not front)
  elseif front and x==(hall and r.dx+2 or r.x1-1) then
    sprite(ids.casks,sx-10,sy+7,236,232,226,255)
  elseif x==r.x1 and y==r.y1-1 then sprite(ids.timberpile,sx+8,sy+6,222,217,204,255)
  elseif front and x==r.x0+1 and (r.kind=='inn' or r.kind=='goods') then sprite(ids.tavern,sx-5,sy-3,248,248,248,255)
  elseif front and hall and x==r.dx-2 then sprite(ids.tavern,sx-9,sy,255,255,255,255)
  elseif front and hall and x==r.dx-4 then sprite(cloth[2][floor(now*6+x)%6],sx-10,sy+3,255,255,255,255)
  elseif corner or not win and not nearDoor and span%3==0 then
    sprite(ids.vine,sx-1,sy+6,238,245,224,255,not front)
    sprite(meadow[span%3+1],sx,sy+9,225,222,183,255,front)
  end
end
local function variation(x,y) return (x*73+y*173+x*y*13)%997 end
-- A building with the field skin has a picture of its own, which a pack draws while the building is closed. The picture does not cover
-- the corners of its tiles. So the natural ground of the whole house comes before its first tile, and no later ground cuts the picture.
local function bed(r,b,ox,oy,frame)
  if r.turn==R.turn then return end
  r.turn=R.turn
  local terrain,height,build,shade=World.terrain,World.height,World.build,World.shade
  local HU=D.HEIGHT
  for y=r.y0,r.y1 do for x=r.x0,r.x1 do
    local i=y*W+x
    if build[i]==b then
      tile(terrainSprite[terrain[i]*64+frame*16+y%4*4+x%4],(x-y)*16+ox,(x+y)*8+oy,height[i]*HU,height[i+1]*HU,height[i+W+1]*HU,height[i+W]*HU,shade[i],shade[i+1],shade[i+W+1],shade[i+W],255,255,255,255)
    end
  end end
end
R.turn=0
-- A longer branch keeps the rear lantern clear of the arch. Its foot stays on the same tile.
local function lampOffset(i)
  if i%W<W-3 and i<(H-3)*W and World.thing[i+3*W+3]==arch then return -29 end
  return 6
end
-- The persons that a tree must not hide: the hero, his pets, his foes and his target. R.lag writes them in each frame, in the order of the
-- scene. So a tree reads a few numbers and not each entry of the scene.
local coversFigure do
local FOLK=1024
local folk,folkAt,folkCount=ffi.new('struct { float x,y,half,depth; } [?]',FOLK),ffi.new('int32_t[?]',FOLK),0
function R.note(e,j,hero)
  if not e then folkCount=0 return end
  local kind=(e==hero or e.pet or e.side=='foe' or e.side=='hunter') and 1 or e.ring and (e.npc and e.npc.role=='goods' and -1 or 1)
  if not kind or folkCount>=FOLK then return end
  local q=folk[folkCount]
  q.x,q.y,q.depth=(e.x-e.y)*16,(e.x+e.y)*8-(e.z or 0)-(e.lift or 0)-12,e.depth
  -- A large body also shows at the side of a trunk.
  q.half=3+(e.broad or 0)*16
  -- A stall does not become thin for the person who sells there. Such a person has a negative number.
  folkAt[folkCount]=j*kind
  folkCount=folkCount+1
end
-- Check only figures already drawn and close enough to be under the canopy.
function coversFigure(cursor,sx,sy,s,ox,oy,flip,shop)
  local edge=sx-(flip and s.w-s.ox or s.ox)-ox
  local top,low,far=sy-s.oy-6-oy,sy+3-oy,(sy-oy)/8-13
  for k=folkCount-1,0,-1 do
    local at=folkAt[k]
    if math.abs(at)<cursor then
      local q=folk[k]
      if q.depth<far then break end
      if (at>0 or not shop) and q.x>edge-q.half and q.x<edge+s.w+q.half and q.y>top and q.y<low then return true end
    end
  end
  return false
end
end
-- Dark water. R.dark={x=,y=,r=,k=,t=} makes the sea around a place darker: r is the radius in tiles, k goes from 0 to 1, and t is the time. The edge moves a little.
local function dim(q,light,x,y)
  local dx,dy=x-q.x,y-q.y
  local d=dx*dx+dy*dy
  local r=q.r*(1+.09*sin(x*.9+y*.4+q.t*1.3))
  if d>=r*r then return light end
  local u=1-d^.5/r
  return light*(1-q.k*min(1,u*2.4))
end
-- The ground ---------------------------------------------------------------------------
-- Almost all of the ground stays the same from picture to picture. So a strip keeps the finished quads of one diagonal of tiles, at the
-- place that they have for a camera at zero, and each picture only moves them. Water, lava, decks and the tiles of a building move or change
-- with the hero, so soil draws them again each time.
local under,inside,frame=false,0,0
local ox,oy,vw,vh=0,0,0,0
local paint,dark,wave,sea
local dx0,dy0,dk,din,dout=0,0,1,0,0
local minX,minY,maxX,maxY=0,0,0,0
local still=false                 -- soil fills a strip now, so the grass that the wind moves waits.
local grass,forest,water,murk,lava=D.t.grass,D.t.forest,D.t.water,D.t.murk,D.t.lava
local lavaFloor,waterFloor=D.f.lavapool,D.f.waterpool
-- Draw the ground of the tile d on the diagonal s. The work has three steps, and each one is a call at the end of the step before it. So the
-- compiler of a device does not hold the values of all three at the same time. With too many of them, it gives up.
local soil do
local function cover(i,k,x,y,sx,sy,h0,h1,h2,h3)
  local f=World.floor[i]
  if decks[f]>0 then plank(i,k,sx,sy,paint,x,y)
  elseif paint then local lift=D.lift[f] paint(x,y,sx,sy,h0+lift,h1+lift,h2+lift,h3+lift) end
end
-- Draw the ground that comes after the kind last over the tile. It fades out to the corners of another kind. Return the kind, or 99.
local function layer(last,k,sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,t0,t1,t2,t3)
  local nxt=99
  if t0>last and t0<nxt then nxt=t0 end if t1>last and t1<nxt then nxt=t1 end
  if t2>last and t2<nxt then nxt=t2 end if t3>last and t3<nxt then nxt=t3 end
  if nxt<99 then tile(terrainSprite[nxt*64+frame*16+k],sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,t0==nxt and 255 or 0,t1==nxt and 255 or 0,t2==nxt and 255 or 0,t3==nxt and 255 or 0) end
  return nxt
end
local function blend(i,k,x,y,sx,sy,h0,h1,h2,h3)
  local terrain,shade=World.terrain,World.shade
  local t0=terrain[i]
  local t1,t2,t3=terrain[i+1],terrain[i+W+1],terrain[i+W]
  local a0,a1,a2,a3=shade[i],shade[i+1],shade[i+W+1],shade[i+W]
  local odd=max(h0,h1,h2,h3)-min(h0,h1,h2,h3)>10 and cliff(i,x,y,sx,sy,h0,h1,h2,h3)
  local from=n
  if odd==1 then t1=t0 elseif odd==3 then t3=t0 end
  if dark and t0==water then
    local e=(x-dx0)*(x-dx0)+(y-dy0)*(y-dy0)
    if e<din then a0,a1,a2,a3=a0*dk,a1*dk,a2*dk,a3*dk
    elseif e<dout then a0,a1,a2,a3=dim(dark,a0,x,y),dim(dark,a1,x+1,y),dim(dark,a2,x+1,y+1),dim(dark,a3,x,y+1) end
  end
  local base=min(t0,t1,t2,t3)
  if base==0 then base=t0 end
  if odd==0 then base,t0,t1,t2,t3=0,0,0,0,0
  else tile(terrainSprite[base*64+frame*16+k],sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,255,255,255,255) end
  if t0~=base or t1~=base or t2~=base or t3~=base then
    -- A steep tile gets the low surf of weld in place of this foam.
    if base<=murk and not odd then
      local c,l,m,calm=floor(wave*255),255,236,R.still
      -- Still water has a weak rim. R.still is a number from 0 to 1 for the place of the hero.
      if base==murk and calm>0 then c,l,m=floor(c*(1-calm)),floor(255-150*calm),floor(236-104*calm) end
      tile(ids.snow_0,sx,sy,h0,h1,h2,h3,m,m,m,m,t0~=base and l or c,t1~=base and l or c,t2~=base and l or c,t3~=base and l or c)
    end
    local last=layer(base,k,sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,t0,t1,t2,t3)
    if last<99 then last=layer(last,k,sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,t0,t1,t2,t3) end
    if last<99 then layer(last,k,sx,sy,h0,h1,h2,h3,a0,a1,a2,a3,t0,t1,t2,t3) end
  elseif base==grass or base==forest then
    local seed=variation(x,y)
    if seed<114 and not still then
      local tone=floor((a0+a2)*.5)
      sprite(meadow[seed%4+1],sx+seed%9-4,sy+8-(h0+h2)*.5,tone,tone,tone,255,seed%5<2)
      lean(gust(x,y)*.7)
    end
  end
  if odd and odd>0 then weld(from,odd,i,x,y,sx,sy,h0,h1,h2,h3) end
  return cover(i,k,x,y,sx,sy,h0,h1,h2,h3)
end
function soil(s,d)
  local terrain,height,floors,build,shade=World.terrain,World.height,World.floor,World.build,World.shade
  local HU,lifts=D.HEIGHT,D.lift
  local buildings,rim=World.places.buildings,ids.poolrim
  local x,y=(s+d)/2,(s-d)/2
  if x>=minX and y>=minY and x<=maxX and y<=maxY then
    local i=y*W+x
    local f=floors[i]
    local t0=terrain[i]
    local h0,h2=height[i]*HU,height[i+W+1]*HU
    -- The near side of a gorge turns its rock away from the viewer.
    if (t0>0 or f>0) and (h0>0 or h2==0) then
      local h1,h3=height[i+1]*HU,height[i+W]*HU
      local sx,sy=d*16+ox,s*8+oy
      local b=build[i]
      if b>0 and b~=inside and buildings[b].skin then bed(buildings[b],b,ox,oy,frame) end
      local deck=decks[f]
      if (still or sy-max(h0,h1,h2,h3,deck>0 and World.deck[i]*HU+8 or 0)<vh and sy+16-min(h0,h1,h2,h3)>0) and (b==0 or b==inside) then
        local k=y%4*4+x%4
        if deck==1 then
        elseif f>0 and deck==0 then
          local lift=lifts[f]
          if f==lavaFloor or f==waterFloor then
            -- The surface of a pool lies 4 pixels below the floor, so its stone edge shows at the two far sides.
            local hot=f==lavaFloor
            local a0,a1,a2,a3=shade[i],shade[i+1],shade[i+W+1],shade[i+W]
            if hot then a0,a1,a2,a3=255,255,255,255 end
            tile(terrainSprite[(hot and lava or water)*64+frame*16+k],sx,sy+4,h0,h1,h2,h3,a0,a1,a2,a3,255,255,255,255)
            for side=1,2 do
              local q=floors[side==1 and i-1 or i-W]
              if q~=f then
                local c=(lifts[q]>0 and 96 or 230)*(side==1 and .74 or 1)
                sprite(rim,sx,sy-h0,c,hot and c*.62 or c,hot and c*.45 or c,255,side==1)
              end
            end
          else
            -- A deck lies above its ground, so a gap opens at its near sides. The dark side of the planks fills it.
            if lift>0 and (lifts[floors[i+1]]<lift or lifts[floors[i+W]]<lift) then tile(floorSprite[f*16+k],sx,sy,h0,h1,h2,h3,96,96,96,96,255,255,255,255) end
            tile(floorSprite[f*16+k],sx,sy,h0+lift,h1+lift,h2+lift,h3+lift,shade[i],shade[i+1],shade[i+W+1],shade[i+W],255,255,255,255)
          end
        else
          return blend(i,k,x,y,sx,sy,h0,h1,h2,h3)
        end
        return cover(i,k,x,y,sx,sy,h0,h1,h2,h3)
      end
    end
  elseif not under then
    local sx,sy=d*16+ox,s*8+oy
    if sy-16<vh and sy>0 then tile(terrainSprite[sea+y%4*4+x%4],sx,sy,16,16,16,16,160,160,160,160,255,255,255,255) end
  end
end
end
-- The tiles whose ground is never the same for long: all that touches water or a moving ground.
local function restless(t) return t>0 and (t<=murk or moving[t]==1) end
-- Return 1 when the ground of a tile can stay in a strip, 2 when soil must draw it each time, and 0 when it shows nothing.
local function habit(x,y)
  if x<minX or y<minY or x>maxX or y>maxY then return under and 0 or 2 end
  local i=y*W+x
  local terrain,height=World.terrain,World.height
  local f=World.floor[i]
  if terrain[i]==0 and f==0 or height[i]==0 and height[i+W+1]~=0 then return 0 end
  if World.build[i]>0 or decks[f]>0 or f==lavaFloor or f==waterFloor then return 2 end
  if f==0 and (restless(terrain[i]) or restless(terrain[i+1]) or restless(terrain[i+W]) or restless(terrain[i+W+1])) then return 2 end
  return 1
end
local MOST=96                     -- The most tiles of a strip.
-- Find the calm tiles of a strip: tiles that never cover anything behind them. Then nobody sees when they are drawn, and all of them can be
-- drawn first. BEHIND is the number of diagonals to look back. The tests compare it with a look over the whole realm.
-- Each corner of the land has a height on the display. A corner is good when no land behind it is lower on the display. line holds the lowest
-- place of all land in the triangle behind each corner. It takes the larger one of the two corners behind it, row by row.
-- rough counts the diagonals since the last tile that moves, that is steep, or that belongs to a house. Such tiles paint outside of their diamond.
do
local BEHIND,CLEAR=8,3
local SIDE=BEHIND+6
local line,good,rough=ffi.new('float[?]',MOST*2+SIDE*2),ffi.new('uint8_t[?]',MOST*2+SIDE*2),ffi.new('uint8_t[?]',MOST*2+SIDE*2)
local calm=ffi.new('uint8_t[?]',MOST*2)
local function wild(x,y)
  if habit(x,y)~=1 then return true end
  local height,i=World.height,y*W+x
  local a,b,c,d=height[i],height[i+1],height[i+W],height[i+W+1]
  if (max(a,b,c,d)-min(a,b,c,d))*D.HEIGHT>10 then return true end
  -- A floor with a step covers the lower ground behind it.
  local lifts,floors=D.lift,World.floor
  local lift=lifts[floors[i]]
  return lift>0 and (lifts[floors[i-1]]~=lift or lifts[floors[i-W]]~=lift)
end
function R.calm(s,a,b)
  local height,HU=World.height,D.HEIGHT
  local from,size=a-SIDE,b-a+SIDE*2
  for k=0,size do line[k],rough[k]=-1e9,CLEAR end
  for t=s-BEHIND,s+2 do
    local wide=s+4-t
    for d=a-wide+(t+a-wide)%2,b+wide,2 do
      local k=d-from
      local x,y=(t+d)/2,(t-d)/2
      local low,ok=max(line[k-1],line[k+1]),1
      if x>=minX and y>=minY and x<=maxX+1 and y<=maxY+1 and x<W and y<H then
        local at=t*8-height[y*W+x]*HU
        if at<low then ok=0 else low=at end
      end
      line[k]=low
      if t<s then if t>=s-CLEAR then rough[k]=wild(x,y) and 0 or min(CLEAR,rough[k-1]+1,rough[k+1]+1) end
      elseif t==s then good[k]=ok==1 and min(rough[k-1],rough[k+1])>=CLEAR-1 and not wild(x,y) and 1 or 0
      elseif t==s+1 then good[k]=ok
      elseif d>=a and d<=b then calm[d-a]=good[k]==1 and good[k-1]==1 and good[k+1]==1 and ok==1 and 1 or 0 end
    end
  end
  return calm
end
end
local caches={{},{}}              -- One for the view and one for the visits of the title screen.
local function strip(s) return {s=s,n=0,flat=0,room=0,loose=0,tufts=0,items=0,from=0,to=-1,stamp=-1,era=-1,kind=ffi.new('uint8_t[?]',MOST*2),
  loosed=ffi.new('int32_t[?]',MOST),tuft=ffi.new('int32_t[?][6]',MOST),item=ffi.new('int32_t[?]',MOST),
  -- The quads of the things and walls that never move. A thing without quads here has none in this list, and stand draws it.
  wide=0,first=ffi.new('int32_t[?]',MOST+1),fixed=ffi.new('uint8_t[?]',MOST),house=ffi.new('int32_t[?]',MOST)} end
local stand
local nobody={lampPower=0}
-- Tell if the thing on the tile i and its part of a building always look the same from outside.
local function firm(i)
  local th,b=World.thing[i],World.build[i]
  if th>0 then
    local def=D.things[th]
    if isWall[th]~=1 and (def.tall or th==stall or th==banner or th==ghostlamp or moves[th]>0 or bends[th]>0) then return false end
  end
  if b>0 then
    local r=World.places.buildings[b]
    if r.skin then return true end
    if not r.tiles then survey(r) end
    if r.tiles[(floor(i/W)-r.y0)*(r.x1-r.x0+1)+i%W-r.x0].smoke>0 then return false end
    -- A flag moves at the front of a hall.
    if r.kind=='hall' and floor(i/W)==r.y1 and i%W==r.dx-4 then return false end
  end
  return true
end
-- Fill the strip q with the tiles between a and b. No quad of the picture is there yet.
local function fill(q,s,a,b)
  local thing,build,edge,terrain,height,shade,floors=World.thing,World.build,World.edge,World.terrain,World.height,World.shade,World.floor
  local HU=D.HEIGHT
  local x0,y0,wide,high,marks,gloom=ox,oy,vw,vh,paint,dark
  ox,oy,vh,paint,dark,still=0,0,1e9,nil,nil,true
  q.s,q.from,q.to,q.minX,q.minY,q.stamp,q.era=s,a,b,minX,minY,World.stamps[max(0,min(W+D.H,s))],World.era
  local loose,tufts,items=0,0,0
  local calm=R.calm(s,a,b)
  n=0
  -- The calm tiles come first. Their quads are the first q.flat ones.
  for pass=1,2 do
    for d=a+(s+a)%2,b,2 do
      local x,y=(s+d)/2,(s-d)/2
      if (calm[d-a]==1)==(pass==1) then
        local k=habit(x,y)
        q.kind[d-a]=k
        if k==1 then
          local from=n
          soil(s,d)
          local i=y*W+x
          -- The grass on open ground of one kind.
          local t=terrain[i]
          if floors[i]==0 and (t==grass or t==forest) and terrain[i+1]==t and terrain[i+W]==t and terrain[i+W+1]==t and n==from+1 then
            local seed=variation(x,y)
            if seed<114 then
              local v=q.tuft[tufts]
              tufts=tufts+1
              v[0],v[1],v[2],v[3],v[4],v[5]=d,seed,floor((shade[i]+shade[i+W+1])*.5),(height[i]+height[i+W+1])*HU,x,y
            end
          end
        elseif k==2 then q.loosed[loose]=d loose=loose+1 end
      end
      if pass==2 and x>=minX and y>=minY and x<=maxX and y<=maxY then
        local i=y*W+x
        if thing[i]>0 or build[i]>0 or edge[i]>0 then q.item[items]=d items=items+1 end
      end
    end
    if pass==1 then q.flat=n end
  end
  if n>q.room then q.room=n+24 q.data=ffi.new('float[?]',q.room*20) q.whole=ffi.cast('int32_t*',q.data) end
  if n>0 then ffi.copy(q.data,dots,n*80) end
  q.n,q.loose,q.tufts,q.items=n,loose,tufts,items
  n=0
  local room=inside
  inside=0
  for k=0,items-1 do
    local d=q.item[k]
    local i=(s-d)/2*W+(s+d)/2
    local yes=firm(i)
    q.first[k],q.fixed[k],q.house[k]=n,yes and 1 or 0,build[i]
    if yes then stand(nobody,1,s,d) end
  end
  q.first[items]=n
  if n>q.wide then q.wide=n+8 q.stuff=ffi.new('float[?]',q.wide*20) q.solid=ffi.cast('int32_t*',q.stuff) end
  if n>0 then ffi.copy(q.stuff,dots,n*80) end
  inside,n=room,0
  ox,oy,vh,paint,dark,still=x0,y0,high,marks,gloom,false
end
-- Bring the strips from s0 to s1 up to date for the tiles from d0 to d1.
-- Return true when the ground itself is another one. A strip that only gets more tiles does not count.
local function renew(cache,s0,s1,d0,d1)
  local era,stamps,last=World.era,World.stamps,W+D.H
  local other=false
  for s=s0,s1 do
    local q=cache[s%256]
    if not q then q=strip(s) cache[s%256]=q end
    local new=q.s~=s or q.era~=era or q.stamp~=stamps[max(0,min(last,s))] or q.minX~=minX or q.minY~=minY
    if new or q.from>d0 or q.to<d1 then
      other=other or new
      -- The ends differ from strip to strip, so a walk does not make all of them old in the same picture.
      fill(q,s,d0-2-s*5%9,d1+2+s*7%9)
    end
  end
  return other
end
local bed={n=0,x=0,y=0,w=0,h=0,turn=1,meshes={},spare=0}  -- The still ground. settle explains it.
R.bed=bed
-- Move quads of a strip into the view, from the quad a to the quad before b.
local function pour(from,whole,a,b)
  -- The place in the picture sheet and the colour move as whole numbers.
  local to,into,spare=dots,cells,bed.spare
  local m=n
  for k=a*20,min(b,a+MAXQ-n)*20-20,20 do
    local y0,y1,y2,y3=from[k+1]+oy,from[k+6]+oy,from[k+11]+oy,from[k+16]+oy
    local right,left=from[k+5]+ox,from[k+15]+ox
    if max(y0,y1,y2,y3)>-spare and min(y0,y1,y2,y3)<vh+spare and right>-spare and left<vw+spare then
      local i=m*20
      m=m+1
      to[i],to[i+1]=from[k]+ox,y0
      into[i+2],into[i+3],into[i+4]=whole[k+2],whole[k+3],whole[k+4]
      to[i+5],to[i+6]=right,y1
      into[i+7],into[i+8],into[i+9]=whole[k+7],whole[k+8],whole[k+9]
      to[i+10],to[i+11]=from[k+10]+ox,y2
      into[i+12],into[i+13],into[i+14]=whole[k+12],whole[k+13],whole[k+14]
      to[i+15],to[i+16]=left,y3
      into[i+17],into[i+18],into[i+19]=whole[k+17],whole[k+18],whole[k+19]
    end
  end
  n=m
end
-- The calm ground goes to a mesh that stays on the graphics chip. It has room for EDGE more pixels at each side, so it is good until the camera
-- leaves this room or the land changes. A frame then sends only what moves, what stands and what is steep.
do
local EDGE=48
-- Send the first count quads of the stream to the next mesh. The graphics chip can still read the last one.
function R.settle(count)
  bed.turn=bed.turn%#bed.meshes+1
  local mesh=bed.meshes[bed.turn]
  if count<1 or not mesh then return end
  mesh:setVertices(data,1,count*4)
  mesh:setDrawRange(1,count*6)
end
function bed.lay(cache,s0,s1,d0,d1)
  local other=renew(cache,s0,s1,d0,d1)
  if not other and bed.w==vw and bed.h==vh and math.abs(ox-bed.x)<=EDGE and math.abs(oy-bed.y)<=EDGE then return end
  s0,s1=s0-EDGE/8,s1+EDGE/8
  renew(cache,s0,s1,d0-EDGE/16,d1+EDGE/16)
  n,bed.spare=0,EDGE
  for s=s0,s1 do local q=cache[s%256] if q.flat>0 then pour(q.data,q.whole,0,q.flat) end end
  bed.n,bed.x,bed.y,bed.w,bed.h=n,ox,oy,vw,vh
  R.settle(n)
  n,bed.spare=0,0
end
end
-- The grass moves with the wind.
local function sway(q)
  for k=0,q.tufts-1 do
    local v=q.tuft[k]
    local seed,tone=v[1],v[2]
    local sx,sy=v[0]*16+ox,q.s*8+oy+8-v[3]*.5
    if sx>-40 and sx<vw+40 and sy>-8 and sy<vh+40 then
      sprite(meadow[seed%4+1],sx+seed%9-4,sy,tone,tone,tone,255,seed%5<2)
      lean(gust(v[4],v[5])*.7)
    end
  end
end
-- The marks on the ground of a strip. soil draws the marks of its own tiles.
local function stain(q,d0,d1)
  local height,lifts,floors=World.height,D.lift,World.floor
  local HU,s=D.HEIGHT,q.s
  for d=d0+(s+d0)%2,d1,2 do
    local x,y=(s+d)/2,(s-d)/2
    if grid[y%GRID*GRID+x%GRID]>0 and q.kind[d-q.from]==1 then
      local i=y*W+x
      local lift=lifts[floors[i]]
      paint(x,y,d*16+ox,s*8+oy,height[i]*HU+lift,height[i+1]*HU+lift,height[i+W+1]*HU+lift,height[i+W]*HU+lift)
    end
  end
end
-- Draw the thing and the part of a building on the tile d of the diagonal o. cursor is the first figure in front of them.
function stand(scene,cursor,o,d)
  local terrain,floors,thing,build,edge=World.terrain,World.floor,World.thing,World.build,World.edge
  local buildings=World.places.buildings
  local x,y=(o+d)/2,(o-d)/2
  local i=y*W+x
  local th,b,rim=thing[i],build[i],edge[i]
  if rim>0 then sides(i,d*16+ox,o*8+oy,rim) end
  if (th>0 or b>0) and (b==0 or b==inside or not buildings[b].skin) then
    local z=World.base(i)
    if b>0 then
      local r=buildings[b]
      if not r.tiles then survey(r) end
      z=r.base
    end
    local sx,sy=d*16+ox,o*8+oy+8-z
    -- The smoke of a chimney is higher than each thing.
    if still or sy>-8 and sy<vh+(b>0 and 155 or 110) then
      local closed=b>0 and b~=inside
      if th>0 and (not closed or isWall[th]==1) then
        if isWall[th]==1 then
          local many=thingCount[th]
          local id=thingSprite[th][many>1 and variation(x,y)%many or 0]
          local open=under or b==inside and b>0
          if closed and buildings[b].framed then
            facade(buildings[b],th,x,y,sx,sy)
            id=0
          elseif th==stone and not open then
            local k=variation(x,y)%7
            if b==0 and (thing[i+W]==pillar or thing[i+1]==pillar or (x+y)%11==0) then id=ids.ivy_3
            elseif k<3 then id=k==0 and ids.ivy_1 or ids.ivy_2 end
            if b==0 then sprite(shadows[3],sx,sy+3,26,17,21,139) end
          end
          if open then
            -- A wall with floor behind it hides that floor, so it stays low. A cave can have natural ground in place of a floor.
            local p,q,r=i-1,i-W,i-W-1
            local ground=under and terrain or floors
            if ground[p]>0 and isWall[thing[p]]==0 or ground[q]>0 and isWall[thing[q]]==0 or ground[r]>0 and isWall[thing[r]]==0 then id=lowSprite[th] end
            if isDoor[th]==1 then id=0 end
          end
          if id>0 then
            local value=222+(x*7+y*19)%30
            sprite(id,sx,sy,value,value,value,255)
            if closed and buildings[b].high then sprite(isDoor[th]==1 and buildings[b].above or id,sx,sy-D.WALL,value,value,value,255) end
            if closed and th==stone then
              local r=buildings[b]
              if y==r.y1 and x==r.x0+1 then sprite(ids.timberpile,sx-8,sy+6,222,217,204,255,true) end
            end
          end
        else
          local v=thingCount[th]
          local seed=variation(x,y)
          local id=thingSprite[th][v>1 and floor(seed/3)%v or 0]
          local tree=D.things[th].tall
          local flip=tree and seed%7<3
          local dx=th==ghostlamp and lampOffset(i)
          if dx and dx<0 then id=ids.archlamp end
          -- The shadow of a tree fades with its crown, so it does not darken a mark.
          local size,veil=baseShadow[th],tree and paint and Marks.veil(x,y,S[id].oy) or 255
          if size>0 and veil>60 then sprite(shadows[size],sx,sy,16,10,23,145*veil/255) end
          local a=veil
          if (tree or th==stall) and scene.hero and coversFigure(cursor,sx,sy,S[id],ox,oy,flip,th==stall) then a=min(64,veil) end
          local value=tree and 221+seed%35 or 242
          if th==arch then
            sx,sy=sx+10,sy-12
            for side=-1,1,2 do
              local x,y=sx+side*21,sy+side*7-2
              sprite(shadows[2],x,y,26,12,18,194)
              sprite(meadow[3],x-5,y+2,211,205,128,255,side<0)
            end
          end
          local move,bend=moves[th],bends[th]
          if th==banner then id=cloth[floor(seed/3)%v+1][floor(now*6+seed)%6] end
          sprite(id,sx,sy,value,value,value,a,flip)
          if bend>0 and not under then lean(gust(x,y)*bend) end
          if tree and a<255 then R.foot(sy,255) end
          if move>0 then stir(move,sx+(dx or 0),sy,seed,scene.lampPower) end
        end
      end
      if closed then
        local r=buildings[b]
        local t=r.tiles[(y-r.y0)*(r.x1-r.x0+1)+x-r.x0]
        local top=sy-t.lift
        sprite(t.id,sx,top,t.tone*r.red,t.tone*r.green,t.tone*r.blue,255)
        if r.fringe then
          if y==r.y1 then sprite(r.fringe[2],sx-16,top,t.tone*r.red,t.tone*r.green,t.tone*r.blue,255) end
          if x==r.x1 then sprite(r.fringe[1],sx+16,top,(t.tone-30)*r.red,(t.tone-32)*r.green,(t.tone-22)*r.blue,255) end
          -- A flat roof shows its far sides too.
          if r.flat then
            if y==r.y0 then sprite(r.fringe[2],sx,top-8,t.tone,t.tone,t.tone,255) end
            if x==r.x0 then sprite(r.fringe[1],sx,top-8,t.tone-30,t.tone-32,t.tone-22,255) end
          end
        end
        if t.smoke>0 then
          sprite(ids.chimney,sx,top+2,235,235,235,255) smoke(sx,top-18,x*7+y*13,8,46,t.smoke,t.smoke==92 and 215 or 190)
        end
      end
    end
  end
end
-- Send the quads to the graphics chip in one draw. look is the shader. The length changes in steps, because the driver of a handheld reads the
-- list of corners again for each new length.
local STEP=128
local function pass(look,grey)
  local mesh=meshes[turn]
  turn=turn%#meshes+1
  local full=min(MAXQ,ceil((n+1)/STEP)*STEP)
  ffi.fill(dots+n*20,(full-n)*80)
  mesh:setVertices(data,1,full*4)
  mesh:setDrawRange(1,full*6)
  if look==R.marked then look:send('grey',grey) elseif grey>0 then look=ashen end
  g.setColor(1,1,1) g.setBlendMode('alpha','premultiplied')
  g.setShader(look)
  if bed.n>0 then g.draw(bed.meshes[bed.turn],ox-bed.x,oy-bed.y) end
  g.draw(mesh)
  g.setShader() g.setBlendMode('alpha')
end
-- Draw one frame. scene holds x, y, hero, list, count, time, ambient, inside and grey.
-- With dry set, only collect the quads. That lets the compiler meet a place before the player does.
function R.draw(scene,dry)
  vw,vh=R.w,R.h
  local camx,camy=scene.camx,scene.camy
  -- Snap the ground as a unit to the pixels of the display. Round each moving figure only after the camera transform.
  local viewX,viewY=vw/2-camx,vh/2-camy
  local q=R.density
  ox,oy=floor(viewX*q+.5)/q,floor(viewY*q+.5)/q
  R.gx,R.gy=ox,oy
  wind=scene.wind or .3
  if not dry then
    local way=max(0,min(.1,scene.time-now))*(20+60*wind)
    -- Sand flies faster than mist.
    drift,haze=drift+way,haze+way*(.35+1.25*(scene.sand or 0))
  end
  now=scene.time
  frame=floor(now*3)%4
  under=scene.y>=LAND
  inside=scene.inside or 0
  local list,count=scene.list,scene.count
  n,heat=0,false
  R.turn=R.turn+1
  local use
  paint,use=R.lay(scene)
  local held=R.held
  R.held=false
  Map.start(ox,oy,held)
  local d0,d1=floor((camx-vw/2)/16)-3,ceil((camx+vw/2)/16)+3
  local s0,s1=floor((camy-vh/2)/8)-3,ceil((camy+vh/2)/8)+(under and 18 or 22)
  local cursor=1
  local tiles=0
  wave=.3+.09*sin(scene.time*1.6)
  -- The hero sees one cave level at a time. Open sea surrounds the land.
  minX,minY,maxX,maxY=World.bounds(scene.x,scene.y)
  maxX,maxY=maxX-1,maxY-1
  sea=water*64+frame*16
  -- Most tiles lie in the middle of the dark water or outside of it, so only the tiles at its edge need the exact light.
  dark=R.dark
  if dark then dx0,dy0,dk,din,dout=dark.x-.5,dark.y-.5,1-dark.k,max(0,dark.r*.52-.8)^2,(dark.r*1.1+.8)^2 end
  local lag=R.lag(list,count,scene.hero)
  local cache=caches[dry and 2 or 1]
  -- The visits of the title screen send nothing, so they collect all quads.
  local whole=dry==true
  if whole then renew(cache,s0-lag,s1,d0,d1) else bed.lay(cache,s0-lag,s1,d0,d1) end
  for s=s0,s1+lag do
    -- Ground of this diagonal.
    if s<=s1 then
      local q=cache[s%256]
      local from=whole and 0 or q.flat
      if q.n>from then pour(q.data,q.whole,from,q.n) end
      for k=0,q.loose-1 do local d=q.loosed[k] if d>=d0 and d<=d1 then soil(s,d) end end
      if q.tufts>0 then sway(q) end
      if paint then stain(q,d0,d1) end
      tiles=tiles+q.n+q.loose
    end
    -- Things lag two diagonals behind, so the ground in front never cuts their feet. A large figure in the view needs more.
    local o=s-lag
    while cursor<=count and list[cursor].depth<o+1 do
      R.figure(list[cursor],viewX,viewY,scene.lampPower)
      cursor=cursor+1
    end
    local q=cache[o%256]
    for k=0,q.items-1 do
      local d=q.item[k]
      if d>=d0 and d<=d1 then
        local b=q.house[k]
        if q.fixed[k]==1 and (b==0 or b~=inside) then
          if q.first[k+1]>q.first[k] then pour(q.stuff,q.solid,q.first[k],q.first[k+1]) end
        else stand(scene,cursor,o,d) end
      end
    end
  end
  while cursor<=count do R.figure(list[cursor],viewX,viewY,scene.lampPower) cursor=cursor+1 end
  -- Draw the hero again with low alpha. The copy shows only where something covers the hero.
  if scene.hero then local s=scene.hero.shadow scene.hero.shadow=nil scene.hero.ghost=126 R.figure(scene.hero,viewX,viewY) scene.hero.ghost=nil scene.hero.shadow=s end
  for _,p in ipairs(scene.particles) do
    local sx,sy=floor(((p.x-p.y)*16+viewX)*q+.5)/q,floor(((p.x+p.y)*8+viewY-p.z)*q+.5)/q
    if sx>-8 and sy>-8 and sx<vw+8 and sy<vh+8 then
      if p.form>0 then shard(p,sx,sy) else sprite(ids.white,sx,sy,p.r,p.g,p.b,p.a,false,p.size/4) end
    end
  end
  if scene.weather and scene.weatherPower>0 then weather(scene,ox,oy) end
  if n+bed.n>0 and not dry then
    if not held then
      Map.draw(scene.time,scene.sheet,R.lit==2 and R.lightMap)
      local last=R.last
      last.on,last.x,last.y,last.lit=true,viewX,viewY,R.lit
    end
    pass(heat and R.marked or use,scene.grey or 0)
  end
  R.stats.quads,R.stats.tiles=whole and n or n+bed.n,tiles
  R.ox,R.oy=viewX,viewY
end
-- Return the number of diagonals that the things wait for the ground. A picture that goes far below its place needs more than two.
local held,till=2,0
function R.lag(list,count,hero)
  local need=2
  R.note()
  for i=1,count do
    local e=list[i]
    -- A ball of fire has no feet, and no tree must show it.
    if e.ball then goto next end
    R.note(e,i,hero)
    local low=0
    -- A picture of a pack tells how far it goes below its place, in pixels.
    if e.low then low=e.low
    elseif e.spread then low=e.spread*22.6
    else
      local c=e.look and e.figure and e.figure.cell
      if c and c.id then local s=S[c.id] low=(s.h-s.oy)*(e.scale or 1)-(e.lift or 0) end
    end
    if low>8 then need=max(need,ceil(low/8)+1) end
    ::next::
  end
  -- Keep the larger number for a moment, so that the order does not change to and fro.
  if need>=held or now>till or now<till-2 then held,till=need,now+1.5 end
  return held
end
-- The ground below a large body: a soft shadow and a ring for the target. It is an entry of its own in the scene,
-- because things that stand behind the middle of the body cover it.
local ARC=24                      -- The parts of a ring. The soft shadow has half of them, because nobody sees a corner in it.
local arc=ffi.new('float[?]',(ARC+1)*2)
for i=0,ARC do arc[i*2],arc[i*2+1]=cos(i*math.pi*2/ARC),sin(i*math.pi*2/ARC) end
-- Draw a band between two ellipses around a place. r1 and r2 are the outer and the inner radius in tiles, and a1 and a2 their alpha.
-- thick is the width of a ring in pixels, which replaces r2. Each corner takes the height of the land below it.
local function band(e,ox,oy,r1,r2,thick,r,gg,b,a1,a2,first,last)
  local s=S[ids.white]
  local u,v=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  local x,y,z=e.x,e.y,e.z or 0
  local w1,h1=r1*22.63,r1*11.31
  local w2,h2=r2*22.63,r2*11.31
  if thick then w2,h2=w1-thick,h1-thick*.75 end
  local cx,cy=(x-y)*16+ox,(x+y)*8+oy
  local ax,ay,bx,by
  for i=first or 0,last or ARC do
    if n>=MAXQ then return end
    local c,q=arc[i*2],arc[i*2+1]
    local px,py=w1*c,h1*q
    local up=max(z-12,min(z+12,World.z(x+px/32+py/16,y+py/16-px/32)))
    local dx,dy=cx+px,cy+py-up
    px,py=w2*c,h2*q
    if r2==0 then up=z elseif not thick then up=max(z-12,min(z+12,World.z(x+px/32+py/16,y+py/16-px/32))) end
    local ex,ey=cx+px,cy+py-up
    if ax then
      local i,j=n*20,n*80
      n=n+1
      dots[i],dots[i+1],dots[i+2],dots[i+3]=ax,ay,u,v
      dots[i+5],dots[i+6],dots[i+7],dots[i+8]=dx,dy,u,v
      dots[i+10],dots[i+11],dots[i+12],dots[i+13]=ex,ey,u,v
      dots[i+15],dots[i+16],dots[i+17],dots[i+18]=bx,by,u,v
      tints[j+16],tints[j+17],tints[j+18],tints[j+19]=r,gg,b,a1
      tints[j+36],tints[j+37],tints[j+38],tints[j+39]=r,gg,b,a1
      tints[j+56],tints[j+57],tints[j+58],tints[j+59]=r,gg,b,a2
      tints[j+76],tints[j+77],tints[j+78],tints[j+79]=r,gg,b,a2
    end
    ax,ay,bx,by=dx,dy,ex,ey
  end
end
-- The soft shadow of a large body: three rings around its middle, which get weaker to the outside. Two rings share the points between them.
local shade do
local OUTER=1.08
local parts,tones=ffi.new('float[4]',0,.42,.76,OUTER),ffi.new('float[4]',178,172,104,0)
local old,new=ffi.new('float[8]'),ffi.new('float[8]')
function shade(e,ox,oy,r,a)
  if n+ARC*3>=MAXQ then return end
  local s=S[ids.white]
  local u,v=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  local x,y,z=e.x,e.y,e.z or 0
  local cx,cy=(x-y)*16+ox,(x+y)*8+oy
  -- The outer ring takes the height of the land. The land from there to the middle is nearly even, so the other rings follow.
  for i=0,ARC,2 do
    local c,q=arc[i*2]*r*22.63,arc[i*2+1]*r*11.31
    local rise=max(-12,min(12,World.z(x+(c/32+q/16)*OUTER,y+(q/16-c/32)*OUTER)-z))/OUTER
    for j=0,3 do
      local k=parts[j]
      new[j*2],new[j*2+1]=cx+k*c,cy+k*(q-rise)-z
    end
    if i>0 then for j=0,2 do
      local k,l=n*20,n*80
      local inner,outer=tones[j]*a,tones[j+1]*a
      n=n+1
      dots[k],dots[k+1],dots[k+2],dots[k+3]=old[j*2+2],old[j*2+3],u,v
      dots[k+5],dots[k+6],dots[k+7],dots[k+8]=new[j*2+2],new[j*2+3],u,v
      dots[k+10],dots[k+11],dots[k+12],dots[k+13]=new[j*2],new[j*2+1],u,v
      dots[k+15],dots[k+16],dots[k+17],dots[k+18]=old[j*2],old[j*2+1],u,v
      tints[l+16],tints[l+17],tints[l+18],tints[l+19]=14,8,22,outer
      tints[l+36],tints[l+37],tints[l+38],tints[l+39]=14,8,22,outer
      tints[l+56],tints[l+57],tints[l+58],tints[l+59]=14,8,22,inner
      tints[l+76],tints[l+77],tints[l+78],tints[l+79]=14,8,22,inner
    end end
    old,new=new,old
  end
end
end
-- Return how far the picture of a figure is away from its place on the ground, in pixels, and how much of the body is in the ground.
-- models.lua gives the way of the pose. A blow and a push move the picture too.
local function stray(e,push)
  local a=e.look and e.figure
  if not a then return 0,0,0 end
  local p=a.pose
  local x,y=p.wayx or 0,p.wayy or 0
  if e.def and a.wind+a.hit+a.follow>0 then
    local lean=3*a.hit+1.5*a.follow-2*a.wind
    x,y=x+(e.fx-e.fy)*lean,y+(e.fx+e.fy)*lean*.5
  end
  if push and (e.flash or 0)>0 and e.pushX then local back=(e.flash/motion.flash)^3 x,y=x+e.pushX*back,y+e.pushY*back end
  return x,y,p.under or 0
end
-- e.r is the radius of the ring and e.spread the radius of the shadow. The shadow of a body in the air is weaker.
-- With e.of, the shadow and the rings follow the body of this figure. They fade while it goes into the ground.
local function ground(e,ox,oy)
  local a,show=(e.alpha or 255)/255*(1-min(.6,(e.lift or 0)/220)),1
  if e.of then
    local x,y,under=stray(e.of,true)
    e.x,e.y=e.of.x+x/32+y/16,e.of.y+y/16-x/32
    a,show=a*(1-under),1-.7*under
  end
  shade(e,ox,oy,e.spread,a)
  if e.metal then R.crown(e,ox,oy,e.r+.14,show) end
  if e.ring then band(e,ox,oy,e.r,1,1.9,e.ring[1],e.ring[2],e.ring[3],235*show,235*show) end
end
-- The place of a point of a ring on the screen. r is its distance in tiles and a its angle. It follows the ground.
local function spot(e,ox,oy,r,a)
  local px,py,z=cos(a)*r*22.63,sin(a)*r*11.31,e.z or 0
  local up=max(z-12,min(z+12,World.z(e.x+px/32+py/16,e.y+py/16-px/32)))
  return (e.x-e.y)*16+ox+px,(e.x+e.y)*8+oy+py-up
end
-- Eight points around a ring. They turn slowly. wide is half the foot of a point and far its length, in tiles.
local function points(e,ox,oy,r,wide,far,red,green,blue,alpha)
  local s=S[ids.white]
  local u,v=(s.u0+s.u1)*.5,(s.v0+s.v1)*.5
  for i=0,7 do
    if n>=MAXQ then return end
    local a=now*.35+i*math.pi/4
    local ax,ay=spot(e,ox,oy,r-.02,a-wide/r)
    local bx,by=spot(e,ox,oy,r-.02,a+wide/r)
    local tx,ty=spot(e,ox,oy,r+(i%2==0 and far or far*.53),a)
    put(n,0,ax,ay,u,v,red,green,blue,alpha)
    put(n,1,tx,ty,u,v,red,green,blue,alpha)
    put(n,2,tx,ty,u,v,red,green,blue,alpha)
    put(n,3,bx,by,u,v,red,green,blue,alpha)
    n=n+1
  end
end
-- The ring of a champion in silver or gold: a deep tone inside, a thin line and eight points.
-- e.heat rises from 0 to 1 while the champion prepares its deed. The ring gets brighter and its points grow.
-- show is the strength of the ring, from 0 to 1.
function R.crown(e,ox,oy,r,show)
  local c,hot=e.metal,e.heat or 0
  local red,green,blue=c[1]+(255-c[1])*.6*hot,c[2]+(255-c[2])*.6*hot,c[3]+(255-c[3])*.6*hot
  local deep=c.deep
  band(e,ox,oy,r,r*(.4-.25*hot),nil,deep[1]+(c[1]-deep[1])*hot,deep[2]+(c[2]-deep[2])*hot,deep[3]+(c[3]-deep[3])*hot,(150+80*hot)*show,0)
  -- A dark edge keeps the ring clear on snow and sand.
  points(e,ox,oy,r,.18,.46+.34*hot,30,22,38,190*show)
  band(e,ox,oy,r+.05,1,3.8+1.2*hot,30,22,38,190*show,190*show)
  band(e,ox,oy,r,1,1.6+1.2*hot,red,green,blue,250*show,250*show)
  points(e,ox,oy,r,.1,.3+.3*hot,red,green,blue,250*show)
end
-- A tree on its way to the ground. a and b give the place of its tip when it lies. It uses the same picture as the tree on the map.
local function topple(e,ox,oy)
  if n>=MAXQ then return end
  local th,x,y=e.thing,floor(e.x),floor(e.y)
  local seed=variation(x,y)
  local v=thingCount[th]
  local s=S[thingSprite[th][v>1 and floor(seed/3)%v or 0]]
  local u=min(1,e.t/e.time)
  -- It leans slowly at first, falls fast and jumps once from the ground.
  local angle=1.5*u*u*u
  if e.t>e.time then angle=1.5-.09*sin(min(1,(e.t-e.time)/.22)*math.pi) end
  local up,side=cos(angle),sin(angle)
  local ux,uy=side*e.a,-up+side*e.b
  local l=math.sqrt(ux*ux+uy*uy)
  local rx,ry=-uy/l,ux/l
  local px,py=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
  local u0,u1,left=s.u0,s.u1,s.ox
  if seed%7<3 then u0,u1,left=u1,u0,s.w-s.ox end
  local tone,alpha=221+seed%35,floor(255*max(0,min(1,(e.life-e.t)/.7)))
  for i=0,3 do
    local across,high=(i==1 or i==2) and s.w-left or -left,i<2 and s.oy or s.oy-s.h
    put(n,i,px+rx*across+ux*high,py+ry*across+uy*high,(i==1 or i==2) and u1 or u0,i<2 and s.v0 or s.v1,tone,tone,tone,alpha)
  end
  n=n+1
end
-- A tall body between the hero and the viewer gets thin, so that the player still sees his hero and the marks at his feet.
local TALL,THIN=50,.72          -- The height of such a body in pixels, and what is left of it from 0 to 1.
-- Return true when the body of m covers the hero h. The wings do not count.
function R.covers(h,m)
  local look=m.look
  if type(look)~='table' or not look.tall or look.tall<TALL or m.x+m.y<h.x+h.y+.15 then return false end
  -- The feet of m on the screen, from the feet of the hero.
  local x,y=((m.x-m.y)-(h.x-h.y))*16,((m.x+m.y)-(h.x+h.y))*8-(m.z or 0)+(h.z or 0)-(m.lift or 0)
  return math.abs(x)<min(30,(look.wide or 0)*.6)+4 and y>-26 and y-look.tall<-10
end
-- Set thin of each creature, the part of its body that shows, or nil for a full one. It changes in a quarter of a second.
function R.thin(h,mobs,dt)
  for i=1,#mobs do
    local m=mobs[i]
    local now,want=m.thin or 1,R.covers(h,m) and THIN or 1
    if now~=want then
      now=now>want and max(want,now-dt*1.6) or min(want,now+dt*1.6)
      m.thin=now<1 and now or nil
    end
  end
end
-- Draw one figure, item or effect from its record. A record with the function paint draws itself.
local function ball(e)
  local q,s,k,sh=R.density,S[e.sprite],e.scale,e.shadow
  local x,y=floor((e.x-e.y)*16*q+.5)/q+R.gx,floor(((e.x+e.y)*8-e.z)*q+.5)/q+R.gy
  local up=y+floor(-e.lift*q+.5)/q
  local w,h=s.w*k,s.h*k
  if x+w<0 or x-w>R.w or y+h<0 or up-h>R.h then return end
  if sh then sprite(shadows[sh],x,y,14,8,22,floor(178*e.alpha/255)) end
  local t=e.tint
  sprite(e.sprite,x,up,t[1],t[2],t[3],e.alpha,nil,k)
end
function R.figure(e,ox,oy,light)
  if e.ball then return ball(e) end
  if e.spread then return ground(e,R.gx,R.gy) end
  if e.topple then return topple(e,R.gx,R.gy) end
  if e.paint then return e.paint(e,ox,oy,light) end
  local sx,sy=(e.x-e.y)*16,(e.x+e.y)*8-(e.z or 0)
  local a=e.look and e.figure
  local q=R.density
  -- What stands still moves with the ground.
  if not e.hero and (not a or a.v<1) then sx,sy=floor(sx*q+.5)/q+R.gx,floor(sy*q+.5)/q+R.gy else sx,sy=sx+ox,sy+oy end
  local id=e.sprite
  if a then id=a.cell and a.cell.id end
  -- A flier that dies drops to the ground.
  local lift=e.drop and e.drop*(1-a.fall) or e.lift or 0
  -- Leave out only a figure that shows no pixel. The rest of an entry, such as the bar and the shadow, stays close to its picture.
  local side,top,low=70,60,40
  if id then
    local s,k=S[id],e.scale or 1
    side,top,low=max(side,max(s.ox,s.w-s.ox)*k+12),max(top,s.oy*k+lift+24),max(low,(s.h-s.oy)*k-lift+12)
  end
  if sx<-side or sx>R.w+side or sy<-low or sy>R.h+top then return end
  local act=a and a.wind+a.hit+a.follow>0
  if act and (e.lunge or 0)>0 then
    -- The hero steps into the reach of the weapon.
    local step=(a.hit+.65*a.follow)*e.lunge/math.sqrt(2)
    sx,sy=sx+(e.fx-e.fy)*step,sy+(e.fx+e.fy)*step*.5
  end
  if (e.flash or 0)>0 and e.pushX then
    local back=(e.flash/motion.flash)^3
    sx,sy=sx+e.pushX*back,sy+e.pushY*back
  end
  sx,sy=floor(sx*q+.5)/q,floor(sy*q+.5)/q
  local alpha=e.ghost or e.alpha or 255
  if e.thin and not e.ghost then alpha=floor(alpha*e.thin) end
  if light and light>0 and e.hero and not e.body and not e.shade and not e.boat and not e.deep then
    sprite(ids.lamplight,sx,sy,255,196,80,floor(107*min(1,light*5)*(1-.85*R.dim)),false,1.32)
  end
  if (e.shadow or e.ring or e.metal) and not e.broad then
    local x,y,under=stray(e)
    x,y=sx+floor(x*q+.5)/q,sy+floor(y*q+.5)/q
    if e.shadow then sprite(shadows[e.shadow],x,y,14,8,22,floor(178*alpha/255*(1-under))) end
    if e.metal then R.crown(e,x-(e.x-e.y)*16,y-(e.x+e.y)*8+(e.z or 0),e.halo or .8,1-.7*under) end
    if e.ring then sprite(ids.cursor,x,y,e.ring[1],e.ring[2],e.ring[3],floor(230-160*under)) end
  end
  local r,gg,b=235,235,235
  if e.tint then r,gg,b=e.tint[1],e.tint[2],e.tint[3] end
  local dx,dy=0,0
  if act and e.def then
    local lean=3*a.hit+1.5*a.follow-2*a.wind
    dx,dy=(e.fx-e.fy)*lean,(e.fx+e.fy)*lean*.5
  end
  if e.flash and e.flash>0 then
    local t=e.flash/motion.flash
    local kick=6.75*t*t*(1-t)
    dx,dy=dx+(e.recoilX or 0)*kick,dy+(e.recoilY or 0)*kick-kick
    r,gg,b=235+20*t,235-136*t,235-150*t
  end
  if id then
    sprite(id,sx+floor(dx*q+.5)/q,sy+floor((dy-lift)*q+.5)/q,r,gg,b,alpha,e.flip,e.scale)
    if e.rise then rise(e.rise) elseif e.grow then grow(e.grow) elseif e.over then over() end
  end
  if e.bar and not e.ghost then
    local y,w=floor(sy-(e.lift or 0)-36-(e.tall or 0)),16+floor((e.wide or 0)*16)
    rect(floor(sx-w/2)-1,y,w+2,3,20,14,30,210) rect(floor(sx-w/2),y+1,floor(w*max(0,min(1,e.bar))+.5),1,e.pet and 130 or 226,e.pet and 220 or 64,90,255)
  end
end

-- Collect the light of a frame. R.draw then fills the light map in the same pass as the map of the marks.
-- R.last tells where the view was when this pass ran.
R.last={on=false,x=0,y=0,lx=0,ly=0,lit=0}
-- R.lit is 0 for full daylight, 1 for plain dim light without lamps and 2 for a light map.
local misty,sandy={.80,.85,.92},{.86,.70,.44}
local function lamp(x,y,l,z,dx)
  local sx,sy=((x-y)*16+R.ox+(dx or 0))/4,((x+y)*8+R.oy-(z or 0)-10)/4
  -- The light of a fire is not steady.
  local flick=l.fire and .08 or .03
  local r=l[4]/4*(1+flick*(sin(R.lampTime*7+x*3+y*5)*.7+sin(R.lampTime*19+x*5)*.3))
  if sx>-r and sy>-r and sx<lightW+r and sy<lightH+r then
    local p=R.lampPower/255
    Lamps.add(sx+RIM,sy+RIM,r,l[1]*p,l[2]*p,l[3]*p)
  end
end
-- Tell if a frame can use the last map of the marks and of the light: the view moved only a little since then.
function R.holds(scene)
  local last=R.last
  return last.on and math.abs(R.w/2-scene.camx-last.x)<Map.REACH and math.abs(R.h/2-scene.camy-last.y)<Map.REACH or false
end
function R.lights(scene)
  local am=scene.ambient
  -- With scene.hold, this frame uses the last map of the marks and of the light, and it has no lamps.
  local last=R.last
  R.held=scene.hold or false
  local cloud=scene.cloud or 0
  if cloud<.02 then
    if am[1]>.985 and am[2]>.985 and am[3]>.985 then R.lit=0 return end
    if scene.lampPower<=.02 then R.lit=1 return end
  end
  local lights,built=World.lights,World.build
  R.ox,R.oy=floor(R.w/2-scene.camx+.5),floor(R.h/2-scene.camy+.5)
  R.lampPower,R.lampTime=scene.lampPower,scene.time
  last.nx,last.ny=R.ox,R.oy
  R.held=R.held and last.lit==2
  R.lit=2
  if R.held then return end
  last.lx,last.ly=R.ox,R.oy
  R.lightScene=scene
  Lamps.count=0
  local cx,cy=floor(scene.x/16),floor(scene.y/16)
  local inside=scene.inside or 0
  -- The lamps of the next cave stay behind the rock.
  local x0,y0,x1,y1=World.bounds(scene.x,scene.y)
  for j=max(y0/16,cy-2),min(floor(y1/16),cy+2) do for i=max(x0/16,cx-2),min(floor(x1/16),cx+2) do
    local c=lights[j*64+i]
    if c then for k=1,#c do
      local q=c[k]
      local at=floor(q.y)*W+floor(q.x)
      local b=built[at]
      -- A closed building hides its lamps. Its windows still glow.
      if b==0 or b==inside or D.things[q.id].win then
        local z=World.base(at)
        if q.id==ghostlamp then lamp(q.x,q.y,q.l,z+12,lampOffset(at))
        else
          lamp(q.x,q.y,q.l,z)
          if q.id==arch then lamp(q.x,q.y,q.l,z+70,6) end
        end
      end
    end end
  end end
  for k=1,#scene.lights do local q=scene.lights[k] lamp(q.x,q.y,q.l,q.z) end
  R.stats.lamps=Lamps.count
end
-- Draw the light map. Its target is the picture that it shares with the marks.
function R.lightMap()
  local scene=R.lightScene
  local am,cloud=scene.ambient,scene.cloud or 0
  g.setScissor(lightX-1,lightY-1,lightW+2,lightH+2)
  g.translate(lightX,lightY)
  g.setBlendMode('alpha')
  g.setColor(am[1],am[2],am[3],1) g.rectangle('fill',-1,-1,lightW+2,lightH+2)
  if cloud>=.02 then
    -- The shadows of the clouds move with the wind. One pixel of the noise covers 8 by 4 pixels of the land.
    cloudQuad:setViewport((scene.camx+drift*.8)/8%64-RIM/2,(scene.camy+drift*.25)/4%64-RIM,lightW/2,lightH,64,64)
    g.setColor(.02,.02,.08,cloud) g.draw(cloudImage,cloudQuad,0,0,0,2,1)
  end
  g.setBlendMode('add') g.setColor(1,1,1)
  Lamps.draw()
  g.setScissor()
end
-- Draw the mist, then multiply the finished scene by the light.
function R.shade(scene)
  local mist=scene.mist or 0
  if mist>.01 then
    local k=scene.sand or 0
    mistQuad:setViewport((scene.camx+haze+now*6)/6%64,(scene.camy+now*2)/3%64,R.w/6,R.h/3,64,64)
    g.setColor(misty[1]+(sandy[1]-misty[1])*k,misty[2]+(sandy[2]-misty[2])*k,misty[3]+(sandy[3]-misty[3])*k,mist) g.draw(mistImage,mistQuad,0,0,0,6,3)
  end
  if R.lit==0 then return end
  g.setBlendMode('multiply','premultiplied')
  if R.lit==1 then
    local am=scene.ambient
    g.setColor(am[1],am[2],am[3],1) g.rectangle('fill',0,0,R.w,R.h)
  else
    local last=R.last
    g.setColor(1,1,1) g.draw(lightMap,lightQuad,last.nx-last.lx-RIM*4,last.ny-last.ly-RIM*4,0,4,4)
  end
  g.setBlendMode('alpha')
end
-- Some lights are brighter than the dark: windows, lanterns and fireflies. scene.glows is a list of functions of the packs that draw them
-- with R.sprite and R.rect. They add their colour to the finished picture, so the light map does not dim them.
function R.glow(scene)
  local list=scene.glows
  if not list[1] then return end
  n=0
  for i=1,#list do list[i](scene,R.ox,R.oy) end
  if n==0 then return end
  n=min(n,GLOWS)
  lightMesh:setVertices(data,1,n*4)
  lightMesh:setDrawRange(1,n*6)
  g.setShader((scene.grey or 0)>0 and ashen or shader)
  g.setBlendMode('add','premultiplied')
  g.setColor(1,1,1)
  g.draw(lightMesh)
  g.setBlendMode('alpha')
  g.setShader()
  R.stats.quads,R.stats.glows=R.stats.quads+n,n
end
return R
