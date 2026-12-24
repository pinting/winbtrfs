# SPDX-License-Identifier: LGPL-2.1-or-later
# Copyright (C) 2026 Dénes Tornyi
#
# WinBtrfs' driver is compiled by Clang: with GCC, which doesn't compile structured exception
# handling, it has none (see `try` in btrfs_drv.h), and an unreadable block of a file, or a bad
# pointer from a program, crashes Windows.

include(${CMAKE_CURRENT_LIST_DIR}/mingw-amd64.cmake)

set(CMAKE_SYSROOT /usr/x86_64-w64-mingw32)
set(CMAKE_C_COMPILER clang)
set(CMAKE_C_COMPILER_TARGET x86_64-w64-windows-gnu)
set(CMAKE_CXX_COMPILER clang++)
set(CMAKE_CXX_COMPILER_TARGET x86_64-w64-windows-gnu)
set(CMAKE_EXE_LINKER_FLAGS_INIT "--ld-path=/usr/bin/x86_64-w64-mingw32-ld")
set(CMAKE_SHARED_LINKER_FLAGS_INIT "--ld-path=/usr/bin/x86_64-w64-mingw32-ld -Wl,--allow-multiple-definition") # (of inline functions)

# only the driver is built, which links without a C library, but with libgcc
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
execute_process(COMMAND x86_64-w64-mingw32-gcc -print-libgcc-file-name OUTPUT_VARIABLE MINGW_LIBGCC OUTPUT_STRIP_TRAILING_WHITESPACE)
get_filename_component(MINGW_LIBGCC_DIR "${MINGW_LIBGCC}" DIRECTORY)
link_directories(${MINGW_LIBGCC_DIR})
set(CMAKE_C_STANDARD_LIBRARIES "" CACHE STRING "" FORCE)
