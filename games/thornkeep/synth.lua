-- Write sounds and notes from small formulas. A background thread runs this file, so no frame waits for it.
local ffi=require 'ffi'
local S={}
local floor,sin,cos,tan,min,max,abs,exp,log,sqrt,pi=math.floor,math.sin,math.cos,math.tan,math.min,math.max,math.abs,math.exp,math.log,math.sqrt,math.pi
local RATE=22050
-- A layer holds: wave, start and end pitch, seconds, volume, delay, and a filter for noise.
local specs={
  move={{'sine',620,620,.03,.16}},select={{'square',520,780,.06,.1}},deny={{'square',180,120,.14,.13}},
  step={{'noise',0,0,.05,.13,0,.12}},hoof={{'noise',0,0,.05,.24,0,.1},{'sine',150,90,.05,.2}},
  swing={{'noise',0,0,.13,.26,0,.45,'swell'}},heavy={{'noise',0,0,.22,.4,0,.2,'swell'}},dodge={{'noise',0,0,.15,.2,0,.3,'swell'}},
  hit={{'noise',0,0,.07,.4,0,.35},{'sine',190,70,.11,.5}},block={{'square',920,900,.12,.12},{'square',1390,1360,.09,.09},{'noise',0,0,.03,.3,0,.8}},
  hurt={{'saw',240,110,.15,.26},{'noise',0,0,.08,.26,0,.25}},fall={{'noise',0,0,.2,.32,0,.12},{'sine',120,50,.2,.4}},fallbig={{'noise',0,0,.5,.5,0,.06},{'sine',90,30,.55,.7}},
  shoot={{'noise',0,0,.09,.25,0,.6,'swell'},{'saw',420,140,.08,.16}},bolt={{'sine',980,320,.2,.26},{'sine',1470,480,.16,.12}},burst={{'noise',0,0,.2,.35,0,.3},{'sine',240,60,.18,.35}},
  boom={{'noise',0,0,.45,.6,0,.1},{'sine',110,32,.45,.7}},cast={{'sine',330,660,.24,.17},{'sine',495,990,.24,.1,.04}},spell={{'sine',520,1040,.35,.18},{'sine',780,1560,.3,.12,.06}},
  heal={{'sine',523,523,.3,.17},{'sine',659,659,.3,.16,.08},{'sine',784,784,.4,.16,.16}},blink={{'sine',300,1800,.16,.2},{'sine',1800,500,.14,.14,.12}},fizzle={{'noise',0,0,.25,.24,0,.5},{'sine',400,90,.22,.2}},
  thunder={{'noise',0,0,1.1,.8,0,.05},{'noise',0,0,.12,.6,0,.7},{'sine',70,28,.9,.5}},growl={{'saw',88,58,.38,.3},{'saw',93,61,.38,.24}},breath={{'noise',0,0,.6,.5,0,.16,'swell'}},
  chop={{'noise',0,0,.05,.5,0,.3},{'sine',260,130,.08,.4}},mine={{'square',1250,1180,.09,.12},{'noise',0,0,.05,.5,0,.5}},pick={{'noise',0,0,.08,.2,0,.5},{'sine',500,760,.09,.16}},dig={{'noise',0,0,.16,.45,0,.12}},
  saw={{'noise',0,0,.14,.25,0,.55},{'noise',0,0,.14,.25,.18,.45}},anvil={{'square',1560,1540,.3,.1},{'sine',2340,2320,.35,.18},{'square',1560,1540,.3,.08,.22},{'sine',2340,2320,.35,.14,.22}},
  brew={{'sine',180,320,.12,.25},{'sine',220,380,.12,.25,.12},{'sine',200,420,.12,.25,.24}},sizzle={{'noise',0,0,.5,.22,0,.85}},coin={{'sine',1320,1320,.06,.2},{'sine',1980,1980,.18,.2,.05}},
  chest={{'saw',120,190,.22,.18},{'noise',0,0,.08,.3,.2,.2}},equip={{'noise',0,0,.06,.28,0,.4},{'square',700,560,.05,.07,.03}},drink={{'sine',300,520,.08,.25},{'sine',340,600,.08,.25,.12}},eat={{'noise',0,0,.06,.32,0,.3},{'noise',0,0,.06,.28,.13,.3}},
  rank={{'sine',659,659,.12,.2},{'sine',988,988,.3,.2,.1}},triumph={{'square',392,392,.14,.1},{'square',523,523,.14,.1,.13},{'square',659,659,.14,.1,.26},{'square',784,784,.5,.12,.39},{'sine',392,392,.5,.16,.39}},
  death={{'sine',330,110,1.1,.34},{'sine',247,82,1.2,.28,.1}},horn={{'saw',147,147,.5,.2},{'saw',220,220,.7,.2,.42}},mount={{'saw',260,420,.16,.14},{'saw',420,240,.2,.14,.15}},
  splash={{'noise',0,0,.3,.4,0,.35}},cast_line={{'noise',0,0,.12,.18,0,.6,'swell'},{'sine',420,300,.1,.2,.2}},bite={{'sine',880,440,.08,.3},{'sine',880,440,.08,.3,.12}},travel={{'sine',220,880,.7,.22},{'sine',330,1320,.7,.15,.05},{'noise',0,0,.7,.14,0,.3,'swell'}}
}
S.specs=specs
-- The voices of creatures. Each part of a family is a sound, such as wolf_call.
S.families=require 'voices'
require('more').each('voices',specs,S.families)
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
-- Each sound starts the noise at a number of its own, so it is the same sound in each game.
local noise=1
local function seed(name) noise=7 for i=1,#name do noise=(noise*31+name:byte(i))%2147483646+1 end end
local function rand() noise=(noise*16807)%2147483647 return noise/1073741823.5-1 end
local function sample(n,rate)
  local data=love.sound.newSoundData(n,rate,16,1)
  return data,ffi.cast('int16_t*',data:getFFIPointer())
