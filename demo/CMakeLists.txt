cmake_minimum_required( VERSION 3.13...99.99)

project( demo C)

set( MULLE_PROJECT_TYPE "Executable")

if( "$ENV{MULLE_SOURCETREE_CONFIG_NAME}" STREQUAL "aex-gl")
   add_compile_definitions( MULLE_CG_USE_AEX_GL=1)

   # CAOpenGLLayer is shared with the GLFW/SDL/Cairo builds. For the
   # aex-gl backend it needs the GLES2 entry points and the
   # modern-OpenGL shader path enabled explicitly.
   set_source_files_properties(
      ../src/CAOpenGLLayer.m
      src/main-aex-3d.m
      src/main-aex-gl-nanovg-filter.m
      PROPERTIES COMPILE_DEFINITIONS "MULLE_CG_HAVE_MODERN_OPENGL=1;MULLE_CG_GLVERSION=2"
                 COMPILE_FLAGS "-include GLES2/gl2.h")
endif()

### mulle-sde environment

# add cmake module paths to search path
set( MULLE_SDE_REFLECT_DIR "reflect")

if( NOT MULLE_SOURCETREE_CONFIG_NAME)
   set( MULLE_SOURCETREE_CONFIG_NAME "$ENV{MULLE_SOURCETREE_CONFIG_NAME}")
endif()
if( MULLE_SOURCETREE_CONFIG_NAME)
   set( MULLE_SDE_REFLECT_DIR "reflect.${MULLE_SOURCETREE_CONFIG_NAME}")
endif()

list( INSERT CMAKE_MODULE_PATH 0 "${CMAKE_CURRENT_SOURCE_DIR}/cmake/share")
list( INSERT CMAKE_MODULE_PATH 0 "${CMAKE_CURRENT_SOURCE_DIR}/cmake/${MULLE_SDE_REFLECT_DIR}")
list( INSERT CMAKE_MODULE_PATH 0 "${CMAKE_CURRENT_SOURCE_DIR}/cmake")


include( Environment)

include( Files)

include( IDESupport OPTIONAL)

include( Dependencies OPTIONAL)

foreach( SOURCE ${SOURCES})
   # get rid off src/main- prefix and .m suffix
   #             offset 9  length -9 - 2
   # ignore library "main.c" and "main.m" files, just in case
   #
   if( NOT (SOURCE MATCHES ".*/main\.[cm]$"))
      if( SOURCE MATCHES "^src/main-")
         list( APPEND DEMO_MAIN_SOURCES "${SOURCE}")
      else()
         list( APPEND DEMO_OTHER_SOURCES "${SOURCE}")
      endif()
   endif()
endforeach()

foreach( MAIN_SOURCE ${DEMO_MAIN_SOURCES})
   string( LENGTH "${MAIN_SOURCE}" MAIN_SOURCE_LENGTH)
   math( EXPR MAIN_SOURCE_LENGTH "${MAIN_SOURCE_LENGTH} - 11")
   string( SUBSTRING "${MAIN_SOURCE}" 9 ${MAIN_SOURCE_LENGTH} EXECUTABLE_NAME)

   set( SOURCES "${MAIN_SOURCE}" ${DEMO_OTHER_SOURCES})
   include( Executable)
   include( InstallExecutable)
   include( FinalOutput OPTIONAL)
   # only for Executable
   include( Motd OPTIONAL)
endforeach()

