
cmake_minimum_required(VERSION 3.16)

project(dynC
    VERSION 1.0.0
    DESCRIPTION "Dynamic C utility library"
    LANGUAGES C
)

# ==========================================
# Configuration
# ==========================================

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

# Store generated binaries and libraries in build/
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

# ==========================================
# Options
# ==========================================

option(ENABLE_SANITIZERS "Enable Address and Undefined sanitizers" OFF)
option(BUILD_EXAMPLES "Build example programs" ON)

# ==========================================
# Automatically discover source files
# ==========================================

file(GLOB_RECURSE LIB_SOURCES CONFIGURE_DEPENDS
    "${PROJECT_SOURCE_DIR}/src/*.c"
)

# ==========================================
# Shared library
# ==========================================

add_library(dynC SHARED ${LIB_SOURCES})

# Library versioning
set_target_properties(dynC PROPERTIES
    VERSION ${PROJECT_VERSION}
    SOVERSION 1
    OUTPUT_NAME dynC
)

# Header directory
target_include_directories(dynC
    PUBLIC
        $<BUILD_INTERFACE:${PROJECT_SOURCE_DIR}/include>
        $<INSTALL_INTERFACE:include>
)

# Compiler warnings
target_compile_options(dynC PRIVATE
    -Wall
    -Wextra
    -Wpedantic
)

# ==========================================
# Sanitizers
# ==========================================

if(ENABLE_SANITIZERS AND CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")

    target_compile_options(dynC PRIVATE
        -fsanitize=address,undefined
        -fno-omit-frame-pointer
        -g
    )

    target_link_options(dynC PRIVATE
        -fsanitize=address,undefined
    )

endif()

# ==========================================
# Example executable
# ==========================================

if(BUILD_EXAMPLES)

    add_executable(dynC_example
        examples/main.c
    )

    target_link_libraries(dynC_example PRIVATE dynC)

endif()

# ==========================================
# Installation
# ==========================================

include(GNUInstallDirs)

install(TARGETS dynC
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

install(DIRECTORY include/
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
)
