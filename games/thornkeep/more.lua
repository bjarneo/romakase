-- The content packs. A pack is one file in the folder more. It adds its rows and its code to the tables of the game.
-- A save holds the numbers of mounts, caves and arches, so a new pack goes to the end of the list.
local M={}
M.names={'gryphon','giants','necks','arsenal','sea','wyrm','ship','eastfolk','daemons','armoury','twofolk','mounts','steeds','northfolk','alvey','cloth','gloam','southland','southfolk','captain','silk','wildtales','herds','hatchling','wyrms','hoard','firstflame','greatfoes','peoples','weaver','winterway','wings','elves','norse','greek','firstfire','drakes','plains','east','root','reedfolk','sails','longhunt','runes'}
for i,name in ipairs(M.names) do M[i]=require('more.'..name) end
-- Each module of the game calls this once, when its own tables are ready. part is the name of a function in the pack.
function M.each(part,...)
  for _,pack in ipairs(M) do if pack[part] then pack[part](...) end end
end
return M
