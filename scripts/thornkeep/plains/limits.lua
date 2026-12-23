-- The looks of the pack that need more shapes than a group, and the winged tiger with a rider.
return function(kit)
  local check=kit.check
  -- One guest of the garden stands in a place, never a group.
  for _,id in ipairs{'garden_trader','garden_knight','garden_thief','stone_trader','stone_knight','stone_thief'} do kit.limits[id]=140 end
  local models,cast,hero=require 'models',require 'cast',require 'hero'
  local body=cast.mounts.winged_tiger
  check('the body of the mount winged_tiger',body)
  local o=hero.options{hero=true,style={skin=1,cut=1,hair=1,shirt=1},gear={}}
  o.mount=body
  local look=models.look('human',o)
  for _,act in ipairs{'takeoff','land'} do check('winged_tiger has the movement '..act,look.acts[act]) end
  -- Medusa keeps the pose of her gaze while the light is there.
  check('Medusa holds her gaze',models.look(cast.medusa.model,cast.medusa.o).acts.stare)
end
