-- The icons of the coats and the helms from the scales of three drakes. The shields, the spear and the bow get theirs from their shapes.
return function(k)
  for _,q in ipairs{'frostscale','bogscale','squallscale'} do k.piece('body',q,q..'_coat') k.piece('head',q,q..'_helm') end
end
