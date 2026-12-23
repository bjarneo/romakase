-- The scenes of the speed test: a flight over the thickest forest and a town, and the heaviest rider on a young dragon in a storm.
return function(T,P)
  local A=P.air
  -- Give the hero the piece with the most shapes for each part of his body. Return the shapes of the pair.
  local function load(h,mount)
    local X,H,Models=require 'data',require 'hero',require 'models'
    local function shapes() return Models.look('human',H.options(h,mount)).shapes end
    local names={}
    for id,d in pairs(X.items) do if d.slot and not (d.slot=='weapon' and d.hands==2) then names[#names+1]=id end end
    table.sort(names)
    for _,slot in ipairs{'body','legs','over','hands','feet','cloak','head','weapon','shield'} do
      local best,most
      for _,id in ipairs(names) do if X.items[id].slot==slot then
        h.gear[slot]={id=id,mat='ember',n=1,marks={fire=10}}
        local n=shapes()
        if not most or n>most then best,most=h.gear[slot],n end
      end end
      h.gear[slot]=best
    end
    h.dirty=true
    local n=shapes()
    -- The search leaves much waste, and the scene must not pay for it.
    collectgarbage() collectgarbage()
    return n
  end
  -- Put the hero in the heaviest gear on a steed in the air.
  local function rise(x,y,mount,record)
    local G,World,X=require 'game',require 'world',require 'data'
    local h=T.go(x,y)
    h.x,h.y=x,y
    h.mount,h.mountPet,h.dirty=mount,record,true
    T.note(('the rider and his steed have %d shapes'):format(load(h,mount)))
    -- No wound ends the flight, and no border stops it.
    A.free=true
    h.max,h.hp=1e6,1e6
    local z=World.z(x,y)
    h.wings={s='air',t=0,a=0,v=12,om=0,vz=0,alt=z+A.HIGH,gz=z,burst=0,beat=0,look=0,peak=0,x=x,y=y}
    h.air=A.HIGH
    return h
  end
  -- Lead the flyer from place to place, with a burst from time to time.
  local function tour(list,each)
    local k,at=1,2
    return function(t)
      local h=require('game').hero
      h.stam=h.maxStam
      local dx,dy=list[k][1]-h.x,list[k][2]-h.y
      if dx*dx+dy*dy<30 then k=k%#list+1 return end
      T.walk(math.floor(math.atan2(dy,dx)/(math.pi/4)+.5)%8)
      if t>at then at=t+2.6 T.tap('x') if each then each(t) end end
    end
  end
  T.scene('flight','a flight over the Elder Weald and Alderglen with two harpies',function()
    local G=require 'game'
    local h=rise(170,372,require('data').creatures.gryphon.ride)
    T.hour(10) T.weather 'cloudy'
    for i=1,2 do local m=G.spawn('harpy',h.x+3*i,h.y-3,{target=h,alert=1e9,hp=1e6,max=1e6}) A.lift(m) end
    return tour({{154,358},{138,318},{112,330},{128,356},{170,372}},function() G.attack() end)
  end)
  T.scene('dragonflight','the heaviest rider on a young dragon over Cloudstair in a storm',function()
    local X=require 'data'
    -- No pack sells the young dragon yet, so the scene has a row of its own.
    local n
    for i,q in ipairs(X.mounts) do if q.id=='dragon_mount_storm' then n=i end end
    if not n then n=#X.mounts+1 X.mounts[n]={id='dragon_mount_storm',name='Young Dragon',speed=1.6,air=true,fly=P.fly{},mob='gryphon'} end
    rise(690,262,n)
    T.hour(20) T.weather 'storm'
    return tour{{702,250},{684,236},{668,252},{690,270}}
  end)
end
