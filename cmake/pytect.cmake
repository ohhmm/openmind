
if(OPENMIND_USE_VCPKG AND VCPKG_MANIFEST_MODE)
    if("python" IN_LIST VCPKG_MANIFEST_FEATURES)
        set(OPENMIND_VCPKG_PYTHON ON)
    endif()
    include(CMakeDependentOption)
    cmake_dependent_option(OPENMIND_PYTHON_BINDINGS "Build Python bindings" ON
        OPENMIND_VCPKG_PYTHON OFF)
endif()

if(NOT Python_EXECUTABLE)
    find_package(Python COMPONENTS Interpreter Development Development.Module Development.Embed)
    if(NOT Python_FOUND AND WIN32 AND EXISTS "$ENV{APPDATA}/Python")
        find_package(Python HINTS "$ENV{APPDATA}/Python/*/")
    endif()
endif()

if(Python_FOUND)
    message(STATUS "Python found: ${Python_EXECUTABLE}")
    message(STATUS "Python version: ${Python_VERSION}")
    set(PYTHON_DESTINATION_VERSION "${Python_VERSION_MAJOR}.${Python_VERSION_MINOR}")
endif()

macro(pymod)
    if(NOT PYTHON_DESTINATION_VERSION)
        set(PYTHON_DESTINATION_VERSION 3)
    elseif(NOT Boost_PYTHON_FOUND AND NOT TARGET Boost::python${Python_VERSION_MAJOR}${Python_VERSION_MINOR} AND NOT TARGET Boost::python${Python_VERSION_MAJOR} AND NOT TARGET Boost::python)
        message(STATUS "Python destination version ${PYTHON_DESTINATION_VERSION} COMPONENT python${Python_VERSION_MAJOR}${Python_VERSION_MINOR} BOOST_PATHS_HINTS: ${BOOST_PATHS_HINTS}")
        find_package(Boost
				CONFIG
                HINTS ${BOOST_PATHS_HINTS}
                COMPONENTS python${Python_VERSION_MAJOR}${Python_VERSION_MINOR}
                # REQUIRED
                )
    endif()
    set(LIBRARY_DESTINATION "lib/python${PYTHON_DESTINATION_VERSION}/site-packages")
    mod(${ARGN}
        Python::Module
        Boost::Python
        )
    set_target_properties(${this_target} PROPERTIES
        PREFIX ""
        LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}"
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}"
    )
    if(WIN32)
        set_target_properties(${this_target} PROPERTIES
            WINDOWS_EXPORT_ALL_SYMBOLS ON
            SUFFIX ".pyd"
        )
    endif()
endmacro()

macro(pytest)
    if(Python_EXECUTABLE)
	    get_filename_component(parent_target ${CMAKE_CURRENT_SOURCE_DIR} DIRECTORY)
	    get_filename_component(parent_target ${parent_target} NAME)
	    message("\nCreating Tests for ${parent_target}")
        file(GLOB TEST_FILES ${CMAKE_CURRENT_SOURCE_DIR}/*.py)
        foreach(TEST_FILE ${TEST_FILES})
            get_filename_component(TEST_NAME ${TEST_FILE} NAME_WE)
            file(GENERATE
                OUTPUT $<TARGET_FILE_DIR:${parent_target}>/${TEST_NAME}.py
                INPUT ${TEST_FILE}
                TARGET ${parent_target}
            )
            add_test(NAME ${TEST_NAME}
                COMMAND ${Python_EXECUTABLE} $<TARGET_FILE_DIR:${parent_target}>/${TEST_NAME}.py
                WORKING_DIRECTORY $<TARGET_FILE_DIR:${parent_target}>
            )
            set_property(TEST ${TEST_NAME} PROPERTY ENVIRONMENT "PYTHONPATH=$<TARGET_FILE_DIR:${parent_target}>")
            set_property(TEST ${TEST_NAME} PROPERTY FOLDER "test/pytest")
            if(OPENMIND_USE_VCPKG)
                set_property(TEST ${TEST_NAME} PROPERTY DISABLED $<$<CONFIG:DEBUG>:ON>)
            endif()
        endforeach()
    endif()
endmacro()
