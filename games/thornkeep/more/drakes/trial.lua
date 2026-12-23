-- The scenes of the speed test and of the pictures: Eldorm with two drakes and a hero in the air above them, and Eldorm on foot.
return function(T,P)
  local function rise(h,mount)
    local A=require('more.wings').air
    local World=require 'world'
    h.mount,h.mountPet,h.dirty=mount,nil,true
    A.free=true
    local z=World.z(h.x,h.y)
    h.wings={s='air',t=0,a=0,v=10,om=0,vz=0,alt=z+A.HIGH,gz=z,burst=0,beat=0,look=0,peak=0,x=h.x,y=h.y}
    h.air=A.HIGH
  end
  T.scene('dragons','Eldorm in his last phase, two drakes in the air and a hero above them',function()
    local G,World,X=require 'game',require 'world',require 'data'
    local A=require('more.wings').air
    local q=World.places.drakes.lairs[4]
    local h=T.go(q.x+5,q.y+5)
    T.hour(20) T.weather 'clear' T.alone()
    G.spawnT=1e9
    rise(h,X.creatures.drake.ride)
    h.max,h.hp=1e6,1e6
    local e=G.spawn('eldorm',q.x,q.y,{target=h,alert=1e9,hp=4e5,max=4e6})
    e.phase=3
    for i,id in ipairs{'drake','squall_drake'} do local m=G.spawn(id,h.x+3*i,h.y-4,{target=h,alert=1e9,hp=1e6,max=1e6}) A.lift(m) end
    local a,at=0,1
    return function(t)
      h.stam=h.maxStam e.target,e.alert=h,60
      a=math.atan2(h.y-q.y,h.x-q.x)+.9
      local dx,dy=q.x+math.cos(a)*6-h.x,q.y+math.sin(a)*6-h.y
      T.walk(math.floor(math.atan2(dy,dx)/(math.pi/4)+.5)%8)
      if t>at then at=t+2 G.attack() end
    end
  end)
  T.scene('dragonfoot','Vetra on her ice and a hero on foot',function()
    local G,World=require 'game',require 'world'
    local q=World.places.drakes.lairs[3]
    local h=T.go(q.x+3,q.y+3)
    T.hour(12) T.weather 'clear' T.alone()
    G.spawnT=1e9
    h.max,h.hp=1e6,1e6
    local e=G.spawn('white_elder',q.x,q.y,{target=h,alert=1e9,hp=4e5,max=4e6})
    e.phase=3
    return T.fight()
  end)
end
