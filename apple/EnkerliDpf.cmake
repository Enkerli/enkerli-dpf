# A DPF piece on Apple platforms: DPF's CLAP (built without DPF's UI), a
# window of the piece's own (its <Name>PageApple.mm, shown by ClapGlue.hpp),
# and clap-wrapper for the formats:
#   macOS:  CLAP, VST3, AUv2 (and the AUv3 too, with -G Xcode, if asked)
#   iPadOS: the AUv3, in an app that is also the standalone piece (-G Xcode)
#
# A piece's apple/CMakeLists.txt:
#
#   cmake_minimum_required(VERSION 3.21)
#   include(../enkerli-dpf/apple/EnkerliDpf.cmake)    # before project(): sets the OS versions
#   project(Twirl VERSION 0.1.1 LANGUAGES C CXX OBJC OBJCXX)
#   enkerli_dpf_use_clap_wrapper(BESIDE "${CMAKE_CURRENT_SOURCE_DIR}/../..")
#   enkerli_dpf_apple_plugin(
#       NAME        Twirl                       # the bundles' and the app's name
#       TARGET      twirl                       # twirl-impl, twirl_auv3, twirl_ios_host, …
#       BUNDLE_ID   com.enkerli.twirl
#       AU_TYPE     aumu                        # aumu (instrument) or aumi (MIDI processor)
#       AU_SUBTYPE  Twrl                        # forever: hosts find sessions by it
#       PAGE        "${MUSIC_SUITE}/apps/twirl/index.html"
#       PLUGIN_DIR  "${CMAKE_CURRENT_SOURCE_DIR}/../plugins/Twirl"
#       SOURCES     ../plugins/Twirl/TwirlPlugin.cpp ../plugins/Twirl/TwirlPageApple.mm TwirlGlue.cpp
#       ARC_SOURCES ../plugins/Twirl/TwirlPageApple.mm
#       DEFINITIONS TWIRL_APPLE=1
#       INSTALL     ${TWIRL_INSTALL}            # copy the Mac plug-ins into ~/Library/Audio/Plug-Ins
#       IOS_TEAM    "${TWIRL_IOS_TEAM}"
#       ICONS       "${CMAKE_CURRENT_SOURCE_DIR}/Assets.xcassets")
#
# Other arguments: FRAMEWORKS (more Apple frameworks to link, by name),
# MAC_AUV3 (also the AUv3 on macOS when the generator is Xcode).
#
# What the piece's own sources see: DISTRHO_PLUGIN_TARGET_CLAP=1, the
# DEFINITIONS, PLUGIN_DIR and DPF's distrho/ on the include path (so the
# plugin's DistrhoPluginInfo.h is the one found), and ClapGlue.hpp's
# ENKERLI_GLUE_NS (<target>_glue) and ENKERLI_GLUE_DPF_ENTRY
# (<target>_dpf_clap_entry). The page is built in as <target>_page_html.
# Anything else a piece needs (per-file definitions, a VST3 class id,
# entitlements) it sets after the call, on the targets named above.