end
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
  local over,fall,bend,snap,loose=l.over or one,l.fall or .02,l.bend or 1,l.snap or 0,l.loose or .5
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
local kinds={throat=throat,air=air,knock=knock}
local LOUD=.12             -- The loudness of a voice beside the hero.
local function voice(v)
  local rate=v.rate or 11025
  local n=floor((v.len+(v.tail or 0))*rate)
  local mix=ffi.new('float[?]',n)
  for _,l in ipairs(v) do
    local at=floor((l.at or 0)*rate)
    local m=min(n-at,floor((l.len or v.len-(l.at or 0))*rate))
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
    mix[i]=y0*min(1,i/24)*min(1,(n-1-i)/fade)
  end
  local k=LOUD*v.level/loudness(mix,n,rate)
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
-- Three seconds of rain or wind, or six seconds of the far wind in a cave. The end blends into the start, so the loop has no gap.
function S.loop(kind)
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
function S.note(kind,n)
  local freq=440*2^((n-69)/12)
  local len=kind=='bell' and 1.3 or kind=='bass' and .8 or kind=='drum' and .22 or kind=='kettle' and .7 or kind=='string' and .16 or .62
  local rate=(kind=='bass' or kind=='string') and 11025 or 16000
  local count=floor(rate*len)
  local data,out=sample(count,rate)
  local step=freq*2*pi/rate
  for i=0,count-1 do
    local u=i/count
    local p=i*step
    local v
    if kind=='harp' then v=(.7*sin(p)+.24*sin(p*2)+.1*sin(p*3))*min(1,i/50)*(1-u)^3
    elseif kind=='flute' then v=(.8*sin(p+.12*sin(i*.0021))+.14*sin(p*2)+.05*rand())*min(1,i/900)*(1-u)^1.4
    elseif kind=='bell' then v=(.6*sin(p)+.3*sin(p*2.76)*exp(-u*8)+.14*sin(p*5.4)*exp(-u*16))*min(1,i/30)*exp(-u*4)*(1-u)
    elseif kind=='horn' then v=(.5*sin(p)+.34*sin(p*2)+.22*sin(p*3)+.12*sin(p*4))*min(1,i/500)*(1-u)^1.6
    elseif kind=='bass' then v=(.8*sin(p)+.2*sin(p*2))*min(1,i/80)*(1-u)^2
    elseif kind=='kettle' then
      -- A large drum. The skin sounds higher in the moment of the blow, and the stick gives a short knock.
      local t=i/rate
      local q=p+freq*.5*2*pi*(1-exp(-t*30))/30
      v=(.62*sin(q)*exp(-t*4.5)+.34*sin(q*1.5)*exp(-t*7)+.2*sin(q*1.99)*exp(-t*9)+.12*sin(q*2.44)*exp(-t*13)+.5*rand()*exp(-t*190))*min(1,i/12)*min(1,(1-u)*6)
    elseif kind=='string' then
      -- A short stroke of a low string.
      v=0
      for k=1,9 do v=v+sin(p*k)/k*exp(-u*k*.45) end
      v=(.5*v+.06*rand()*(1-u)^4)*min(1,i/70)*(1-u)^1.3
    else v=(.8*sin(p*(1-u*.5))+.3*rand()*(1-u)^6)*(1-u)^3 end
    out[i]=max(-1,min(1,v))*30000
  end
  return data
end
return S
