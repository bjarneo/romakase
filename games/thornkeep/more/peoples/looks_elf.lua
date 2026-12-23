-- The elves. Each trade has a look of its own. A look with a number at its end is another person of the same trade.
return function(add,C)
  local pale,fair,warm,brown,dark=0xf4dcc8,0xe8bf9c,0xcf9a6c,0x96623e,0x64402c
  local silver,copper,black,gold,ash=0xdfe4f0,0xc4622c,0x322838,0xf0d890,0xb8a890
  -- A new look takes the place of a stand-in with the same name. A name with an underscore and a number is one of the others.
  local function elf(name,o,w,h) add(name,'elf',o,w or 44,h or 50) return o end
  local function other(name,as,o)
    local c=C[name]
    elf(as,o,c.w,c.h)
    c.others=c.others or {}
    c.others[#c.others+1]=as
  end
  elf('elf_elder',{skin=pale,hair=silver,style='flow',long=16,armor='elfgown',armorc=0xf2f4ec,armorf=0xe0bc5c,mantle='leafcloak',mantlec=0x9ab8a0,helm='branchcrown',weapon='staff',shape='elf_staff',metal=0x9af4c4,k=1.05})
  elf('elf_smith',{man=true,skin=dark,hair=black,style='knot',ribbon=0xd8843a,wide=1.14,arm=1.2,shirt=0xe8dcc0,sleeve=dark,fore=dark,apron=0xb87844,shins='trousers',shinsc=0x4a5a4a,feet='softboots',weapon='mace',shape='forge_hammer',metal=0xc4d0dc,k=1.02})
  elf('elf_bowyer',{man=true,skin=warm,hair=copper,style='half',armor='elftunic',armorc=0x4f8a4a,shins='trousers',shinsc=0x5a4a34,feet='softboots',weapon='bow',shape='elf_bow',metal=0xc08a4a})
  elf('elf_weaver',{skin=brown,hair=black,style='plait',armor='elfgown',armorc=0x3f8f8a,armorf=0xf0d890,weave='motif',rest='clasp'})
  other('elf_weaver','elf_weaver_2',{skin=pale,hair=copper,style='plait',ribbon=0x8fc06a,armor='elfgown',armorc=0xb8502c,armorf=0xf0c868,weave='motif',rest='clasp'})
  elf('elf_herbalist',{skin=warm,hair=ash,style='flow',long=11,armor='elfgown',armorc=0x9cc478,armorf=0xf4f0dc,short=true,helm='flowercrown',helmc=0xe87a9a,basket=true})
  elf('elf_scholar',{man=true,skin=fair,hair=silver,style='half',long=11,armor='finerobe',armorc=0x34508a,armorf=0xe4ecf4,book=0x8a3a4a,rest='clasp',ribbon=0xe4ecf4})
  elf('elf_innkeeper',{skin=fair,hair=copper,style='knot',long=10,ribbon=0x8fc06a,armor='longdress',armorc=0xc87a34,armorf=0xf4e4b8,apron=0xf4ecd8,rest='clasp'})
  elf('elf_stable',{man=true,skin=brown,hair=ash,style='knot',long=8,armor='vest',armorc=0x8a5a34,shirt=0xe0d4b0,sleeve=brown,fore=brown,shins='trousers',shinsc=0x6a7a4a,feet='highboots',feetc=0x5a3a28})
  elf('elf_ferry',{man=true,skin=warm,hair=silver,style='knot',long=11,armor='elftunic',armorc=0x7ab4c8,armorf=0xf4f0dc,sleeve=warm,shins='trousers',shinsc=0xd8cca8,pole=true})
  elf('elf_guard',{man=true,skin=fair,hair=gold,style='flow',armor='leafmail',shins='trousers',shinsc=0x3a5a48,feet='softboots',mantle='leafcloak',mantlec=0x2f7a50,helm='leafhelm',weapon='bow',shape='elf_bow',metal=0xe4d8b0,quiver=true,k=1.03})
  other('elf_guard','elf_guard_2',{skin=dark,hair=silver,style='flow',armor='leafmail',shins='trousers',shinsc=0x3a5a48,feet='softboots',mantle='leafcloak',mantlec=0x2f7a50,helm='leafhelm',weapon='bow',shape='elf_bow',metal=0xe4d8b0,quiver=true,k=1.03})
  elf('elf_guard_blade',{skin=brown,hair=silver,style='flow',armor='leafmail',armorc=0xe0e8ec,armorf=0xd8843a,under=0x8a3a24,shins='trousers',shinsc=0x5a3428,feet='softboots',mantle='leafcloak',mantlec=0xc8642c,helm='leafhelm',helmc=0xe0e8ec,helmf=0xd8843a,weapon='sword',shape='leaf_blade',metal=0xd0e8e0,shield=0xc8642c,k=1.02})
  elf('elf_child',{skin=fair,hair=copper,style='flow',long=7,armor='elftunic',armorc=0x9ac85a,shins='trousers',shinsc=0x7a6440,age=2,head=1.18,k=.76,leaves=0x6fb04a})
  other('elf_child','elf_child_2',{skin=brown,hair=black,style='knot',long=6,ribbon=0xf0c040,armor='longdress',armorc=0xe8a83a,armorf=0xf8f0d8,age=1,head=1.28,k=.68})
  other('elf_child','elf_child_3',{skin=pale,hair=silver,style='half',long=9,armor='elftunic',armorc=0x7a9ad8,armorf=0xf4f0dc,shins='trousers',shinsc=0x5a5a72,feet='softboots',age=3,head=1.08,k=.87})
  elf('elf_singer',{skin=pale,hair=gold,style='flow',long=16,armor='elfgown',armorc=0x8fb4e4,armorf=0xf4f0dc,helm='leafband',harp=true,rest='clasp'})
  other('elf_singer','elf_singer_2',{man=true,skin=dark,hair=silver,style='half',armor='finerobe',armorc=0x7a3a5a,armorf=0xf0c868,helm='leafband',harp=0xe8dcc0,rest='clasp'})
  elf('elf_gardener',{skin=warm,hair=black,style='half',long=9,armor='leafgown',armorc=0xc89a3a,armorf=0x7a4a2c,sleeve=0xf0e4c4,leaves=0xd8642c,basket={0xe8d050,0xd86a3a,0x9ad06a}})
  other('elf_gardener','elf_gardener_2',{skin=pale,hair=ash,style='plait',armor='leafgown',armorc=0x7ab05a,armorf=0xf0e4c4,sleeve=0xf0e4c4,leaves=0x5a9a4a,flute=true})
  elf('elf_hunter',{man=true,skin=brown,hair=gold,style='flow',long=9,armor='elftunic',armorc=0x7a8a44,armorf=0xe0a84a,shins='trousers',shinsc=0x4a3a2a,feet='softboots',mantle='hoodcloak',mantlec=0xb06a30,helm='hood',helmc=0xb06a30,weapon='bow',shape='elf_bow',metal=0x9a6a3a,quiver=true})
end
