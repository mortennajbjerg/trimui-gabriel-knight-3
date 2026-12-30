# CMake cross-compilation toolchain for TrimUI Smart Pro S (TG5050 / Allwinner A523)
# Target: aarch64 Linux, glibc 2.31 sysroot (compatible with device glibc 2.33)
#
# Usage:
#   cmake -S <src> -B <build> -DCMAKE_TOOLCHAIN_FILE=/path/to/toolchain/aarch64-toolchain.cmake
#
# Toolchain: Bootlin aarch64--glibc--stable-2020.08-1
#   GCC 9.3.0, binutils 2.33.1, glibc 2.31
# Dependencies (zlib, libpng, SDL2, GLEW, FFmpeg) are installed in deps/aarch64.

get_filename_component(_TC_DIR "${CMAKE_CURRENT_LIST_DIR}" ABSOLUTE)
get_filename_component(_REPO_ROOT "${_TC_DIR}/.." ABSOLUTE)

set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)

set(_TOOLCHAIN_PREFIX "${_TC_DIR}/aarch64/bin/aarch64-linux-")
set(CMAKE_C_COMPILER   "${_TOOLCHAIN_PREFIX}gcc")
set(CMAKE_CXX_COMPILER "${_TOOLCHAIN_PREFIX}g++")
set(CMAKE_AR           "${_TOOLCHAIN_PREFIX}ar"     CACHE FILEPATH "aarch64 ar")
set(CMAKE_RANLIB       "${_TOOLCHAIN_PREFIX}ranlib" CACHE FILEPATH "aarch64 ranlib")
set(CMAKE_STRIP        "${_TOOLCHAIN_PREFIX}strip"  CACHE FILEPATH "aarch64 strip")
set(CMAKE_OBJCOPY      "${_TOOLCHAIN_PREFIX}objcopy" CACHE FILEPATH "aarch64 objcopy")
set(CMAKE_OBJDUMP      "${_TOOLCHAIN_PREFIX}objdump" CACHE FILEPATH "aarch64 objdump")

set(CMAKE_SYSROOT "${_TC_DIR}/aarch64/aarch64-buildroot-linux-gnu/sysroot")

# Prebuilt aarch64 dependency prefix.
set(AARCH64_DEPS_ROOT "${_REPO_ROOT}/deps/aarch64")

# Cross-compilation search rules: programs from host, headers/libs/CMake packages
# only from the target sysroot or deps/aarch64.
set(CMAKE_FIND_ROOT_PATH "${CMAKE_SYSROOT}" "${AARCH64_DEPS_ROOT}")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

set(CMAKE_PREFIX_PATH "${AARCH64_DEPS_ROOT}" CACHE PATH "aarch64 dependency prefix")

# Make dependency include/library paths available to plain gcc invocations too.
set(CMAKE_C_FLAGS_INIT "-I${AARCH64_DEPS_ROOT}/include")
set(CMAKE_CXX_FLAGS_INIT "-I${AARCH64_DEPS_ROOT}/include")
set(CMAKE_EXE_LINKER_FLAGS_INIT "-L${AARCH64_DEPS_ROOT}/lib -Wl,-rpath-link,${AARCH64_DEPS_ROOT}/lib")
set(CMAKE_SHARED_LINKER_FLAGS_INIT "-L${AARCH64_DEPS_ROOT}/lib -Wl,-rpath-link,${AARCH64_DEPS_ROOT}/lib")
set(CMAKE_MODULE_LINKER_FLAGS_INIT "-L${AARCH64_DEPS_ROOT}/lib -Wl,-rpath-link,${AARCH64_DEPS_ROOT}/lib")
