-- The instruments of the music, built from numbers. band.lua plays them in the sound thread.
-- There are two kinds:
--   A struck or plucked instrument is a short recording. The thread computes one for each third half tone and plays the others a little
--   faster or slower.
--   A blown or bowed instrument is one wave that turns as long as the note lasts. It has a soft and a loud wave, and the player moves
--   between them.
local ffi=require 'ffi'
local I={RATE=22050}
local RATE=I.RATE
local floor,sin,cos,min,max,abs,exp,log,sqrt,pi=math.floor,math.sin,math.cos,math.min,math.max,math.abs,math.exp,math.log,math.sqrt,math.pi
-- Each recording starts the noise at a number of its own, so it is the same in each game.
local noise=1
local function seed(n) noise=(n*7919+17)%2147483646+1 end
local function rand() noise=(noise*16807)%2147483647 return noise/1073741823.5-1 end
function I.hertz(n) return 440*2^((n-69)/12) end
-- The ear and a small speaker hear a low tone badly. The result is the weight of a tone from 0 to 1.
local function ear(hz) local a=hz*hz return sqrt(a/(a+110*110))*(a/(a+420*420))^.3 end

-- Struck and plucked ---------------------------------------------------------
-- string: a string that loses its energy in each turn. spot is the place of the finger as a part of the string, and soft the loss of high
--   tones in the finger, in hertz. ring is the time in seconds until the tone at 220 Hz is silent, and dull the same time for its high
--   part. courses=2 gives each note two strings that differ by a few hundredths of a half tone. nail is the noise of the pluck.
--   body lists the resonances of the wood: hertz, width and strength.
-- bar: a row of clean tones that fade. over holds the ratio, the level and the time of each one.
-- skin: a drum. drop is the rise of the pitch in the moment of the blow, and slap the noise with its pitch and its time.
-- shake: only noise, for a rattle and small bells.
-- loud is the strength beside the other instruments.
I.struck={
  lute={kind='string',spot=.17,soft=3000,ring=2.8,dull=.5,courses=2,apart=2.2,nail=.16,long=1.9,body={{112,40,.5},{205,46,.7},{410,70,.6},{720,120,.5},{1350,260,.35},{2500,500,.2}}},
  harp={kind='string',spot=.31,soft=2500,ring=4.2,dull=.6,nail=.05,long=2.4,body={{150,60,.35},{300,90,.4},{620,160,.3}}},
  psaltery={kind='string',spot=.11,soft=4200,ring=3.6,dull=.8,courses=2,apart=3,nail=.1,long=2.2,body={{340,90,.5},{880,200,.5},{2100,420,.35}}},
  virginal={kind='string',spot=.13,soft=5200,ring=3,dull=.62,courses=2,apart=1.6,nail=.3,long=1.7,body={{180,60,.4},{420,110,.4},{1100,240,.3}}},
  bass={kind='string',spot=.24,soft=1000,ring=2.6,dull=.2,nail=.08,long=1.7,body={{98,34,.8},{190,50,.7},{380,90,.4}}},
  bell={kind='bar',long=2.6,over={.5,.35,2.6,1,1,2.2,1.19,.5,1.5,1.5,.3,1.1,2,.5,.9,2.52,.18,.6,3.01,.14,.4,4.1,.08,.25}},
  glass={kind='bar',long=2.2,over={1,1,1.9,2.02,.12,1.1,2.76,.22,.7,5.4,.07,.25}},
  kettle={kind='skin',long=1.3,loud=1.5,over={1,1,1.1,1.5,.62,.7,1.99,.36,.5,2.44,.22,.32,2.9,.14,.22},drop=.35,slap={900,.012,.5}},
  drum={kind='skin',long=.55,loud=2,over={1,1,.34,1.59,.55,.2,2.14,.35,.14,2.65,.25,.1},drop=.5,slap={1700,.01,.55}},
  rim={kind='skin',long=.14,loud=1.8,over={1,1,.05,1.63,.8,.04,2.41,.6,.03,3.3,.4,.02},drop=.1,slap={3200,.008,1}},
  jingle={kind='shake',long=.3,loud=4,hz=6200,wide=.5,fade=.075,over={3910,.3,.12,5230,.3,.1,6870,.22,.08}},
  shaker={kind='shake',long=.14,loud=3,hz=5200,wide=.7,fade=.03,rise=.018}
}
-- Give a row of numbers the loudness 1. The loudest 90 ms count.
local function level(x,n,hz)
  local w=min(n,floor(RATE*.09))
  local best,sum,y0,x0=0,0,0,0
  local k=exp(-2*pi*180/RATE)
  local sq=ffi.new('float[?]',n)
  for i=0,n-1 do
    y0=k*(y0+x[i]-x0) x0=x[i]
    sq[i]=y0*y0
    sum=sum+sq[i]
    if i>=w then sum=sum-sq[i-w] end
    if sum>best then best=sum end
  end
  return sqrt(best/w)+1e-9
