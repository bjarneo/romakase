-- Run one part of each content pack that has a file in this folder. Return the number of packs that ran.
-- The art script asks for ground, floors, walls, roofs and art, and the world script asks for world.
-- The rules test asks for test, and for limits before it checks the speed.
-- before(i,name) runs first for each pack. Without a kit, only before runs. With a name, only this pack runs.
return function(part,kit,before,only)
  local n=0
  for i,name in ipairs(require('more').names) do
    local path='scripts/thornkeep/'..name..'.lua'
    local f=(not only or only==name) and io.open(path)
    if f then
      f:close()
      local pack=dofile(path)
      if pack[part] then
        n=n+1
        if before then before(i,name) end
        if kit then pack[part](kit) end
      end
    end
  end
  return n>0 and n
end
