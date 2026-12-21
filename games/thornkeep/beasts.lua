local M={}
-- Weapon, health multiplier, speed, attack delay, combat hint.
M.types={
  Orc={6,1,57,.48,'Sidestep the rush'},
  Archer={3,.74,48,.69,'Close the distance'},
  Ogre={2,1.7,32,.94,'Roll past the club'},
  Troll={10,1.28,46,.62,'Keep hitting to stop healing'},
  Ettin={15,1.65,38,.71,'Dodge both swings'},
  Spider={4,.74,78,.36,'Webs slow your steps'},
  Slime={4,.85,44,.54,'Splits into two'},
  Skeleton={19,.78,62,.46,'Rises once'},
  Lich={8,.9,35,.81,'Calls the dead'},
  Drake={14,1.13,52,.75,'Avoid the fire fan'},
  Golem={2,1.6,34,.85,'Specials break stone'},
  Daemon={24,1.36,58,.64,'Watch for fire marks'}
}
M.packs={
  {'Orc','Ogre','Archer','Slime','Troll','Spider'},
  {'Golem','Orc','Ettin','Archer','Ogre','Troll'},
  {'Spider','Slime','Lich','Skeleton','Troll','Orc'},
  {'Troll','Skeleton','Golem','Ettin','Archer','Drake'},
  {'Drake','Ogre','Daemon','Golem','Orc','Spider'},
  {'Daemon','Lich','Ettin','Skeleton','Drake','Troll'}
}
M.lords={'Troll','Ettin','Lich','Golem','Drake','Daemon'}
M.hunts={{'Spider','Ogre'},{'Troll','Golem'},{'Slime','Lich'},{'Ettin','Drake'},{'Daemon','Troll'},{'Drake','Daemon'}}
function M.pick(r,m,wave,i)
  return M.packs[r][(wave*2+i+m-4)%6+1]
end
function M.set(e,kind,small)
  local v=M.types[kind]
  e.kind,e.weapon,e.speed,e.delay=kind,v[1],v[3],v[4]
  e.hp=math.ceil(e.hp*(e.boss and 1 or v[2]))
  e.max,e.ability,e.small=e.hp,2.4,small
  e.scale=small and .68 or e.boss and 1.65 or e.captain and 1.25 or 1
  if kind=='Ogre' or kind=='Troll' or kind=='Ettin' or kind=='Golem' then e.scale=e.scale*1.24 end
end
return M
