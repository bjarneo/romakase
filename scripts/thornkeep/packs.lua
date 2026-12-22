-- Run one part of each content pack that has a file in this folder.
-- The art script asks for ground, floors, walls, roofs and art. The world script asks for world, and the rules test asks for test.
-- before(i,name) runs first for each pack.
return function(part,kit,before)
  for i,name in ipairs(require('more').names) do
    local path='scripts/thornkeep/'..name..'.lua'
    local f=io.open(path)
    if f then
      f:close()
      local pack=dofile(path)
      if pack[part] then
        if before then before(i,name) end
        pack[part](kit)
      end
    end
  end
end
