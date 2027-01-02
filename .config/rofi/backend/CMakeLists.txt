cmake_minimum_required(VERSION 3.20)
project(rofi_apps LANGUAGES CXX)

find_package(PkgConfig REQUIRED)
pkg_check_modules(DEPS REQUIRED IMPORTED_TARGET gio-unix-2.0 json-glib-1.0 libmpdec++)
add_executable(rofi-apps src/main.cpp src/applications.cpp src/queries.cpp src/windows.cpp src/emoji.cpp)
target_compile_features(rofi-apps PRIVATE cxx_std_23)
target_compile_options(rofi-apps PRIVATE -Wall -Wextra -Wpedantic)
target_link_libraries(rofi-apps PRIVATE PkgConfig::DEPS)

enable_testing()
add_test(NAME launcher COMMAND bash "${CMAKE_CURRENT_SOURCE_DIR}/test.sh" $<TARGET_FILE:rofi-apps>)
