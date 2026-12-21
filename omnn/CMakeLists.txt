
include_directories(${CMAKE_CURRENT_SOURCE_DIR})

fold(
	rt
	storage
	math
)

include("${CMAKE_CURRENT_SOURCE_DIR}/../cmake/openmind-package.cmake")
