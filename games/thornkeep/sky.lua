-- The sky: the hour, the light of the day, and the weather of each land.
local S={}
local floor,min,max,sin,pi,rnd=math.floor,math.min,math.max,math.sin,math.pi,math.random
S.DAY=1440               -- Minutes in a day. One second of play is 1.5 minutes.
S.YEAR=48                -- Days in a year. The first day is the first day of spring.

-- The sun ----------------------------------------------------------------------
-- Return the hours of sunrise and sunset. A summer day has 16 hours of sun and a winter day has 10.
function S.sun(clock)
  local k=sin(floor(clock/S.DAY)/S.YEAR*2*pi)
  return 6-1.5*k,19+1.5*k
end
-- Return the same moment of a day with sunrise at 6 and sunset at 19. The light and the night follow this hour.
function S.solar(clock)
  local h,rise,set=(clock/60)%24,S.sun(clock)
  if h<rise then return h*6/rise elseif h<set then return 6+(h-rise)*13/(set-rise) end
  return 19+(h-set)*5/(24-set)
end
function S.night(clock) local h=S.solar(clock) return h<5.5 or h>20.5 end
-- The colour of the light at each hour. The light between two rows is a mix of both.
local hours={
  {0,.24,.28,.49},{4.2,.24,.28,.49},    -- Night
  {5.2,.45,.42,.60},                    -- First light
  {6.2,.92,.73,.68},                    -- Sunrise
  {7.4,1,.90,.77},                      -- Morning
  {9.5,1,1,1},{15.5,1,1,1},             -- Day
  {17.4,1,.92,.76},                     -- Late sun
  {18.7,.98,.74,.55},                   -- Sunset
  {19.7,.68,.54,.66},                   -- Dusk
  {21,.36,.37,.58},                     -- Last light
  {22.2,.24,.28,.49},{24,.24,.28,.49}}
-- Write the light of this moment to out as red, green and blue from 0 to 1.
function S.light(clock,w,out)
  local h=S.solar(clock)
  local i=2
  while hours[i][1]<h and hours[i+1] do i=i+1 end
  local a,b=hours[i-1],hours[i]
  local u=(h-a[1])/(b[1]-a[1])
  local r,g,bl=a[2]+(b[2]-a[2])*u,a[3]+(b[3]-a[3])*u,a[4]+(b[4]-a[4])*u
  -- Clouds take the colour from the sun.
  local m=(r+g+bl)/3
  local k=w.grey*.7
  out[1],out[2],out[3]=(r+(m-r)*k)*w.sky,(g+(m-g)*k)*w.sky,min(1,(bl+(m-bl)*k)*w.sky*(1+.05*w.grey))
  -- Some lands have a light of their own.
  local q=w.tone
  local d=max(0,min(1,(m-.34)/.5))
  for c=1,3 do out[c]=min(1,out[c]*(q[c+3]+(q[c]-q[c+3])*d)) end
end

-- The weather ------------------------------------------------------------------
-- sky dims the light and grey takes its colour. last holds the shortest and the longest time in seconds.
S.kinds={
  clear={sky=1,grey=0,cloud=0,mist=0,wind=.3,last={120,300}},
  cloudy={sky=.96,grey=.35,cloud=.42,mist=0,wind=.8,last={80,180}},
  rain={sky=.8,grey=.7,cloud=.12,mist=.1,wind=.7,fall='rain',power=1,last={80,200},text='Rain begins to fall.',ends='The rain stops.'},
  storm={sky=.62,grey=.85,cloud=.12,mist=.12,wind=2,fall='rain',power=2.2,last={55,120},text='A storm breaks over the land.',ends='The storm passes.'},
  mist={sky=.95,grey=.5,cloud=0,mist=.62,wind=.1,last={80,180},text='Mist rises from the ground.',ends='The mist lifts.'},
  snow={sky=.93,grey=.5,cloud=.1,mist=.06,wind=.5,fall='snow',power=1,last={100,240},text='Snow begins to fall.',ends='The snow stops.'},
  blizzard={sky=.82,grey=.8,cloud=0,mist=.42,wind=2.2,fall='snow',power=2.6,last={50,110},text='A blizzard sweeps in.',ends='The blizzard passes.'},
  ash={sky=.78,grey=.4,cloud=.1,mist=.12,wind=.6,fall='ash',power=1,last={100,240},text='Ash drifts down from the sky.',ends='The ash settles.'},
  dust={sky=.93,grey=0,cloud=0,mist=.46,wind=1.9,fall='dust',power=1,last={50,110},text='The wind lifts the sand.',ends='The sand settles.'}}
-- The weather of each land. A higher number makes a kind more common.
local lands={
  {'clear',5,'cloudy',3,'rain',3,'storm',1,'mist',1},      -- Briar Vale
  {'clear',4,'cloudy',4,'rain',2,'storm',2,'mist',1},      -- Copper Pass
  {'clear',1,'cloudy',2,'rain',3,'storm',1,'mist',5},      -- Night Fen
  {'clear',3,'cloudy',2,'snow',5,'blizzard',2},            -- Frostmark
  {'clear',2,'cloudy',2,'ash',5},                          -- Ash Wall
  {'cloudy',3,'rain',2,'storm',2,'mist',3},                -- The Blight
  {'clear',4,'cloudy',3,'rain',3,'storm',1,'mist',2},      -- Elder Weald
  {'clear',6,'cloudy',1,'dust',3},                         -- Amber Reach
  {'clear',4,'cloudy',3,'rain',3,'storm',2,'mist',1},      -- Gull Shore
  {'clear',1,'cloudy',3,'storm',2,'ash',4},                -- Sunder Isle
  {'clear',5,'cloudy',2,'rain',3,'storm',1},               -- Lantern Isles
  {'clear',5,'cloudy',2,'rain',2,'storm',1}}               -- Pearl Cay
