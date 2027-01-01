add_library(OCOverlays MODULE
    DllMain.cpp
    OCOverlay.cpp
    OCOverlayFactory.cpp
    OCOverlayRegistrationHandler.cpp
    OCOverlay.rc
    OCOverlays.def
)

target_link_libraries(OCOverlays
    OCUtil)
# not for the whole target: the resource compiler cannot read it
set_source_files_properties(DllMain.cpp PROPERTIES COMPILE_DEFINITIONS "APPLICATION_NAME=L\"${APPLICATION_NAME}\"")

add_windows_version_info(OCOverlays)

install(TARGETS OCOverlays
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    LIBRARY DESTINATION ${CMAKE_INSTALL_BINDIR}
)
