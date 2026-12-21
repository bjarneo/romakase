# Environment defaults for Anbernic Allwinner H700 handhelds.

# Standard SDL positional GameController mapping for rocknix-singleadc-joypad
# ("H700 Gamepad", vendor 0x484b, product 0x14df, rev 0x0100).
export SDL_GAMECONTROLLERCONFIG="1900f6a24b480000df14000000010000,H700 Gamepad,platform:Linux,a:b0,b:b1,x:b3,y:b2,back:b8,guide:b10,start:b9,leftshoulder:b4,rightshoulder:b5,lefttrigger:b6,righttrigger:b7,leftstick:b11,rightstick:b12,dpup:b13,dpdown:b14,dpleft:b15,dpright:b16,leftx:a0,lefty:a1,rightx:a2,righty:a3,"

# Anbernic H700 handhelds use Nintendo face button labels (East=A, South=B,
# North=X, West=Y). Swap UI face buttons so physical A confirms and B goes back
# while RetroArch and games keep standard positional SDL mapping.
export ROMAKASE_SWAP_AB=1
export ROMAKASE_HANDHELD=1
export ROMAKASE_RA_VIDEO_DRIVER=gl

# Avoid synchronous CPU untiling fallbacks on Mali-G31 Panfrost.
export MESA_EXTENSION_OVERRIDE="-GL_OES_copy_image -GL_EXT_copy_image -GL_NV_copy_image -GL_ARB_copy_image ${MESA_EXTENSION_OVERRIDE:-}"