end
local function resonance(x,out,n,hz,width,gain)
  local r=exp(-pi*width/RATE)
  local b,c=2*r*cos(2*pi*hz/RATE),-r*r
  local a=(1-r*r)*.5*gain*3
  local y1,y2,x1,x2=0,0,0,0
  for i=0,n-1 do
    local v=x[i]
    local y=a*(v-x2)+b*y1+c*y2
    x2,x1,y2,y1=x1,v,y1,y
    out[i]=out[i]+y
  end
end
local function string(x,n,hz,o,gain)
  local turn=RATE/hz
  -- The first turn holds the shape of the string at the moment when the finger leaves it.
  local many=min(60,floor(RATE*.42/hz))
  -- The filter of the loop takes the high tones away. It must leave the first tone alone, or a short string stops at once.
  local ref=max(2000,2.4*hz)
  local c0,c1=1-cos(2*pi*hz/RATE),1-cos(2*pi*min(ref,RATE*.49)/RATE)
  local stay=10^(-3/(hz*o.ring*(220/hz)^.45))
  local lost=(10^(-3/(hz*o.dull*(220/hz)^.2))/stay)^2
  local q=min(.25,(1-lost)/(2*(c1-lost*c0)),(1-stay*stay)*.98/(2*c0))
  local s=.5-sqrt(.25-q)
  local g=stay/sqrt(1-2*q*c0)
  local size=floor(turn-s-.1)
  local d=turn-s-size
  local c=(1-d)/(1+d)
  local ring=ffi.new('double[?]',size)
  for k=1,many do
    local f=k*hz
    local a=sin(k*pi*o.spot)/(k^.35)*exp(-(f/o.soft)^1.15)
    if a~=0 then
      local w=2*pi*k/turn
      local p,q=0,2*cos(w)
      local s1,s2=sin(-w),sin(-2*w)
      for i=0,size-1 do p=q*s1-s2 s2,s1=s1,p ring[i]=ring[i]+a*p end
    end
  end
  local at,last,old,mem=0,0,0,0
  for i=0,n-1 do
    local v=ring[at]
    x[i]=x[i]+v*gain
    local y=g*((1-s)*v+s*last)
    last=v
    mem=c*(y-mem)+old
    old=y
    ring[at]=mem
    at=at+1 if at>=size then at=0 end
  end
end
local function clean(x,n,hz,a,time,drop)
  if hz>RATE*.45 then return end
  local k,p=exp(-6.9/(time*RATE)),0
  local w,bend,fall=2*pi*hz/RATE,drop or 0,exp(-1/(.03*RATE))
  for i=0,n-1 do
    x[i]=x[i]+a*sin(p)
    p=p+w*(1+bend)
    bend,a=bend*fall,a*k
  end
end
-- Noise around one pitch that fades. rise makes a slow start.
local function hiss(x,n,hz,wide,a,fade,rise)
  local w=2*sin(pi*min(hz,RATE*.3)/RATE)
  local low,band,k=0,0,exp(-1/(fade*RATE))
  local up=rise and rise*RATE or 8
  for i=0,n-1 do
    local v=rand()*a*min(1,i/up)
    low=low+w*band
    band=band+w*(v-low-wide*band)
    x[i]=x[i]+band
    if i>up then a=a*k end
  end
