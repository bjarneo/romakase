-- The limits of The Winterway for the speed of the handheld. The test puts 38 figures with rings and bars into each view, which is more than
-- the 14 fighters and the 2 queens of a battle. This part adds the market on the bridge, the mist of the waterfall and three open gazes.
return function(kit)
  local World,D=kit.World,kit.D
  local P=World.places.winterway
  local row=World.places.dungeons[P.cave]
  for _,p in ipairs(P.stalls) do World.set(p[1],p[2],D.things.stall.id) end
  World.set(P.flag[1],P.flag[2],D.things.winter_flag_peace.id)
  local MOST=6+3*13            -- The pictures of the mist, and the bands and the lights of one gaze for each Deep Eye.
  local list
  kit.dense[#kit.dense+1]=function(scene,x,y)
    if not list then
      list={}
      for i=1,MOST do list[i]={sprite=require('render').sprites.halo} scene.count=scene.count+1 scene.list[scene.count]=list[i] end
    end
    local here=World.level(x,y)==row
    for i,e in ipairs(list) do
      -- Away from the cave they stand outside of the view, and the renderer leaves them out.
      e.x,e.y=x+math.cos(i*2.4)*(1+i*.1)+(here and 0 or 400),y+math.sin(i*2.4)*(1+i*.1)
      e.z,e.depth=World.z(x,y),e.x+e.y
    end
  end
end
