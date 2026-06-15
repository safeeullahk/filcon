cmake_minimum_required(VERSION 3.10)

project(scanner_engine)

add_library(
        scanner_engine
        SHARED
        scanner_engine.cpp
)

set(OpenCV_DIR D:/openCV/sdk/native/jni)

find_package(OpenCV REQUIRED)

# ✅ ADD THIS (IMPORTANT)
target_include_directories(scanner_engine PRIVATE
        ${OpenCV_INCLUDE_DIRS}
        ${CMAKE_SOURCE_DIR}/include
)

target_link_libraries(scanner_engine ${OpenCV_LIBS} log)