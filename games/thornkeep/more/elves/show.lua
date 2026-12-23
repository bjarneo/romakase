-- What the scene of the isle shows for the pack elves: the song page in the wind, the light in the hand of the hero, the jar of wine,
-- the drops of light on the way of a beetle, and a leaf above the head of an elf who has something for the hero.
return function(A,G,kit)
  local World,P=require 'world',require 'places'
  local floor,sin,cos,min,max,pi=math.floor,math.sin,math.cos,math.min,math.max,math.pi
  local J,L=A.jobs,A.foes
  local ids
  local lit,warm,pageglow={150,205,255,40},{255,214,120,60},{240,230,190,26}
  local function put(draw,x,y,z,id,lift,depth,scale)
    local e=draw.temp()
    e.x,e.y,e.z,e.sprite,e.lift,e.scale=x,y,z,id,lift,scale
    if depth then e.depth2=x+y+depth end
    draw.push(e)
    return e
  end
  G.on('scene',function(scene,draw)
    local R=package.loaded.render
    if not R then return end
    ids=R.sprites
    local h,t=G.hero,G.time
    local jar=L.jar
    if jar and draw.visible(jar) then put(draw,jar.x,jar.y,jar.z,ids.i_strong_wine,1) end
    if not A.near(h) then return end
    local p=J.page
    if p and p.x then
      -- It lies and trembles, and in the air it swings from side to side.
      local air=p.air or 0
      local sway=air>0 and sin(t*7)*3 or sin(t*9)*(sin(t*1.3)>.4 and .8 or 0)
      if draw.visible(p) then
        put(draw,p.x+sway*.03,p.y-sway*.03,p.z,ids.i_song_page,air+1+(air>0 and sin(t*5)*3 or 0))
        draw.lamp(p.x,p.y,p.z+air+4,pageglow)
      end
    end
    if J.carry and not h.shade then
      local x,y=h.x+h.fx*.42-h.fy*.16,h.y+h.fy*.42+h.fx*.16
      local e=put(draw,x,y,h.z,ids.elf_light,22+sin(t*3)*1.6,.3)
      e.scale=.9+.08*sin(t*11)
      draw.lamp(x,y,h.z+24,lit)
      if (scene.hot or 0)<t and math.random()<.2 then G.burst(x,y,h.z+24,1,170,215,255,.4,{up=16,life=.7,fall=-8}) end
    end
    local inside=World.build[World.at(h.x,h.y)]
    -- A leaf turns above a person who has a reward or a new job.
    for i=1,#G.mobs do
      local m=G.mobs[i]
      -- A roof covers the note of a person in another house. The board and the map know him too.
      local b=m.npc and World.build[World.at(m.x,m.y)] or 0
      if m.npc and (b==0 or b==inside) and A.leafOf(m) and not m.sat and draw.visible(m) then
        local e=put(draw,m.x,m.y,m.z,A.leafOf(m)==2 and ids.i_leaf or ids.elf_note,m.tall+30+sin(t*2.4+i)*2,2)
        e.scale=.8
      end
    end
  end)
  -- 2 for a reward and 1 for a new job. The answer changes slowly, so it is kept for a moment.
  local state,stateT={},-1
  function A.leafOf(m)
    if G.time>=stateT or G.time<stateT-2 then
      stateT=G.time+.6
      for k in pairs(state) do state[k]=nil end
      if G.hero.flags.alvey_found then
        for i=1,#J.list do local q=J.list[i] local s=J.state(q) state[q.who]=s=='ready' and 2 or s=='open' and 1 or nil end
        local f=G.hero.flags
        if not f.elves_elder and not f.alvey_arch then state['Ithrene Goldbough']=1 elseif not f.alvey_arch and A.favour.level()>=2 then state['Ithrene Goldbough']=2 end
        if A.foal.ready() then state['Rowan Fleetfoot']=1 end
      end
    end
    return state[m.npc.name]
  end
end
