# The shell extensions alone, without Qt and the client. ../CMakeLists.txt builds
# this project for ARM64.
cmake_minimum_required(VERSION 3.18)
project(ShellExtensions CXX RC)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
# The client gets these from KDECompilerSettings. Without WIN32_LEAN_AND_MEAN
# windows.h includes the old winsock.h, which collides with WinSock2.h.
add_compile_definitions(WIN32_LEAN_AND_MEAN UNICODE _UNICODE NOMINMAX)
add_compile_options("$<$<COMPILE_LANGUAGE:CXX>:/utf-8>")

# the branding and the version are those of the client
get_filename_component(PROJECT_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../.." ABSOLUTE)
list(APPEND CMAKE_MODULE_PATH "${PROJECT_SOURCE_DIR}/cmake/modules")
include(GNUInstallDirs)
include(OCRcVersion)

find_package(nlohmann_json 3 REQUIRED)

foreach(_dir OCUtil OCOverlays OCContextMenu)
    add_subdirectory("../${_dir}" ${_dir})
endforeach()