local towns={1,2,3,4,5,7,8,9}
-- The light of a land as six factors: red, green and blue of the day, then of the night. The packs add a row for each new land.
S.tones={}
local plain={1,1,1,1,1,1}
-- What falls in the lands of the packs. S.falls[kind.fall]=function(rect,w,h,power,time,x,y,wind) draws it with rect(x,y,w,h,r,g,b,a).
-- x and y are the way of the ground on the screen, with the wind in x. The colours and the alpha run from 0 to 255.
S.falls={}
require('more').each('sky',S,lands,towns)
local function fits(land,kind) local l=lands[land] for i=1,#l,2 do if l[i]==kind then return true end end end
-- Return the land of a region. A dungeon has no weather of its own.
function S.land(region) return lands[region] and region or towns[region-100] end
local function change(w)
  local l,total=lands[w.land],0
  for i=1,#l,2 do if l[i]~=w.kind then total=total+l[i+1] end end
  local k,kind=rnd()*total,nil
  for i=1,#l,2 do if l[i]~=w.kind and k>=0 then kind,k=l[i],k-l[i+1] end end
  local q=S.kinds[kind]
  w.kind,w.t=kind,q.last[1]+rnd()*(q.last[2]-q.last[1])
  return q
end
-- Show the weather at once, without the slow start.
local function settle(w)
  local q=S.kinds[w.kind]
  w.sky,w.grey,w.cloud,w.mist,w.wind=q.sky,q.grey,q.cloud,q.mist,q.wind
  w.show,w.power,w.sand=q.fall,q.power or 0,(w.kind=='dust' or q.sand) and 1 or 0
  local tone=S.tones[w.land] or plain
  for c=1,6 do w.tone[c]=tone[c] end
end
function S.new()
  local w={kind='clear',t=30+rnd()*50,land=1,tone={1,1,1,1,1,1}}
  settle(w)
  return w
end
-- The hero slept. Another weather is there after some hours.
function S.pass(w) change(w) settle(w) end
-- The hero arrives in another land. What still falls from the sky of the old land stays behind.
function S.arrive(w,region)
  local land=S.land(region) or w.land
  if land==w.land then return end
  w.land=land
  if not fits(land,w.kind) then change(w) end
  settle(w)
end
-- Return the name of the sign for this moment.
function S.sign(w,clock)
  -- A kind of a pack can use the sign of an older kind.
  local kind=S.kinds[w.kind].sign or w.kind
  if kind=='clear' or kind=='cloudy' and S.night(clock) then return kind=='cloudy' and 'dim' or S.night(clock) and 'moon' or 'sun' end
  return kind
end
function S.save(w) return {kind=w.kind,t=floor(w.t),land=w.land} end
function S.load(w,s)
  if type(s)~='table' or not lands[s.land] or not S.kinds[s.kind] or type(s.t)~='number' or s.t~=s.t then return end
  w.kind,w.t,w.land=s.kind,max(5,min(300,s.t)),s.land
  settle(w)
end
local function near(a,b,d) return a<b and min(b,a+d) or max(b,a-d) end
-- Move the weather on. Return a line of text when a new weather starts.
function S.update(w,dt,region)
  w.t=w.t-dt
  local land=S.land(region) or w.land
  if land~=w.land then
    w.land=land
    -- Snow does not follow the hero into the desert.
    if not fits(land,w.kind) then w.t=min(w.t,4) end
  end
  local text
  if w.t<=0 then
    local old=S.kinds[w.kind]
    local q=change(w)
    if q.fall and q.fall==old.fall and q.power<old.power then text=old.ends else text=q.text or old.ends end
  end
  local q=S.kinds[w.kind]
  local d=dt*.1
  -- The haze of a sandstorm is yellow from its start until it is gone. Set the colour before the haze grows.
  local sand=(w.kind=='dust' or q.sand) and 1 or 0
  if w.mist==0 then w.sand=sand elseif sand==1 or q.mist>0 then w.sand=near(w.sand,sand,d*2) end
  w.sky,w.grey,w.cloud,w.mist=near(w.sky,q.sky,d*.6),near(w.grey,q.grey,d),near(w.cloud,q.cloud,d*.6),near(w.mist,q.mist,d*.8)
  w.wind=near(w.wind,q.wind,d*2.5)
  local tone=S.tones[land] or plain
  for c=1,6 do w.tone[c]=near(w.tone[c],tone[c],d) end
  -- One kind of fall ends before another one starts.
  if w.show and w.show~=q.fall then w.power=max(0,w.power-dt*.3) if w.power==0 then w.show=nil end
  elseif q.fall then w.show,w.power=q.fall,near(w.power,q.power,dt*.25) end
  return text
end
return S
