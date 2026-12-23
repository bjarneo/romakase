-- The bodies of a fight as numbers. The rules ask many times in one frame which bodies are near a place. A loop over the
-- tables of all creatures reads much memory, so this module keeps the place and the size of each body in arrays.
-- It draws nothing and takes no random numbers. Each loop goes over the bodies in the order of G.mobs.
local ffi=require 'ffi'
local C={}
local min,max,abs,sqrt=math.min,math.max,math.abs,math.sqrt

-- One layout -------------------------------------------------------------------------
-- The compiler writes its code for the layout of a table, and the layout comes from the order in which the fields arrive.
-- Creatures with other layouts need other code. A long fight then runs through long chains of tests, and the compiler
-- never comes to rest. So each body starts as a copy of one empty table that has room for all these fields.
-- A pack can add its own names before the first creature appears. A field that is not here works too, but it can be slower.
-- With more than 256 names the table has 512 places, so a field that is not here still finds a free one and moves no other.
C.fields={[[
  x y z hx hy fx fy r edge wide arm broad side side2 def look figure mob npc name boss pet spawner target angry angryT caller
  hp max cool think ai after wind pose poseT poseAt poseId poseMove moving flash root stun slow fear bind dead killed gone
  recoilX recoilY pushX pushY shove shoveX shoveY firm hop air lift tall shadow alpha extra hold depth2 flip beside
  poison poisonN poisonT bleed bleedN bleedT sunder sunderT sunderWord words wordsT hurtT blowT callT fallT throatT hail lull
  links limbs wyrm passes wedged deed deeds lastDeed waits ability back backT backTo calls met alert tagged hunt look2 look3 direct straight open wx wy run
  wayT wayX wayY creepT lostT lostX lostY homeT vain vainAt vainX vainY markX markY markT trapped outX outY crashT force boat
  champion danger metal halo heat flare feat featT known jump sprung volley phase raid follow stay summon escort bolted runX runY
  fighter arrows bowed bowedAt spared waited yield meek flee leaves calm steed under windA windH windR windT]],
  -- The hero shares the layout, because the same rules move and hurt him.
  [[hero style calling stam mana maxStam maxMana base stat skills mode pack gear bank bankGold gold load maxLoad fame honour
  spells spell quick arches towns story seals quests done kills pets stable deaths play bosses flags champions found form dirty
  ar slowBy block nimble fireproof sum boost fed bandage loose looseT swingT swingAt swung struck lunge step chain roll rollT rollX rollY
  fling gather casting fishing sneak shade mount mountPet want wantT lastHit lastFoe wardT wardHP swift venom night warned
  steeds tries burn burnN burnT vx vy wetT won worn seat sets pullBy pullT pace kneelT openX openY steedT]],
  -- The daemons, the Gloam and the beasts of the packs.
  [[awayX awayY hot hotT hotWord heart brave braveT dreadT glare glareT gloom inlight lightT lightsT seenT shown bright border
  flinchT lookT poundT chillT thaw sway slip slipT roof roofT ripe shook spoke orbs bite]],
  -- The flight. sky is the state of a creature that flies up to the hero, and the others belong to a steed in the air.
  'sky wings lean glide'}
-- The fields of a row in X.creatures.
C.traits={[[
  id name hp lo hi ar speed time reach sight gold side look size body tall force fly swim boat ghost dry stone dead folk shy lord boss lair
  title phases words looks deeds update can guard steps voice pitch step xp tame ride mount carries drops gear gifts split sleep light heat
  shot fire cold poison bleed sunder leech regen arrow breath call raise mend web slam under yield meek
  sheds harm torch sounds places peace joust accept accepts greets ignite relic view tune daemon gloam skyward lifeless]]}
