cmake_minimum_required(VERSION 3.18.1)
project(crashdiag C)

add_library(crashdiag SHARED crashdiag.c)

target_link_options(crashdiag PRIVATE "-Wl,-z,max-page-size=16384")
target_link_libraries(crashdiag log dl)
