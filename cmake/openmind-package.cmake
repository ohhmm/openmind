include(GNUInstallDirs)
set(openmind_libraries rt storage math logic extrapolator ct)
set(openmind_config_dir "${CMAKE_INSTALL_DATADIR}/openmind")

set(openmind_boost_components)
set(openmind_generated_include_dir "${CMAKE_CURRENT_BINARY_DIR}/generated")
file(MAKE_DIRECTORY "${openmind_generated_include_dir}/omnn/storage")
configure_file("${CMAKE_CURRENT_LIST_DIR}/openmind-storage-config.h.in"
    "${openmind_generated_include_dir}/omnn/storage/openmind-storage-config.h")
target_include_directories(storage PRIVATE "${openmind_generated_include_dir}")
install(FILES "${openmind_generated_include_dir}/omnn/storage/openmind-storage-config.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/omnn/storage" COMPONENT openmind-sdk)

foreach(library IN LISTS openmind_libraries)
    add_library(OpenMind::${library} ALIAS ${library})

    get_property(type TARGET ${library} PROPERTY TYPE)
    if(type MATCHES "^(STATIC|SHARED|MODULE)_LIBRARY$")
        set_target_properties(${library} PROPERTIES OUTPUT_NAME "openmind_${library}")
    endif()

    get_property(links TARGET ${library} PROPERTY INTERFACE_LINK_LIBRARIES)
    foreach(link IN LISTS links)
        if(link MATCHES "^Boost::(.+)$")
            list(APPEND openmind_boost_components "${CMAKE_MATCH_1}")
        endif()
    endforeach()

    # Keep local paths and compiler flags available only in the build tree.
    foreach(property IN ITEMS INCLUDE_DIRECTORIES LINK_DIRECTORIES COMPILE_OPTIONS LINK_OPTIONS)
        get_property(value TARGET ${library} PROPERTY INTERFACE_${property})
        set_property(TARGET ${library} PROPERTY INTERFACE_${property} "$<BUILD_INTERFACE:${value}>")
    endforeach()
    target_include_directories(${library} INTERFACE
        "$<BUILD_INTERFACE:${openmind_generated_include_dir}>"
        "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")
    install(TARGETS ${library} EXPORT OpenMindTargets COMPONENT openmind-sdk
        PUBLIC_HEADER DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/omnn/${library}" COMPONENT openmind-sdk)
endforeach()

install(EXPORT OpenMindTargets NAMESPACE OpenMind::
    DESTINATION "${openmind_config_dir}" COMPONENT openmind-sdk)
list(REMOVE_DUPLICATES openmind_boost_components)
configure_file("${CMAKE_CURRENT_LIST_DIR}/openmind-config.cmake.in" openmind-config.cmake @ONLY)
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/openmind-config.cmake"
    DESTINATION "${openmind_config_dir}" COMPONENT openmind-sdk)

target_link_libraries(rt INTERFACE "$<INSTALL_INTERFACE:Threads::Threads>")
add_custom_target(openmind-package
    COMMAND "${CMAKE_COMMAND}" --install "${CMAKE_CURRENT_BINARY_DIR}"
        --config "$<CONFIG>" --component openmind-sdk
    DEPENDS ${openmind_libraries}
    VERBATIM)
