cmake_minimum_required(VERSION 3.14)
project(anymouse_platform LANGUAGES CXX)
set(PLUGIN_NAME "anymouse_platform_plugin")
add_library(${PLUGIN_NAME} SHARED
  anymouse_platform_plugin_c_api.cpp
)
apply_standard_settings(${PLUGIN_NAME})
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include"
)
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter flutter_wrapper_plugin)
set(anymouse_platform_bundled_libraries "" PARENT_SCOPE)
