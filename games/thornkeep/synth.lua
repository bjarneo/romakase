-- Write the sounds from small formulas. A background thread runs this file, so no frame waits for it.
local ffi=require 'ffi'
local S={}
local floor,sin,cos,tan,min,max,abs,exp,log,sqrt,pi=math.floor,math.sin,math.cos,math.tan,math.min,math.max,math.abs,math.exp,math.log,math.sqrt,math.pi
local RATE=22050
-- The everyday sounds stand in foley.lua, and the voices of creatures in voices.lua. The packs add more.
local foley=require 'foley'
local specs={}
for name,v in pairs(foley.specs) do specs[name]=v end
S.specs=specs
-- The voices of creatures. Each part of a family is a sound, such as wolf_call.
S.families=require 'voices'
require('more').each('voices',specs,S.families)
for _,name in ipairs(foley.keep) do specs[name]=foley.specs[name] end
for id,family in pairs(S.families) do
  for part,v in pairs(family) do
    if type(v)=='table' then
      -- A family can use a sound of another family, so each one gets a table of its own.
      if v.name then local w={} for k,x in pairs(v) do w[k]=x end v=w family[part]=v end
      v.name,v.family,v.part,v.level=id..'_'..part,id,part,(v.loud or 1)*(family.loud or 1)
      specs[v.name]=v
    end
  end
end
-- A sound with the field takes has more than one version. The version 2 of step is step~2. S.takes holds the names for each sound.
S.takes={}
for name,v in pairs(specs) do if v.takes then S.takes[name]={name} end end
for name,list in pairs(S.takes) do
  for i=2,specs[name].takes do
    local w={}
    for k,x in pairs(specs[name]) do w[k]=x end
    w.base,w.takes=name,nil
    list[i]=name..'~'..i
    specs[list[i]]=w
  end
end
-- A sound that is not always in the memory is a family without a voice, together with its versions.
for name in pairs(foley.specs) do
  local v=specs[name]
  if v==foley.specs[name] and not foley.core[name] then
    local id='fx_'..name
    S.families[id]={}
    v.family,v.level=id,v.loud
    for _,take in ipairs(S.takes[name] or {}) do specs[take].family,specs[take].level=id,v.loud end
  end
end
S.foley=foley
-- Each sound starts the noise at a number of its own, so it is the same sound in each game.
local noise=1
local function seed(name) noise=7 for i=1,#name do noise=(noise*31+name:byte(i))%2147483646+1 end end
local function rand() noise=(noise*16807)%2147483647 return noise/1073741823.5-1 end
local function sample(n,rate)
  local data=love.sound.newSoundData(n,rate,16,1)
  return data,ffi.cast('int16_t*',data:getFFIPointer())
end
-- The short form: a row of plain tones. A layer holds: wave, start and end pitch, seconds, volume, delay, and a filter for noise.
local function layers(list)
  local len=0
  for _,l in ipairs(list) do len=max(len,(l[6] or 0)+l[4]) end
  local n=floor(len*RATE)
  local data,out=sample(n,RATE)
  local mix=ffi.new('float[?]',n)
  for _,l in ipairs(list) do
    local kind,f0,f1,dur,vol,delay,filter,shape=l[1],l[2],l[3],l[4],l[5],l[6] or 0,l[7] or 1,l[8]
    local a,b=floor(delay*RATE),floor(dur*RATE)
    local phase,low=0,0
    for i=0,min(b,n-a)-1 do
      local u=i/b
      local env=shape and sin(u*pi) or (1-u)^2*min(1,i/40)
      phase=(phase+(f0+(f1-f0)*u)/RATE)%1
      local v
      if kind=='sine' then v=sin(phase*2*pi) elseif kind=='square' then v=phase<.5 and 1 or -1 elseif kind=='saw' then v=phase*2-1
      else low=low+(rand()-low)*filter v=low*(1+(1-filter)*2.4) end
      mix[a+i]=mix[a+i]+v*env*vol
    end
  end
  for i=0,n-1 do out[i]=max(-1,min(1,mix[i]))*32000 end
  return data
