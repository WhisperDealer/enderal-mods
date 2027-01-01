cmake_minimum_required(VERSION 3.21)

# The Dragonborn's Bestiary by jpsteel (GPL-3.0), rebuilt for Enderal SE 2.1.4.4 (SkyrimSE 1.7.104)
# without its Skyrim intro lock. Upstream commit: see UPSTREAM.
# The build follows EnderalSE.dll's own (Data/SKSE/Plugins/fs_src.zip): CommonLibSSE-GG, which
# supports 1.7.99/1.7.104 natively, fetched at the same pinned commit, with no vcpkg.

project(
    DragonbornsBestiary
    VERSION 1.6.0.1
    DESCRIPTION "The Dragonborn's Bestiary - Enderal Conversion"
    LANGUAGES CXX
)
set(PROJECT_FRIENDLY_NAME "The Dragonborn's Bestiary - Enderal Conversion")

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE ON)

# Static CRT: no dependency on the user's VC Redist version (see EnderalSE's CMakeLists).
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

add_compile_definitions(NOMINMAX _USE_MATH_DEFINES WIN32_LEAN_AND_MEAN)
add_definitions(-DUNICODE -D_UNICODE)
add_compile_options(/Zc:preprocessor /EHsc)

configure_file(
    ${CMAKE_CURRENT_SOURCE_DIR}/cmake/version.rc.in
    ${CMAKE_CURRENT_BINARY_DIR}/version.rc
    @ONLY
)

file(GLOB sources ${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp)
list(APPEND sources ${CMAKE_CURRENT_BINARY_DIR}/version.rc)

include(FetchContent)

FetchContent_Declare(DirectXMath
    URL "https://github.com/microsoft/DirectXMath/archive/refs/tags/apr2025.tar.gz"
    OVERRIDE_FIND_PACKAGE DOWNLOAD_EXTRACT_TIMESTAMP ON EXCLUDE_FROM_ALL SYSTEM)
FetchContent_MakeAvailable(DirectXMath)
add_library("Microsoft::DirectXMath" ALIAS "DirectXMath")

FetchContent_Declare(DirectXTK
    URL "https://github.com/microsoft/DirectXTK/archive/refs/tags/jul2025.tar.gz"
    DOWNLOAD_EXTRACT_TIMESTAMP ON OVERRIDE_FIND_PACKAGE EXCLUDE_FROM_ALL SYSTEM
    PATCH_COMMAND ${CMAKE_COMMAND} -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/patch_directxtk.cmake")
FetchContent_MakeAvailable(DirectXTK)
add_library("Microsoft::DirectXTK" ALIAS "DirectXTK")

FetchContent_Declare(simpleini
    URL "https://github.com/brofield/simpleini/archive/refs/tags/v4.25.tar.gz"
    DOWNLOAD_EXTRACT_TIMESTAMP ON)
FetchContent_MakeAvailable(simpleini)
include_directories(${simpleini_SOURCE_DIR})

FetchContent_Declare(rapidcsv
    URL "https://github.com/d99kris/rapidcsv/archive/refs/tags/v8.90.tar.gz"
    DOWNLOAD_EXTRACT_TIMESTAMP ON OVERRIDE_FIND_PACKAGE)
FetchContent_MakeAvailable(rapidcsv)
set(RAPIDCSV_INCLUDE_DIRS ${rapidcsv_SOURCE_DIR}/src)

set(SPDLOG_INSTALL ON CACHE BOOL " " FORCE)
set(SPDLOG_USE_STD_FORMAT ON CACHE BOOL " " FORCE)
FetchContent_Declare(spdlog
    URL "https://github.com/gabime/spdlog/archive/refs/tags/v1.17.0.tar.gz"
    DOWNLOAD_EXTRACT_TIMESTAMP ON OVERRIDE_FIND_PACKAGE)
FetchContent_MakeAvailable(spdlog)

FetchContent_Declare(xbyak
    URL "https://github.com/herumi/xbyak/archive/v7.30.tar.gz"
    DOWNLOAD_EXTRACT_TIMESTAMP ON)
FetchContent_MakeAvailable(xbyak)

# nlohmann-json: the plugin reads each entry's name from its JSON file.
FetchContent_Declare(nlohmann_json
    URL "https://github.com/nlohmann/json/releases/download/v3.12.0/json.tar.xz"
    DOWNLOAD_EXTRACT_TIMESTAMP ON)
FetchContent_MakeAvailable(nlohmann_json)

set(SKSE_SUPPORT_XBYAK ON CACHE BOOL " " FORCE)
set(ENABLE_SKYRIM_SE ON CACHE BOOL " " FORCE)
set(ENABLE_SKYRIM_AE ON CACHE BOOL " " FORCE)
# VR stays ON, as in EnderalSE.dll. With it OFF this CommonLibSSE lays out Actor's virtual functions one
# slot off past 0x90, and IsDead() and IsInFaction() answer true for everyone (seen in game 2027-01-01).
set(ENABLE_SKYRIM_VR ON CACHE BOOL " " FORCE)
set(BUILD_TESTS OFF CACHE BOOL " " FORCE)
FetchContent_Declare(CommonLibSSE
    GIT_REPOSITORY https://github.com/eddoursul/CommonLibSSE-GG
    GIT_TAG 3aa704ee2de9fdba3a2e77cc08e3d3ed8ea6e00f)
FetchContent_MakeAvailable(CommonLibSSE)
get_target_property(COMMONLIB_SRC_DIR CommonLibSSE SOURCE_DIR)
include(${COMMONLIB_SRC_DIR}/cmake/CommonLibSSE.cmake)

add_commonlibsse_plugin(${PROJECT_NAME} SOURCES ${sources})

target_link_libraries(CommonLibSSE PUBLIC DirectXTK xbyak)
target_link_libraries(${PROJECT_NAME} PUBLIC
    CommonLibSSE::CommonLibSSE spdlog nlohmann_json::nlohmann_json Version.lib xbyak)
target_include_directories(${PROJECT_NAME} PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
target_precompile_headers(${PROJECT_NAME} PRIVATE src/PCH.h)

# Copy the built DLL into the release tree that build/manifest.json packages.
set(BESTIARY_DLL_DEST "${CMAKE_CURRENT_SOURCE_DIR}/../SKSE/Plugins")
add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "${BESTIARY_DLL_DEST}"
    COMMAND ${CMAKE_COMMAND} -E copy $<TARGET_FILE:${PROJECT_NAME}> "${BESTIARY_DLL_DEST}/")
