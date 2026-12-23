-- Each mount that flies carries a rider through the movements of a flight. The shapes of the gryphons count as the ones of other mounts.
return function(kit)
  local check=kit.check
  local models,cast,hero=require 'models',require 'cast',require 'hero'
  for _,name in ipairs{'gryphon','gryphon_white','dragon_mount_fire','dragon_mount_frost','dragon_mount_storm','dragon_mount_bog'} do
    local body=cast.mounts[name]
    check('the body of the mount '..name,body)
    local o=hero.options{hero=true,style={skin=1,cut=1,hair=1,shirt=1},gear={}}
    o.mount=body
    local look=models.look('human',o)
    for _,act in ipairs{'takeoff','land'} do check(name..' has the movement '..act,look.acts[act]) end
  end
end
