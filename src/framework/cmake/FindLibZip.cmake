find_package(PkgConfig)
pkg_check_modules(PC_LIBZIP QUIET libzip)

# Try CMake config package provided by libzip (e.g., from vcpkg)
if(NOT LIBZIP_LIBRARY)
  find_package(libzip CONFIG QUIET)
  # Common target names across package managers
  if(TARGET unofficial::libzip::zip)
    set(LIBZIP_LIBRARY unofficial::libzip::zip)
  elseif(TARGET libzip::zip)
    set(LIBZIP_LIBRARY libzip::zip)
  elseif(TARGET zip)
    set(LIBZIP_LIBRARY zip)
  elseif(TARGET zip::zip)
    set(LIBZIP_LIBRARY zip::zip)
  elseif(TARGET Zip::Zip)
    set(LIBZIP_LIBRARY Zip::Zip)
  endif()
  if(LIBZIP_LIBRARY)
    if(NOT LIBZIP_INCLUDE_DIR_ZIP OR NOT LIBZIP_INCLUDE_DIR_ZIPCONF)
      get_target_property(_libzip_includes ${LIBZIP_LIBRARY} INTERFACE_INCLUDE_DIRECTORIES)
      if(_libzip_includes)
        list(GET _libzip_includes 0 _libzip_inc0)
        if(NOT LIBZIP_INCLUDE_DIR_ZIP)
          set(LIBZIP_INCLUDE_DIR_ZIP ${_libzip_inc0})
        endif()
        if(NOT LIBZIP_INCLUDE_DIR_ZIPCONF)
          set(LIBZIP_INCLUDE_DIR_ZIPCONF ${_libzip_inc0})
        endif()
      endif()
    endif()
  endif()
endif()

# vcpkg manifest mode/local hints
set(_LIBZIP_VCPKG_HINTS)
# 1) Use VCPKG_TARGET_TRIPLET if set
if(DEFINED VCPKG_TARGET_TRIPLET AND DEFINED VCPKG_INSTALLED_DIR)
  list(APPEND _LIBZIP_VCPKG_HINTS "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/include")
  list(APPEND _LIBZIP_VCPKG_HINTS "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/lib")
  list(APPEND _LIBZIP_VCPKG_HINTS "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/debug/lib")
endif()
# 2) Probe local vcpkg submodule in the workspace
set(_LOCAL_VCPKG_ROOT "${CMAKE_SOURCE_DIR}/vcpkg")
if(EXISTS "${_LOCAL_VCPKG_ROOT}/installed")
  set(_LIBZIP_VCPKG_TRIPLETS x64-windows x86-windows arm64-windows)
  foreach(_t IN LISTS _LIBZIP_VCPKG_TRIPLETS)
    if(EXISTS "${_LOCAL_VCPKG_ROOT}/installed/${_t}")
      list(APPEND _LIBZIP_VCPKG_HINTS
        "${_LOCAL_VCPKG_ROOT}/installed/${_t}/include"
        "${_LOCAL_VCPKG_ROOT}/installed/${_t}/lib"
        "${_LOCAL_VCPKG_ROOT}/installed/${_t}/debug/lib")
    endif()
  endforeach()
endif()

find_path(LIBZIP_INCLUDE_DIR_ZIP
    NAMES zip.h
    HINTS ${PC_LIBZIP_INCLUDE_DIRS} ${LIBZIP_INCLUDE_DIR_ZIP} ${_LIBZIP_VCPKG_HINTS})

find_path(LIBZIP_INCLUDE_DIR_ZIPCONF
    NAMES zipconf.h
    HINTS ${PC_LIBZIP_INCLUDE_DIRS} ${LIBZIP_INCLUDE_DIR_ZIPCONF} ${LIBZIP_INCLUDE_DIR_ZIP} ${_LIBZIP_VCPKG_HINTS})

set(_LIBZIP_STATIC_LIBS zip libzip libzip_static zipstatic libzip.a)
set(_LIBZIP_SHARED_LIBS zip libzip)

if(NOT LIBZIP_LIBRARY)
  if(USE_STATIC_LIBS)
    set(_LIBZIP_ORIG_SUFFIXES ${CMAKE_FIND_LIBRARY_SUFFIXES})
    # Prefer static builds but allow falling back to shared libs; include Windows .lib
    if(WIN32)
      set(CMAKE_FIND_LIBRARY_SUFFIXES ".lib" ".a")
    elseif(APPLE)
      set(CMAKE_FIND_LIBRARY_SUFFIXES ".a" ".dylib")
    else()
      set(CMAKE_FIND_LIBRARY_SUFFIXES ".a" ".so")
    endif()
    find_library(LIBZIP_LIBRARY
        NAMES ${_LIBZIP_STATIC_LIBS} ${_LIBZIP_SHARED_LIBS}
        HINTS ${PC_LIBZIP_LIBRARY_DIRS} ${_LIBZIP_VCPKG_HINTS})
    set(CMAKE_FIND_LIBRARY_SUFFIXES ${_LIBZIP_ORIG_SUFFIXES})
  else()
    find_library(LIBZIP_LIBRARY
        NAMES ${_LIBZIP_SHARED_LIBS} ${_LIBZIP_STATIC_LIBS}
        HINTS ${PC_LIBZIP_LIBRARY_DIRS} ${_LIBZIP_VCPKG_HINTS})
  endif()
endif()

set(LIBZIP_INCLUDE_DIR ${LIBZIP_INCLUDE_DIR_ZIP})
set(LIBZIP_INCLUDE_DIRS ${LIBZIP_INCLUDE_DIR_ZIP} ${LIBZIP_INCLUDE_DIR_ZIPCONF})
list(REMOVE_DUPLICATES LIBZIP_INCLUDE_DIRS)

# Accept imported target names
set(LIBZIP_LIBRARIES ${LIBZIP_LIBRARY})

include(FindPackageHandleStandardArgs)
FIND_PACKAGE_HANDLE_STANDARD_ARGS(
    LibZip DEFAULT_MSG
    LIBZIP_LIBRARY LIBZIP_INCLUDE_DIR_ZIP LIBZIP_INCLUDE_DIR_ZIPCONF)

mark_as_advanced(LIBZIP_LIBRARY LIBZIP_INCLUDE_DIR_ZIP LIBZIP_INCLUDE_DIR_ZIPCONF)

set(LIBZIP_VERSION 0)

if (LIBZIP_INCLUDE_DIR_ZIPCONF)
  FILE(READ "${LIBZIP_INCLUDE_DIR_ZIPCONF}/zipconf.h" _LIBZIP_VERSION_CONTENTS)
  if (_LIBZIP_VERSION_CONTENTS)
    STRING(REGEX REPLACE ".*#define LIBZIP_VERSION \"([0-9.]+)\".*" "\\1" LIBZIP_VERSION "${_LIBZIP_VERSION_CONTENTS}")
  endif ()
endif ()

set(LIBZIP_VERSION ${LIBZIP_VERSION} CACHE STRING "Version number of libzip")