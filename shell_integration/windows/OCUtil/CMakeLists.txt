add_library(OCUtil STATIC
    CommunicationSocket.cpp
    NavigationPane.cpp
    RemotePathChecker.cpp
    StringUtil.cpp
 )

target_include_directories(OCUtil
    PUBLIC
        "${CMAKE_CURRENT_SOURCE_DIR}"
        "${WINDOWS_SHELL_EXTENSION_BRANDING_DIR}"
)
