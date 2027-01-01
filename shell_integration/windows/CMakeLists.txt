find_package(nlohmann_json 3 QUIET)

option(WITH_WINDOWS_SHELL_EXTENSIONS "Whether to build the Windows shell extensions" ${nlohmann_json_FOUND})
add_feature_info("Windows shell extensions" WITH_WINDOWS_SHELL_EXTENSIONS "")

if (WITH_WINDOWS_SHELL_EXTENSIONS)
    find_package(nlohmann_json 3 REQUIRED)
    # Use static runtime for all subdirectories
    set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

    add_subdirectory(OCContextMenu)
    add_subdirectory(OCOverlays)
    add_subdirectory(OCUtil)

    # The client is x64 and runs on Windows for ARM too. Explorer is ARM64
    # there and cannot load x64 extensions, so they are built a second time.
    option(WITH_WINDOWS_SHELL_EXTENSIONS_ARM64 "Also build the Windows shell extensions for ARM64" OFF)
    if (WITH_WINDOWS_SHELL_EXTENSIONS_ARM64)
        include(ExternalProject)
        set(_arm64_dir "${CMAKE_CURRENT_BINARY_DIR}/arm64")
        # the environment of the x64 compiler does not fit
        set(_clean_env ${CMAKE_COMMAND} -E env --unset=CFLAGS --unset=CXXFLAGS --unset=LDFLAGS
            --unset=CL --unset=_CL_ --unset=LINK --unset=_LINK_ --unset=INCLUDE --unset=LIB --unset=LIBPATH --unset=Platform)
        ExternalProject_Add(shell_extensions_arm64
            SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/arm64"
            BINARY_DIR "${_arm64_dir}/build"
            CONFIGURE_COMMAND ${_clean_env} ${CMAKE_COMMAND} -G "Visual Studio 17 2022" -A ARM64
                -S <SOURCE_DIR> -B <BINARY_DIR>
                "-Dnlohmann_json_DIR=${nlohmann_json_DIR}"
                "-DMIRALL_VERSION_BUILD=${MIRALL_VERSION_BUILD}"
                "-DMIRALL_VERSION_SUFFIX=${MIRALL_VERSION_SUFFIX}"
                "-DCMAKE_LIBRARY_OUTPUT_DIRECTORY_RELWITHDEBINFO=${_arm64_dir}/bin"
            BUILD_COMMAND ${_clean_env} ${CMAKE_COMMAND} --build <BINARY_DIR> --config RelWithDebInfo
            INSTALL_COMMAND ""
            BUILD_ALWAYS ON
        )
        install(FILES "${_arm64_dir}/bin/OCOverlays.dll" "${_arm64_dir}/bin/OCContextMenu.dll"
            DESTINATION ${CMAKE_INSTALL_BINDIR}/arm64)
    endif()
endif()