-- A constructor with these names copies the whole layout in one step.
local function template(lists)
  local names={}
  for _,list in ipairs(lists) do for name in list:gmatch '%S+' do names[#names+1]=name..'=nil' end end
  return assert(loadstring('return {'..table.concat(names,',')..'}'))
end
local function copy(new,t)
  for k,v in pairs(t) do new[k]=v end
  return new
end
-- Return a body with the fields of t.
local body,row
function C.body(t) body=body or template(C.fields) return copy(body(),t) end
-- Return a row for X.creatures with the fields of t.
function C.kind(t) row=row or template(C.traits) return copy(row(),t) end

-- The arrays --------------------------------------------------------------------------
-- A body can move a little after its number was written, for example when another one pushes it. Each test therefore looks
-- SLACK tiles farther, and the exact rule then uses the table of the body. The result is the same as without the arrays.
local SLACK=.3
local size,n=0,0
local X,Y,R,E             -- The place, the reach for the rules of a crowd, and the reach for a shot.
local L                   -- The length of a body in links. The place of a wyrm is only its head, so each test must look at its links or limbs.
local LONG=1e9
local list,last           -- The table that the arrays show, and its last body.
local function grow(k)
  k=max(128,k*2)
  local function wider(old) local new=ffi.new('double[?]',k) if old then ffi.copy(new,old,size*8) end return new end
  X,Y,R,E,L=wider(X),wider(Y),wider(R),wider(E),wider(L)
  size=k
end
-- Two small bodies keep a distance of .84 tiles, and a large body keeps .3 tiles from its edge.
local function put(i,m)
  local long=m.links or m.limbs
  X[i],Y[i],R[i],E[i]=m.x,m.y,max(.26,m.r or .26)+.32+SLACK,long and LONG or (m.edge or .26)+.28+SLACK
  L[i]=long and LONG or 0
end
local function fill(mobs)
  list,n=mobs,#mobs
  last=mobs[n]
  if n>size then grow(n) end
  for i=0,n-1 do put(i,mobs[i+1]) end
end

-- Connect the loops with the rules of the game. hostile(a,b) and threat(m) decide who fights.
function C.rules(G,hostile,threat)
-- In a frame, the arrays follow each change. A test or a pack can call a rule at another time, and then they start again.
-- A body that leaves the list moves all bodies behind it, so the arrays also start again when another body has the last place.
local live=false
local function fresh()
  local mobs=G.mobs
  local count=#mobs
  if not live or mobs~=list or count<n or mobs[n]~=last then return fill(mobs) end
  if count>n then
    if count>size then grow(count) end
    for i=n,count-1 do put(i,mobs[i+1]) end
    n,last=count,mobs[count]
  end
end

-- Each creature takes its turn. A creature that appears in this frame gets its first turn in the next one.
function C.step(dt)
  live=true
  fill(G.mobs)
  for i=1,n do
    local mobs=G.mobs
    local m=mobs[i]
    if m and not m.dead then
      G.updateMob(m,dt)
      if mobs==list then X[i-1],Y[i-1]=m.x,m.y end
    end
  end
  local mobs=G.mobs
  local count=#mobs
  for i=count,1,-1 do if mobs[i].dead then table.remove(mobs,i) end end
  if #mobs<count then fill(mobs) end
end
-- The end of the rules that use the arrays.
function C.rest() live=false end

-- Return the closest enemy of a creature in the radius r. best and t are the distance and the body that it has already.
function C.nearest(m,r,best,t)
  fresh()
  local x,y,far=m.x,m.y,min(r,best)+SLACK
  for i=0,n-1 do
    if max(abs(X[i]-x),abs(Y[i]-y))<far+L[i] then
      local q=list[i+1]
      if q~=m then
        local a,b=G.touch(q,x,y)
        a,b=x-a,y-b
        local d=sqrt(a*a+b*b)
        if d<=r and d<best and hostile(m,q) and not (q.def.shy and not q.target and not m.pet) then best,t,far=d,q,d+SLACK end
      end
    end
  end
  return best,t
end
-- Turn a step away from the bodies around it, so that a crowd spreads out around its target.
function C.apart(m,dx,dy)
  fresh()
  local x,y,r=m.x,m.y,max(.26,m.r or .26)
  local length=sqrt(dx*dx+dy*dy)
  for i=0,n-1 do
    if max(abs(X[i]-x),abs(Y[i]-y))<r+R[i] then
      local q=list[i+1]
      if q~=m and not q.dead then
        local ax,ay=x-q.x,y-q.y
        local s=ax*ax+ay*ay
        if (m.wide or 0)+(q.wide or 0)==0 then if s<.7 and s>.0001 then local k=.55/s dx,dy=dx+ax*k,dy+ay*k end
        elseif m.r<=q.r and length>0 then
          -- The smaller body goes around a large one.
          local room=m.r+q.r+.3
          if s<room*room and s>.0001 then local d=sqrt(s) local k=3*length*(1-d/room)/d dx,dy=dx+ax*k,dy+ay*k end
        end
      end
    end
  end
  return dx,dy
end
-- A large body pushes the smaller ones out of its circle. push(m,q,pace,dt) moves one of them.
function C.shove(m,push,pace,dt)
  fresh()
  local x,y,r=m.x,m.y,m.r
  for i=0,n-1 do
    if max(abs(X[i]-x),abs(Y[i]-y))<r+R[i] then
      local q=list[i+1]
      if q~=m and not q.dead and q.r<r and (q.lift or 0)<=0 and not q.air and not q.jump and not (m.pet and q.npc) then
        push(m,q,pace,dt)
        X[i],Y[i]=q.x,q.y
      end
    end
  end
end
-- Return the first body that a shot touches and the link of a wyrm, or nil.
function C.hit(s)
  fresh()
  local x,y,friend=s.x,s.y,s.friend
  for i=0,n-1 do
    if max(abs(X[i]-x),abs(Y[i]-y))<E[i] then
      local m=list[i+1]
      local a,b,r,link=G.touch(m,x,y)
      if (a-x)^2+(b-y)^2<(r+.28)^2 and G.meets(s,m) then
        if not friend then if hostile(s.source,m) then return m,link end
        elseif not m.dead and m~=s.passed and not m.pet and m.side~='ally' and (threat(m) or m==s.target) then return m,link end
      end
    end
  end
end
end
return C
