cmake_minimum_required(VERSION 3.16)
project(romakase-ui LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(PkgConfig REQUIRED)
find_package(Threads REQUIRED)

pkg_check_modules(SDL2 REQUIRED IMPORTED_TARGET sdl2)
pkg_check_modules(GLESV2 REQUIRED IMPORTED_TARGET glesv2)
pkg_check_modules(FREETYPE REQUIRED IMPORTED_TARGET freetype2)
pkg_check_modules(WEBP REQUIRED IMPORTED_TARGET libwebp)
pkg_check_modules(PNG REQUIRED IMPORTED_TARGET libpng)
pkg_check_modules(JPEG REQUIRED IMPORTED_TARGET libjpeg)
pkg_check_modules(SNDFILE REQUIRED IMPORTED_TARGET sndfile)

add_executable(romakase-ui
    app/main.cpp
    app/audio.cpp
    app/config.cpp
    app/configgen.cpp
    app/library.cpp
    app/image.cpp
    app/font.cpp
    app/gl_renderer.cpp
    app/input.cpp
    app/launcher.cpp
    app/net_bt.cpp
    app/qr.cpp
    app/webdrop.cpp
    app/ui.cpp
)

target_compile_options(romakase-ui PRIVATE
    -Wall -Wextra -Wpedantic -Wno-unused-parameter -Werror=return-type
    $<$<CONFIG:Release>:-O3 -flto=auto -ffunction-sections -fdata-sections -fvisibility=hidden>
)

target_link_options(romakase-ui PRIVATE
    $<$<CONFIG:Release>:-flto=auto -Wl,--gc-sections>
)

target_link_libraries(romakase-ui PRIVATE
    PkgConfig::SDL2
    PkgConfig::GLESV2
    PkgConfig::FREETYPE
    PkgConfig::WEBP
    PkgConfig::PNG
    PkgConfig::JPEG
    PkgConfig::SNDFILE
    Threads::Threads
)

install(TARGETS romakase-ui RUNTIME DESTINATION bin)
