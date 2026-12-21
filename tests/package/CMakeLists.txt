cmake_minimum_required(VERSION 3.20)
project(openmind_consumer LANGUAGES CXX)

find_package(openmind CONFIG REQUIRED)
add_executable(consumer main.cpp)
target_link_libraries(consumer PRIVATE OpenMind::math)

enable_testing()
add_test(NAME openmind_consumer COMMAND consumer)
