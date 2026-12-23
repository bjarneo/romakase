-- The pictures of the dragons that are no figures: the ice of a breath, the floes below a Frost Drake, the copper wire, and the icons.
local floor,sin,cos,pi,min,max,abs,sqrt=math.floor,math.sin,math.cos,math.pi,math.min,math.max,math.abs,math.sqrt
return function(k)
  local S,hash,mix,keep,icon,ink=k.S,k.hash,k.mix,k.keep,k.icon,k.ink
  local limb,ball,egg,tri,quad,dot=S.limb,S.ball,S.egg,S.tri,S.quad,S.dot
  local front=math.rad(270)
  -- A flat picture from a function of the place: fn(u,v) returns red, green, blue and alpha. u and v run from -1 to 1.
  local function flat(name,w,h,fn)
    local s=S.new(w*2,h*2,w,h) s.density=2
    for y=0,s.h-1 do for x=0,s.w-1 do
      local r,g,b,a=fn((x+.5)/w-1,(y+.5)/h-1,x,y)
      if a and a>0 then local i=(y*s.w+x)*4 s.px[i],s.px[i+1],s.px[i+2],s.px[i+3]=min(255,max(0,r)),min(255,max(0,g)),min(255,max(0,b)),min(255,a) end
    end end
    keep(name,s)
  end
  local function noise(x,y,seed) local a,b=floor(x),floor(y) local u,v=x-a,y-b u,v=u*u*(3-2*u),v*v*(3-2*v)
    local function q(i,j) return hash(a+i,b+j,seed) end
    return (q(0,0)*(1-u)+q(1,0)*u)*(1-v)+(q(0,1)*(1-u)+q(1,1)*u)*v end
  -- A crack is a thin line where two fields of noise have the same value.
  local function crack(x,y,seed) return abs(noise(x,y,seed)-noise(x+7.3,y+3.1,seed+5)) end
  for n=1,3 do
    -- The sheet of a breath on the ground: a radius of 1.7 tiles, smooth in the middle and thin at the edge.
    flat('drakes_ice_'..n,64,33,function(u,v,x,y)
      local d=sqrt(u*u+v*v)
      local a=math.atan2(v,u)
      local rim=.86+.1*sin(a*3+n*2)+.07*sin(a*7+n)+(noise(x/3,y/3,n)-.5)*.12
      if d>rim then return end
      local e=(rim-d)/rim
      local w,q=noise(x/9,y/5,n+20),crack(x/12,y/7,n+30)
      local r,g,b=132+60*w,190+40*w,226+22*w
      if q<.028 then r,g,b=236,250,255 elseif q<.05 then r,g,b=r-26,g-20,b-10 end
      -- The light of the sky lies in long bands on it.
      local band=(u*1.4-v*1.1+n*.37)%.62
      if band<.07 then r,g,b=r+44,g+34,b+22 end
      if e<.09 then r,g,b=240,250,255 end
      return r,g,b,e<.09 and 215 or 150+50*w
    end)
    -- A floe on the water: one tile with broken corners and a side of old ice.
    flat('drakes_floe_'..n,34,22,function(u,v,x,y)
      local function top(p,q) local d=abs(p)+abs(q) return d<.93+.05*sin(p*9+n*2)+.04*sin(q*11+n) end
      local p,q=u*17/16.6,(v*11+2)/8.4
      if top(p,q) then
        local w,c=noise(x/5,y/3,n+40),crack(x/7,y/4,n+50)
        local r,g,b=206+34*w,230+18*w,246+8*w
        if c<.05 then r,g,b=150,200,232 end
        if not top(p*1.13,q*1.13) then r,g,b=250,254,255 end
        return r,g,b,255
      end
      if top(p,(v*11-1)/8.4) then return 108,164,208,255 end
      if top(p,(v*11-2.4)/8.4) then return 70,120,170,170 end
    end)
  end
  -- The wire comes down from the tree on the rock. It ends in a ring of copper with a rag, and a bell of glass hangs on it.
  do
    local s=S.new(48,140,24,124) S.clear(s) S.face(s,k.ISO) s.k,s.density=2,2
    local cop,cop2,dark=0xd8743a,0xf6b070,0x4a2c26
    local x,y,z=-6,-6,58
    for i=1,14 do local u=i/14 local a,b,c=-6+5*u+sin(i*1.3)*.7,-6+5*u-sin(i*1.3)*.7,58-46*u limb(s,x,y,z,a,b,c,.75,.75,i%3==0 and cop2 or cop) x,y,z=a,b,c end
    for i=0,13 do local a,b=i*pi/7,(i+1)*pi/7 limb(s,x+cos(a)*2.9,y-cos(a)*2.9,z-3.4+sin(a)*3.6,x+cos(b)*2.9,y-cos(b)*2.9,z-3.4+sin(b)*3.6,1.1,1.1,i%4<2 and cop2 or cop) end
    limb(s,x,y,z,x,y,z+3,1.5,1.2,dark)
    quad(s,{x+2.4,y-2.4,z-4},{x+3.4,y-3.4,z-4},{x+4.6,y-4.6,z-12},{x+2,y-2,z-11},0xb8362e)
    for i,q in ipairs{{-4.2,34},{-2.6,23}} do ball(s,q[1],q[1],q[2],1.9,i==1 and 0x9adcf4 or 0xc4f0ff,true) end
    S.outline(s,ink)
    keep('drakes_wire',s)
  end

  -- Icons ------------------------------------------------------------------------------------------------
  local function scales(name,a,b,edge) icon(name,function(s) S.face(s,front)
    -- One large scale before two others.
    for i=2,0,-1 do local x,z=({0,-4,4})[i+1],({-1,2.4,2.8})[i+1] local w0=i==0 and 5 or 3.8
      for j=0,5 do local w=w0*sin((j+1.3)/7.3*pi) limb(s,x-w,i*2,z+4.6-j*2,x+w,i*2,z+4.6-j*2,1.4,1.4,mix(a,b,i==0 and j/5 or .1+j/14)) end
      tri(s,{x-w0*.6,i*2-1,z-5.6},{x+w0*.6,i*2-1,z-5.6},{x,i*2-1,z-8.6},edge,1)
    end
    limb(s,0,-2.4,3.4,0,-2.4,-6,.7,.3,edge) limb(s,-3,-2.2,2,-1.6,-2.2,-3,.5,.2,0xffffff) end) end
  scales('frost_scale',0x3f78b8,0xc8f0ff,0xf4fcff) scales('bog_scale',0x3a5426,0xa8c04a,0xe0c878)
  icon('dragon_tooth',function(s) S.face(s,front) local x,z=-5.4,6 for i=1,9 do local u=i/9 local a,b=-5.4+u*11-sin(u*pi)*2.2,6-u*13.4 limb(s,x,0,z,a,0,b,3.4*(1-u*.92)+.3,3.4*(1-(u)*.95)+.2,mix(0xd8c090,0xfffaf0,min(1,u*1.3))) x,z=a,b end
    limb(s,-8,0,5.4,-3,0,8.6,1.5,1.5,0x8a5a4a) limb(s,-5.6,-3,3.6,1,-3,-3.4,.6,.2,0xffffff) end)
  icon('elder_horn',function(s) S.face(s,front) local x,z=-6.4,-6 for i=1,12 do local u=i/12 local a=u*2.5 local nx,nz=-6.4+sin(a*.75)*12.4,-6+(1-cos(a))*8.4 limb(s,x,0,z,nx,0,nz,3.6*(1-u*.86),3.6*(1-u*.9)+.15,i%3==0 and 0xe0b050 or mix(0x3a2c38,0xe8d8b0,u)) x,z=nx,nz end end)
  icon('dragon_cup',function(s) S.face(s,front) local g,g2,d=0xf0b93a,0xffe08a,0xa86a1c egg(s,0,0,3.4,5.4,5.4,4.6,g) egg(s,0,0,7,5.6,5.6,1.3,g2) egg(s,0,0,7.4,4.5,4.5,.9,0x5a3014) limb(s,0,0,-1,0,0,-6,1.6,1.3,g) egg(s,0,0,-3.4,2.3,2.3,1.2,g2) egg(s,0,0,-7,4.6,4.6,1.5,d) egg(s,0,0,-6.4,4,4,1.1,g)
    for i=0,2 do limb(s,-2.8+i*2,-5.4,6-i*.5,-1.6+i*2,-5.4,1.4-i*.5,.55,.3,d) end ball(s,3.4,-4.4,2.4,1.1,0xd83a3a,true) end)
  local function ring(s,a,b) for i=0,17 do local p,q=i*pi/9,(i+1)*pi/9 limb(s,cos(p)*5.4,0,-2.4+sin(p)*5,cos(q)*5.4,0,-2.4+sin(q)*5,1.5,1.5,i%6<3 and a or b) end end
  icon('ring_morning',function(s) S.face(s,front) ring(s,0xf6cc5a,0xd89a3a) for i=0,6 do local a=pi*i/6 limb(s,cos(a)*3,-.6,4.4+sin(a)*2.4,cos(a)*6.4,-.6,4.4+sin(a)*5.4,.8,.15,0xffe9a0) end ball(s,0,-2,4.6,3,0xffb03a,true) ball(s,-.8,-4,5.4,1.1,0xfff4c8,true) end)
  icon('ash_seal',function(s) S.face(s,front) ring(s,0x6a6478,0x4a4456) limb(s,-4.4,-1,4,4.4,-1,4,2.6,2.6,0x3a3444) limb(s,-3.6,-2.6,4.6,3.6,-2.6,4.6,2.2,2.2,0xc8362e) for i=-1,1 do limb(s,i*1.9,-4.6,3.4,i*2.4,-4.6,7-abs(i)*.8,.6,.35,0xffc05a) end limb(s,-2.2,-4.6,3.2,2.2,-4.6,3.2,.6,.6,0xffc05a) end)
  icon('coal_heart',function(s) S.face(s,front) for d=-1,1,2 do egg(s,d*2.7,0,2.2,3.6,3,3.7,0x2c2228) end tri(s,{-6,0,1},{6,0,1},{0,0,-8},0x241c22,1) egg(s,0,0,-1.4,4.4,2.8,4.4,0x2c2228) for i,q in ipairs{{-4,3,-1,0},{-1,0,-2,-4},{-1,0,2.4,1.4},{2.4,1.4,4.4,3.8},{2.4,1.4,1.4,-3.4}} do limb(s,q[1],-3.6,q[2],q[3],-3.6,q[4],.75,.6,i%2==0 and 0xffd04a or 0xff7a2a) end
    limb(s,-1.6,0,6.4,0,0,8.6,.6,.6,0xb8a070) limb(s,1.6,0,6.4,0,0,8.6,.6,.6,0xb8a070) end)
  icon('winter_star',function(s) S.face(s,front) for i=0,5 do local a=i*pi/3+pi/6 local x,z=cos(a),sin(a) limb(s,0,0,0,x*8,0,z*8,1.9,.25,i%2==0 and 0xd8f4ff or 0x9ad4f4) for _,l in ipairs{4,5.8} do for d=-1,1,2 do limb(s,x*l,0,z*l,x*(l+1.4)+cos(a+d*pi/2)*1.7,0,z*(l+1.4)+sin(a+d*pi/2)*1.7,.6,.2,0xf4fcff) end end end ball(s,0,-1.6,0,2.4,0xffffff,true) end)
  icon('dragon_egg',function(s) egg(s,0,0,-.4,5.8,5.8,7.8,0x2a222c) egg(s,.2,-.2,-3,5.7,5.7,5.2,0x2a222c) for j=0,26 do local a,z=j*2.4,-7+hash(j,1,9)*13.4 local w=5.8*sqrt(max(.08,1-((z+.6)/8.2)^2)) local l=.9+hash(j,2,9) limb(s,cos(a)*w,sin(a)*w,z,cos(a+.24)*w,sin(a+.24)*w,z+l,.5,.35,j%3==0 and 0xffb04a or 0xd8382c) end end)
end