end

-- Voices ---------------------------------------------------------------------
-- A voice is a list of layers with names for their numbers. The kind of a layer is its first field:
--   throat: a tone or a row of pulses that runs through a mouth
--   air: noise through a filter that moves
--   knock: a row of short hits, clicks, drops or bells
--   body: a thing of wood, stone or metal that something strikes
--   tune: a short piece in the form of score.lua, for the instruments of the music
-- A number that changes is a list of points. Each point is a part of the time from 0 to 1 and the value at that time.
local BLOCK=32             -- The numbers change once in this many samples.
local function line(t,u)
  if type(t)=='number' then return t end
  if u<=t[1] then return t[2] end
  for i=3,#t-1,2 do if u<=t[i] then return t[i-1]+(t[i+1]-t[i-1])*(u-t[i-2])/(t[i]-t[i-2]) end end
  return t[#t]
end
-- The ear hears a change of the pitch in octaves.
local function octaves(t)
  if type(t)=='number' then return log(t)/log(2) end
  local q={}
  for i=1,#t,2 do q[i],q[i+1]=t[i],log(t[i+1])/log(2) end
  return q
end
-- Bring the loudest 60 ms to the loudness 1. The ear hears low tones badly, so two filters take them away first.
local function loudness(x,n,rate)
  local w=floor(rate*.06)
  local ring=ffi.new('double[?]',w)
  local a,b=exp(-2*pi*107.7/rate),exp(-2*pi*737.9/rate)
  local best,sum,x0,y0,z0=0,0,0,0,0
  for i=0,n-1 do
    local v=x[i]
    local y=a*(y0+v-x0)
    z0=b*(z0+y-y0)
    x0,y0=v,y
    v=z0*z0
    local k=i%w
    sum=sum+v-ring[k]
    ring[k]=v
    if sum>best then best=sum end
  end
  return sqrt(best/w)+1e-9
end
-- The resonances of a mouth in hertz, for the throat of a man.
local vowels={a={730,1090,2440,3400,4500},o={570,840,2410,3300,4300},u={300,870,2240,3200,4200},e={530,1840,2480,3500,4500},i={270,2290,3010,3700,4600},h={640,1190,2390,3400,4400},m={250,1000,2100,3100,4200}}
local widths={80,100,140,220,300}
local function resonate(x,n,rate,points,width)
  if points[2]>rate*.46 then return end
  local r=exp(-pi*width/rate)
  local a,b,y1,y2=nil,0,0,0
  local c=-r*r
  for at=0,n-1,BLOCK do
    local q=2*r*cos(2*pi*min(line(points,at/n),rate*.46)/rate)
    if not a then a,b=1-q-c,q end
    local da,db=(1-q-c-a)/BLOCK,(q-b)/BLOCK
    for i=at,min(n,at+BLOCK)-1 do
      a,b=a+da,b+db
      local y=a*x[i]+b*y1+c*y2
      y2,y1=y1,y
      x[i]=y
    end
  end
end
local swell={0,0,.1,1,.7,.8,1,0}
-- The loudness of a layer for one block. flutter makes the short beats of a growl.
local function beating(l)
  local env,f=l.env or swell,l.flutter
  local beat,deep,fast=0,1,1
  return function(u,time)
    local g=line(env,u)
    if f then
      beat=beat+line(f[1],u)*time*fast
      if beat>=1 then beat=beat%1 deep,fast=.85+.15*rand(),1+.12*rand() end
      g=g*(1-line(f[2],u)*deep*(.5+.5*cos(2*pi*beat)))
    end
    return g
  end
end
-- hz is the pitch, mouth a list of vowels or resonances, and long the length of the throat. rough changes each pulse, half makes each second
-- pulse weaker, breath adds noise, and shake is a slow wave of the pitch. bright from 0 to 1 lifts the high tones, as in a shout.
-- tones are the levels of clean overtones in place of pulses.
local function throat(x,n,rate,l)
  local hz,gain=octaves(l.hz),beating(l)
  local open,shake,tones,bright=l.open or .6,l.shake,l.tones,l.bright or .7
  local phase,period,amp,odd,wave,g,drift,last=0,1,1,0,0,0,0,0
  for at=0,n-1,BLOCK do
    local u,time=at/n,BLOCK/rate
    local rough,half,breath=line(l.rough or 0,u),line(l.half or 0,u),line(l.breath or 0,u)
    -- No throat holds a pitch exactly.
    drift=drift+(rand()-drift)*min(1,time*9)
    local f=2^(line(hz,u)+drift*.3)
    if shake then wave=wave+line(shake[1],u)*time f=f*(1+line(shake[2],u)*sin(2*pi*wave)) end
    local step,dg=f/rate,(gain(u,time)-g)/BLOCK
    local t1,t2,t3,t4=1,0,0,0
    if tones then t1,t2,t3,t4=tones[1],step<.23 and tones[2] or 0,step<.15 and tones[3] or 0,step<.11 and tones[4] or 0 end
    for i=at,min(n,at+BLOCK)-1 do
      g=g+dg
      phase=phase+step*period
      if phase>=1 then
        phase,odd=phase%1,1-odd
        amp,period=(1-rough*(.5+.5*rand()))*(1-half*odd),1+rough*.08*rand()
      end
      local v
      if tones then
        local p=2*pi*phase
        v=t1*sin(p)+t2*sin(2*p)+t3*sin(3*p)+t4*sin(4*p)
        v=v*amp+breath*rand()
      else
        -- The throat opens slowly and closes at once. The edge spreads over two samples, so high tones stay clean.
        local q,d=phase/open,(phase-open)/step
        v=q<1 and q*(2-3*q) or 0
        if d>-1 and d<1 then v=v+(d<0 and (1+d)*(1+d) or -(1-d)*(1-d))*.5 end
        v=v*amp+breath*rand()*(q<1 and 1 or .3)
      end
      x[i]=(v-bright*last)*g
      last=v
    end
  end
  if l.mouth then
    for k=1,5 do
      local points={}
      for i=1,#l.mouth,2 do local v=l.mouth[i+1] points[i],points[i+1]=l.mouth[i],(vowels[v] or v)[k]/(l.long or 1) end
      resonate(x,n,rate,points,widths[k]*(l.damp or 1.4))
    end
  end
end
-- hz is the centre of the band and wide its width. grit makes the noise rough, as stones that grind.
local function air(x,n,rate,l)
  local hz,gain,wide,grit=octaves(l.hz),beating(l),l.wide or 1,l.grit
  local low,high=l.pass=='low',l.pass=='high'
  local a1,a2,b1,b2,g,e=0,0,0,0,0,.5
  local chance=grit and grit[1]/rate or 0
  local fade=exp(-2.5*chance)
  for at=0,n-1,BLOCK do
    local u=at/n
    local w=tan(pi*min(2^line(hz,u),rate*.45)/rate)
    local k1=1/(1+w*(w+wide))
    local k2=w*k1
    local k3=w*k2
    local dg=(gain(u,BLOCK/rate)-g)/BLOCK
    for i=at,min(n,at+BLOCK)-1 do
      g=g+dg
      local v=rand()*g
      if grit then
        e=e*fade
        if rand()*.5+.5<chance then e=max(e,rand()) end
        v=v*(1-grit[2]+grit[2]*e*2)
      end
      local d=v-a2
      local p,q=k1*a1+k2*d,a2+k2*a1+k3*d
      a1,a2=2*p-a1,2*q-a2
      v=low and q or high and v-wide*p-q or wide*p
      d=v-b2
      p,q=k1*b1+k2*d,b2+k2*b1+k3*d
      b1,b2=2*p-b1,2*q-b2
      x[i]=low and q or high and v-wide*p-q or wide*p
    end
  end
end
-- rate is the number of hits in one second, hz the two limits of their pitch, and fall the time in which one hit fades.
-- bend moves the pitch during a hit, over holds pairs of overtones and levels, snap adds noise, and loose makes the row uneven.
local one={1,1}
local function knock(x,n,rate,l)
  local time,at,count=n/rate,0,0
  local over,fall,bend,snap,loose=foley.modes[l.over] or l.over or one,l.fall or .02,l.bend or 1,l.snap or 0,l.loose or .5
  while at<time and count<(l.count or 1e9) do
    local u=at/time
    local vol=line(l.env or 1,u)*(1-loose*.35*(1+rand()))
    local hz=l.hz[1]*(l.hz[2]/l.hz[1])^(.5+.5*rand())*line(l.tune or 1,u)
    local first=floor(at*rate)
    for j=1,#over,2 do
      local w,long=2*pi*hz*over[j]/rate,fall/sqrt(over[j])
      local a,k,q,p=vol*over[j+1],exp(-1/(long*rate)),bend^(1/(long*rate*3)),0
      if w<2.8 then
        for i=first,min(n,first+floor(long*rate*6.5))-1 do
          x[i]=x[i]+a*sin(p)
          p,w,a=p+w,w*q,a*k
        end
      end
    end
    if snap>0 then
      local a,k=vol*snap,exp(-1/(.0025*rate))
      for i=first,min(n,first+floor(.016*rate))-1 do x[i]=x[i]+a*rand() a=a*k end
    end
    count,at=count+1,at+(1+loose*.9*rand())/line(l.rate or 1,u)
  end
end
-- hz is the lowest tone of the thing, and modes holds pairs of an overtone and its level, or the name of a row in foley.lua. fall is the time in which the lowest tone fades,
-- and the high ones fade sooner. hits holds pairs of a time in seconds and a strength. hard is the time of the touch in seconds: a short one
-- is hard and bright. loose makes each version a little different.
local whole={0,1}
local function body(x,n,rate,l)
  local hits,modes,fall,loose=l.hits or whole,foley.modes[l.modes] or l.modes or one,l.fall or .03,l.loose or .04
  local hard=max(1,(l.hard or .002)*rate)
  local push=ffi.new('float[?]',n)
  for i=1,#hits,2 do
    local at,vol=max(0,floor(hits[i]*(1+loose*rand())*rate)),hits[i+1]*(1+loose*3*rand())/hard
    for j=0,min(floor(hard),n-1-at) do push[at+j]=push[at+j]+vol*(hard<2 and 1 or sin(pi*(j+.5)/(hard+1)))*(1+.3*rand()) end
  end
  for i=1,#modes,2 do
    local hz=l.hz*modes[i]*(1+loose*.6*rand())
    if hz<rate*.45 then
      local r,w=exp(-1/(fall/max(1,modes[i])^.8*(1+loose*2*rand())*rate)),2*pi*hz/rate
      local a,b,g,y1,y2=2*r*cos(w),-r*r,modes[i+1]*sin(w),0,0
      for k=0,n-1 do
        local y=push[k]*g+a*y1+b*y2
        y2,y1=y1,y
        x[k]=x[k]+y
      end
    end
  end
end
local function tune(x,n,rate,l) require 'band'.write(l,x,n,rate) end
-- Four loops of different length give the sound of a valley. time is the time in which the echo fades.
local function echo(x,n,rate,time,wet)
  local out=ffi.new('float[?]',n)
  for _,delay in ipairs{.0297,.0371,.0411,.0537} do
    local size,g=floor(delay*rate),10^(-3*delay/time)
    local ring=ffi.new('float[?]',size)
    local low=0
    for i=0,n-1 do
      local k=i%size
      local y=ring[k]
      low=low+(y-low)*.55
      ring[k]=x[i]+low*g
      out[i]=out[i]+y*.25*wet
    end
  end
  for i=0,n-1 do x[i]=x[i]+out[i] end
end
local function bend(x) if x>3 then return 1 elseif x<-3 then return -1 end return x*(27+x*x)/(27+9*x*x) end
local kinds={throat=throat,air=air,knock=knock,body=body,tune=tune}
local LOUD=.12             -- The loudness of a voice beside the hero.
local function voice(v)
  local rate=v.rate or 11025
  local fold=floor((v.fold or 0)*rate)
  local n=floor((v.len+(v.tail or 0))*rate)+fold
  local mix=ffi.new('float[?]',n)
  for _,l in ipairs(v) do
    local at=floor((l.at or 0)*rate)
    local m=min(n-at,floor((l.len or v.len+(v.fold or 0)-(l.at or 0))*rate))
    local x=ffi.new('float[?]',m)
    kinds[l[1]](x,m,rate,l)
    local fade=floor(.006*rate)
    for i=0,fade do x[m-1-i]=x[m-1-i]*i/fade end
    local k=1/loudness(x,m,rate)
    if l.drive then
      -- A loud throat gives more overtones.
      for i=0,m-1 do x[i]=bend(x[i]*k*.35*l.drive) end
      k=1/loudness(x,m,rate)
    end
    k=k*(l.vol or 1)
    for i=0,m-1 do mix[at+i]=mix[at+i]+x[i]*k end
  end
  if v.tail then echo(mix,n,rate,v.tail*1.6,v.wet or .5) end
  -- Take away the tones that no speaker plays, and end in silence.
  local r,x0,y0=exp(-2*pi*30/rate),0,0
  local fade=floor(min(.05,.25*n/rate)*rate)
  for i=0,n-1 do
    local u=mix[i]
    y0=r*(y0+u-x0)
    x0=u
    mix[i]=fold>0 and y0 or y0*min(1,i/24)*min(1,(n-1-i)/fade)
  end
  -- The end of a loop blends into its start.
  n=n-fold
  for i=0,fold-1 do local u=i/fold mix[i]=mix[i]*sqrt(u)+mix[n+i]*sqrt(1-u) end
  local k=LOUD*(v.level or v.loud or 1)/loudness(mix,n,rate)
  local data,out=sample(n,rate)
  -- A peak bends before the limit, so no sound clips.
  for i=0,n-1 do out[i]=bend(mix[i]*k/.9)*.9*32000 end
  return data
end
function S.effect(name)
  seed(name)
  local v=specs[name]
  return v.len and voice(v) or layers(v)
end
-- A loop of foley.lua, three seconds of rain or wind, or six seconds of the far wind in a cave. The end blends into the start, so the loop has no gap.
function S.loop(kind)
  if foley.loops[kind] then seed(kind) return voice(foley.loops[kind]) end
  local rate=kind=='cave' and 5512 or 11025
  local n,fade=rate*(kind=='cave' and 6 or 3),floor(rate*.6)
  local raw=ffi.new('float[?]',n+fade)
  local low,slow,drop=0,0,0
  seed(kind)
  for i=0,n+fade-1 do
    local r=rand()
    if kind=='rain' then
      low,slow=low+(r-low)*.6,slow+(r-slow)*.06
      if rand()>.9986 then drop=.5 end
      drop=drop*.985
      raw[i]=(low-slow)*(.42+drop)
    elseif kind=='cave' then
      -- The air sings in a long way of stone: a narrow band that rises and falls, and a deep one below it.
      local u=i/n*2*pi
      local w=2*pi*(300+70*sin(u)+34*sin(3*u+1))/rate
      local a,b=low+w*slow,0
      b=slow+w*(r-a-.09*slow)
      low,slow=a,b
      drop=drop+(r-drop)*.05
      raw[i]=(slow*.13*(.55+.3*sin(u+.7)+.15*sin(2*u))+drop*.5)*.6
    else
      -- Two gusts fill one loop.
      low=low+(r-low)*.035 slow=slow+(low-slow)*.4
      raw[i]=slow*3.4*(.62+.38*sin(i/n*4*pi))
    end
  end
  local data,out=sample(n,rate)
  for i=0,n-1 do
    local v=raw[i]
    if i<fade then local u=i/fade v=v*u+raw[n+i]*(1-u) end
    out[i]=max(-1,min(1,v))*30000
  end
  return data
end
return S