end
local builders={
  string=function(x,n,hz,o)
    if o.courses==2 then local d=2^(o.apart/2400) string(x,n,hz*d,o,.55) string(x,n,hz/d,o,.45) else string(x,n,hz,o,1) end
    if o.nail>0 then local k=o.nail*level(x,n)*5 hiss(x,min(n,1200),2600,1.2,k,.004) hiss(x,min(n,1200),420,1,k*.6,.006) end
    if o.body then
      local dry=ffi.new('float[?]',n)
      ffi.copy(dry,x,n*4)
      for _,b in ipairs(o.body) do resonance(dry,x,n,b[1],b[2],b[3]) end
    end
  end,
  bar=function(x,n,hz,o) for i=1,#o.over,3 do clean(x,n,hz*o.over[i],o.over[i+1],o.over[i+2]) end end,
  skin=function(x,n,hz,o)
    for i=1,#o.over,3 do clean(x,n,hz*o.over[i],o.over[i+1],o.over[i+2],o.drop) end
    hiss(x,n,o.slap[1],1.2,o.slap[3],o.slap[2])
  end,
  shake=function(x,n,hz,o)
    hiss(x,n,o.hz,o.wide,.5,o.fade,o.rise)
    for i=1,#(o.over or ''),3 do clean(x,n,o.over[i],o.over[i+1]*.4,o.over[i+2]) end
  end
}
-- Return a recording: the numbers, their count and the note that they hold.
function I.record(name,note)
  local o=I.struck[name]
  local hz=I.hertz(note)
  seed(note*31+#name)
  local n=floor(RATE*o.long*(o.kind=='string' and min(1.15,(230/hz)^.35) or 1))
  local x=ffi.new('float[?]',n)
  builders[o.kind](x,n,hz,o)
  local k=.19/level(x,n)
  -- A sharp peak bends, so a hard blow stays below the limit.
  local data=ffi.new('int16_t[?]',n+2)
  local tail=floor(n*.25)
  for i=0,n-1 do
    local v=x[i]*k*min(1,i/20)*min(1,(n-1-i)/tail)
    if v>.6 then v=.6+.35*(1-exp((.6-v)/.35)) elseif v<-.6 then v=-.6-.35*(1-exp((.6+v)/.35)) end
    data[i]=v*32000
  end
  return data,n
end

-- Blown and bowed ------------------------------------------------------------
-- tilt is the loss of the overtones in the soft and the loud wave, and even the part of the second, the fourth and the sixth one.
-- body lists the resonances: hertz, width and strength. over names the overtones one by one in place of tilt.
-- rise and fall are the seconds of the start and the end. shake is the vibrato: its speed, its depth in half tones, and its delay.
-- breath is the noise of the air or of the bow, chiff the noise at the start, and scoop the half tones below the note at its start.
-- many is the number of players, and apart is how far they differ in half tones.
I.held={
  recorder={over={1,.09,.24,.02,.05,.01},loud={1,.16,.34,.05,.09,.02},rise=.045,fall=.09,shake={5,.1,.28},breath=.05,chiff=.35,scoop=.25},
  whistle={over={1,.2,.1,.05,.02},loud={1,.42,.2,.1,.05,.02},rise=.06,fall=.11,shake={4.8,.16,.22},breath=.13,chiff=.4,scoop=.45},
  fiddle={tilt={1.55,1.05},body={{290,70,1},{470,90,1.1},{780,160,.8},{1250,320,.7},{2700,800,1}},rise=.07,fall=.1,shake={5.6,.16,.24},breath=.03,chiff=.12,scoop=.12},
  viol={tilt={1.6,1.15},body={{130,50,1},{230,70,1.2},{410,110,1},{720,190,.8},{1500,500,.5}},rise=.09,fall=.14,shake={4.9,.1,.4},breath=.03,chiff=.12,scoop=.08},
  strings={tilt={1.7,1.2},body={{240,90,1},{440,120,1},{900,280,.8},{2300,800,.5}},rise=.13,fall=.22,shake={5.2,.1,.1},breath=.02,chiff=.05,many=3,apart=.09},
  gurdy={tilt={1.05,.8},body={{260,80,.8},{620,140,1.1},{1150,240,1},{2200,500,.6}},rise=.05,fall=.08,shake={6,.03,0},breath=.05,chiff=.08,many=2,apart=.06},
  pipe={tilt={.95,.7},body={{560,200,.7},{1080,260,1.2},{1900,420,.7}},rise=.03,fall=.05,shake={5,.05,.3},breath=.02,chiff=.12,scoop=.3},
  horn={tilt={1.9,1.1},body={{180,120,.8},{370,200,1.3},{650,300,.8}},rise=.09,fall=.16,shake={4.6,.04,.5},breath=.03,chiff=.1,scoop=.3},
  choir={tilt={1.5,1.3},body={{420,90,1.6},{800,110,1.1},{2500,300,.25}},rise=.28,fall=.45,shake={4.9,.14,.1},breath=.07,chiff=0,many=3,apart=.14},
  men={tilt={1.4,1.2},body={{330,80,1.6},{640,110,1},{2300,300,.2}},rise=.24,fall=.4,shake={4.6,.12,.1},breath=.06,chiff=0,many=3,apart=.14},
  organ={over={1,.5,.08,.22,.03,.05},loud={1,.6,.12,.3,.05,.1},rise=.05,fall=.12,shake={4,.02,.2},breath=.04,chiff=.18}
}
I.TURN=1024                -- The numbers of one wave.
local function wave(hz,o,part)
  local w=ffi.new('float[?]',I.TURN+1)
  local power=0
  local list=part==2 and o.loud or o.over
  local many=list and #list or min(200,floor(RATE*.44/hz))
  for k=1,many do
    local f=k*hz
    if f<RATE*.45 then
      local a
      if list then a=list[k] else
        a=k^-(o.tilt[part])
        local b=.16
        for _,q in ipairs(o.body) do local d=(f-q[1])/q[2] b=b+q[3]/(1+d*d) end
        a=a*b
      end
      -- The waves do not start together, so their sum has no sharp peak.
      local p=k*k*.73
      local e=ear(f)
      power=power+a*a*e*e
      local s0,s1,q=sin(p),sin(p-2*pi*k/I.TURN),2*cos(2*pi*k/I.TURN)
      for i=0,I.TURN do w[i]=w[i]+a*s0 s0,s1=q*s0-s1,s0 end
    end
  end
  local g=.12/sqrt(power+1e-12)
  for i=0,I.TURN do w[i]=w[i]*g end
  return w
end
function I.waves(name,note) local o=I.held[name] local hz=I.hertz(note) return wave(hz,o,1),wave(hz,o,2) end
return I
