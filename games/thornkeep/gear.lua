local gear = {}
gear.mounts={
  {name='Bay Horse',stage=0,speed=35,charge=465,cooldown=1.2,damage=.8,skill='Gallop',effect='Long charge through foes'},
  {name='Dire Wolf',stage=5,speed=45,charge=395,cooldown=.85,damage=1,skill='Pounce',effect='Fast charge recovery'},
  {name='War Boar',stage=10,speed=20,charge=375,cooldown=1.65,damage=1.1,skill='Gore',effect='Stun foes on impact'},
  {name='Nightmare',stage=20,speed=40,charge=445,cooldown=1.5,damage=1.6,skill='Soul Ride',effect='Heal 3 per foe struck'}
}
gear.regions = {
  {'BRIAR VALE','THE STAG','sky','The levy took our grain. Break their toll gate.'},
  {'COPPER PASS','CINDER MAUL','sunset','The smiths hide a seal in the pass.'},
  {'NIGHT FEN','WIDOW WIND','moon','Follow the marsh lights to the lost patrol.'},
  {'FROSTMARK','THE WHITE PIKE','sky','Free the north road before the first snow.'},
  {'ASH WALL','EMBER FANG','sunset','The last garrison guards a burning bridge.'},
  {'THORNKEEP','THE HOLLOW KING','moon','Join the seals. End the reign of thorns.'}
}
gear.missions = {'CLEAR THE ROAD','GUARD THE CRYSTAL','HUNT THE CAPTAINS','BREAK THE SIEGE','CLAIM THE SEAL'}
gear.moves = {'WHIRLWIND','DOUBLE STRIKE','STUN','PIERCE','VOLLEY','SIPHON'}
gear.effects = {'Sweep both sides','Two hits at once','Interrupt and stun','Strike through ranks','Fire five arrows','Steal health'}
-- Name, silhouette, power, recovery time, reach, special move.
gear.weapons = {
  {'Broadsword','sword',17,.42,47,1}, {'War Hammer','hammer',30,.72,46,3},
  {'Bow','bow',14,.5,235,5}, {'Kryss','knife',9,.21,31,4},
  {'Katana','sword',13,.29,43,2}, {'Battle Axe','axe',27,.59,44,6},
  {'Spear','spear',16,.41,67,3}, {'Crossbow','cross',26,.78,260,4},
  {'Bardiche','axe',26,.61,60,3}, {'Mace','mace',19,.41,39,6},
  {'Scimitar','sword',15,.32,44,1}, {'War Fork','fork',16,.38,56,2},
  {'Double Axe','double',28,.56,46,1}, {'Composite Bow','bow',16,.44,248,5},
  {'Maul','hammer',35,.71,48,3}, {'Dagger','knife',10,.19,32,6},
  {'Halberd','axe',32,.67,64,1}, {'Heavy Crossbow','cross',38,.92,290,5},
  {'Viking Sword','sword',24,.47,49,3}, {'Pike','spear',21,.48,75,4},
  {'Lance','spear',31,.65,78,2}, {'War Mace','mace',25,.46,45,3},
  {'Repeating Crossbow','cross',11,.25,220,2}, {'Executioner Axe','double',36,.65,52,6}
}
-- Armor trades speed for damage reduction. Each row also defines a sprite palette.
gear.armor = {
  {'Leather',5,121,'733747','bc6243','ffa95d'},
  {'Studded',11,113,'30425b','39898a','95e9bb'},
  {'Ringmail',17,106,'483363','9853a4','ffc2de'},
  {'Chainmail',23,100,'35417a','668dd1','b3e8ff'},
  {'Plate',30,92,'444269','91abc9','edffff'},
  {'Dragon Scale',36,87,'781f47','df4140','ffb840'}
}
gear.charms = {'Ruby: +25 health','Opal: fast focus','Jade: heal on kills','Onyx: +15 damage pct','Pearl: +2 potions','Amber: swift rolls'}
return gear