get_filename_component(ENKERLI_DPF_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
set(ENKERLI_DPF_APPLE "${CMAKE_CURRENT_LIST_DIR}")
set(ENKERLI_DPF "${ENKERLI_DPF_ROOT}/dpf")

if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
    set(CMAKE_OSX_DEPLOYMENT_TARGET "16.0" CACHE STRING "iPadOS version")
else()
    set(CMAKE_OSX_DEPLOYMENT_TARGET "11.0" CACHE STRING "macOS version")
endif()

# clap-wrapper from a checkout beside the piece's repository (BESIDE: that
# repository's root; clap-wrapper is looked for in its parent), else fetched
# (its `next`). A macro, so clap-wrapper's targets and functions are the
# caller's.
macro(enkerli_dpf_use_clap_wrapper)
    cmake_parse_arguments(_ECW "" "BESIDE" "" ${ARGN})
    set(CLAP_WRAPPER_DOWNLOAD_DEPENDENCIES TRUE CACHE BOOL "")
    if(_ECW_BESIDE AND EXISTS "${_ECW_BESIDE}/../clap-wrapper/CMakeLists.txt")
        add_subdirectory("${_ECW_BESIDE}/../clap-wrapper" clap-wrapper)
    else()
        include(FetchContent)
        FetchContent_Declare(clap-wrapper GIT_REPOSITORY https://github.com/free-audio/clap-wrapper GIT_TAG next)
        FetchContent_MakeAvailable(clap-wrapper)
    endif()
endmacro()

function(enkerli_dpf_apple_plugin)
    cmake_parse_arguments(P "MAC_AUV3"
        "NAME;TARGET;BUNDLE_ID;AU_TYPE;AU_SUBTYPE;PAGE;PLUGIN_DIR;INSTALL;IOS_TEAM;ICONS"
        "SOURCES;ARC_SOURCES;DEFINITIONS;FRAMEWORKS" ${ARGN})
    foreach(req NAME TARGET BUNDLE_ID AU_TYPE AU_SUBTYPE PAGE PLUGIN_DIR SOURCES)
        if(NOT P_${req})
            message(FATAL_ERROR "enkerli_dpf_apple_plugin: ${req} is required")
        endif()
    endforeach()
    if(NOT DEFINED P_INSTALL OR P_INSTALL STREQUAL "")
        set(P_INSTALL ON)
    endif()

    if(NOT EXISTS "${ENKERLI_DPF}/distrho/DistrhoPluginMain.cpp")
        message(FATAL_ERROR "DPF not found at ${ENKERLI_DPF}: git submodule update --init --recursive (enkerli-dpf and its dpf)")
    endif()

    # ── The page, built in ───────────────────────────────────────────────────
    if(NOT EXISTS "${P_PAGE}")
        message(FATAL_ERROR "${P_NAME}'s page not found at ${P_PAGE}")
    endif()
    set(page_c "${CMAKE_CURRENT_BINARY_DIR}/${P_TARGET}_page.c")
    add_custom_command(
        OUTPUT "${page_c}"
        COMMAND "${CMAKE_COMMAND}" -DIN=${P_PAGE} -DOUT=${page_c} -DSYMBOL=${P_TARGET}_page -DNAME=${P_NAME}
                -P "${ENKERLI_DPF_APPLE}/embed.cmake"
        DEPENDS "${P_PAGE}" "${ENKERLI_DPF_APPLE}/embed.cmake"
        COMMENT "Building ${P_NAME}'s page in")

    # ── The plugin: DPF's CLAP and the window ────────────────────────────────
    set(impl ${P_TARGET}-impl)
    add_library(${impl} STATIC
        "${ENKERLI_DPF}/distrho/DistrhoPluginMain.cpp"
        ${P_SOURCES}
        "${page_c}")
    target_include_directories(${impl} PRIVATE "${P_PLUGIN_DIR}" "${ENKERLI_DPF}/distrho" "${ENKERLI_DPF_APPLE}")
    target_compile_definitions(${impl} PRIVATE ${P_DEFINITIONS} DISTRHO_PLUGIN_TARGET_CLAP=1
        ENKERLI_GLUE_NS=${P_TARGET}_glue ENKERLI_GLUE_DPF_ENTRY=${P_TARGET}_dpf_clap_entry)
    # DPF's entry, renamed: the piece's glue wraps it, and ClapEntry.cpp is the one exported.
    set_source_files_properties("${ENKERLI_DPF}/distrho/DistrhoPluginMain.cpp" PROPERTIES
        COMPILE_DEFINITIONS "clap_entry=${P_TARGET}_dpf_clap_entry")
    foreach(src ${P_ARC_SOURCES})
        set_property(SOURCE "${src}" APPEND PROPERTY COMPILE_OPTIONS "-fobjc-arc")
    endforeach()
    set(frameworks "-framework Foundation" "-framework WebKit")
    foreach(fw ${P_FRAMEWORKS})
        list(APPEND frameworks "-framework ${fw}")
    endforeach()
    target_link_libraries(${impl} PUBLIC clap clap-wrapper-extensions ${frameworks})

    if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
        target_link_libraries(${impl} PUBLIC "-framework UIKit")
        set(formats CLAP AUV3)
        set(P_INSTALL OFF)   # the iPad gets the app (<target>_ios_host), not a Plug-Ins folder
    else()
        target_link_libraries(${impl} PUBLIC "-framework AppKit")
        set(formats CLAP VST3 AUV2)
        if(P_MAC_AUV3 AND CMAKE_GENERATOR STREQUAL "Xcode")
            list(APPEND formats AUV3)
        endif()
    endif()

    # ClapEntry.cpp with the piece's namespace, as a file of the piece's own:
    # clap-wrapper compiles the entry into every format's target.
    set(entry "${CMAKE_CURRENT_BINARY_DIR}/${P_TARGET}_entry.cpp")
    file(CONFIGURE OUTPUT "${entry}" CONTENT
        "/* ${P_NAME}'s CLAP entry (enkerli-dpf/apple/ClapEntry.cpp). Generated by EnkerliDpf.cmake. */\n#define ENKERLI_GLUE_NS ${P_TARGET}_glue\n#include \"${ENKERLI_DPF_APPLE}/ClapEntry.cpp\"\n")

    make_clapfirst_plugins(
        TARGET_NAME ${P_TARGET}
        IMPL_TARGET ${impl}
        OUTPUT_NAME "${P_NAME}"
        ENTRY_SOURCE "${entry}"
        BUNDLE_IDENTIFIER "${P_BUNDLE_ID}"
        BUNDLE_VERSION ${PROJECT_VERSION}
        COPY_AFTER_BUILD ${P_INSTALL}
        PLUGIN_FORMATS ${formats}
        AUV2_MANUFACTURER_NAME "Enkerli"
        AUV2_MANUFACTURER_CODE "Enke"
        AUV2_SUBTYPE_CODE "${P_AU_SUBTYPE}"
        AUV2_INSTRUMENT_TYPE "${P_AU_TYPE}")

    # ── The iPad's app: holds the AUv3, and is the standalone piece ──────────
    if(CMAKE_SYSTEM_NAME STREQUAL "iOS")
        set(host ${P_TARGET}_ios_host)
        # The scene delegate keeps the class name each app had (<Name>SceneDelegate).
        set(scene "${CMAKE_CURRENT_BINARY_DIR}/${P_TARGET}_scene.m")
        file(CONFIGURE OUTPUT "${scene}" CONTENT
            "/* ${P_NAME}'s scene delegate (enkerli-dpf/apple/SceneDelegate.m). Generated by EnkerliDpf.cmake. */\n#define ENKERLI_SCENE_DELEGATE ${P_NAME}SceneDelegate\n#import \"${ENKERLI_DPF_APPLE}/SceneDelegate.m\"\n")
        add_executable(${host})
        # SceneDelegate.m: iPadOS 27 stops apps without a scene at launch.
        target_sources(${host} PRIVATE "${entry}" "${scene}")
        target_link_libraries(${host} PRIVATE ${impl})
        set(icon_args)
        if(P_ICONS)
            set(icon_args ICON_ASSET_CATALOG "${P_ICONS}")
        endif()
        target_add_auv3_standalone_ios_wrapper(
            TARGET ${host}
            AUV3_TARGET ${P_TARGET}_auv3
            OUTPUT_NAME "${P_NAME}"
            BUNDLE_IDENTIFIER "${P_BUNDLE_ID}"
            BUNDLE_VERSION ${PROJECT_VERSION}
            AU_TYPE "${P_AU_TYPE}"
            AU_SUBTYPE "${P_AU_SUBTYPE}"
            AU_MANUFACTURER "Enke"
            DEVELOPMENT_TEAM "${P_IOS_TEAM}"
            ${icon_args}
            EXTRA_INFO_PLIST_ENTRIES
                "<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/><key>UISceneConfigurations</key><dict><key>UIWindowSceneSessionRoleApplication</key><array><dict><key>UISceneConfigurationName</key><string>Default Configuration</string><key>UISceneDelegateClassName</key><string>${P_NAME}SceneDelegate</string></dict></array></dict></dict>")
        if(P_ICONS)
            # The AUv3 shows the piece's icon too (in AUM and other hosts), as the app does.
            target_sources(${P_TARGET}_auv3 PRIVATE "${P_ICONS}")
            set_target_properties(${P_TARGET}_auv3 PROPERTIES XCODE_ATTRIBUTE_ASSETCATALOG_COMPILER_APPICON_NAME "AppIcon")
        endif()
    endif()
endfunction()
