-- Write sounds and notes from small formulas. A background thread runs this file, so no frame waits for it.
local ffi=require 'ffi'
local S={}
local floor,sin,min,max,exp,pi=math.floor,math.sin,math.min,math.max,math.exp,math.pi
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
require('more').each('voices',specs)
local noise=1
local function rand() noise=(noise*16807)%2147483647 return noise/1073741823.5-1 end
function S.effect(name)
  local layers=specs[name]
  local len=0
  for _,l in ipairs(layers) do len=max(len,(l[6] or 0)+l[4]) end
  local n=floor(len*RATE)
  local data=love.sound.newSoundData(n,RATE,16,1)
  local out=ffi.cast('int16_t*',data:getFFIPointer())
  local mix=ffi.new('float[?]',n)
  for _,l in ipairs(layers) do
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
-- Three seconds of rain or wind. The end blends into the start, so the loop has no gap.
function S.loop(kind)
  local rate=11025
  local n,fade=rate*3,floor(rate*.6)
  local raw=ffi.new('float[?]',n+fade)
  local low,slow,drop=0,0,0
  for i=0,n+fade-1 do
    local r=rand()
    if kind=='rain' then
      low,slow=low+(r-low)*.6,slow+(r-slow)*.06
      if rand()>.9986 then drop=.5 end
      drop=drop*.985
      raw[i]=(low-slow)*(.42+drop)
    else
      -- Two gusts fill one loop.
      low=low+(r-low)*.035 slow=slow+(low-slow)*.4
      raw[i]=slow*3.4*(.62+.38*sin(i/n*4*pi))
    end
  end
  local data=love.sound.newSoundData(n,rate,16,1)
  local out=ffi.cast('int16_t*',data:getFFIPointer())
  for i=0,n-1 do
    local v=raw[i]
    if i<fade then local u=i/fade v=v*u+raw[n+i]*(1-u) end
    out[i]=max(-1,min(1,v))*30000
  end
  return data
end
function S.note(kind,n)
  local freq=440*2^((n-69)/12)
  local len=kind=='bell' and 1.3 or kind=='bass' and .8 or kind=='drum' and .22 or .62
  local rate=kind=='bass' and 11025 or 16000
  local count=floor(rate*len)
  local data=love.sound.newSoundData(count,rate,16,1)
  local out=ffi.cast('int16_t*',data:getFFIPointer())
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
    else v=(.8*sin(p*(1-u*.5))+.3*rand()*(1-u)^6)*(1-u)^3 end
    out[i]=max(-1,min(1,v))*30000
  end
  return data
end
return S
