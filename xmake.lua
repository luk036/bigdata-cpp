-- xmake build for bigdata-cpp: a header-only C++17 library of streaming sketches.
-- CPU-only by default. Enable the optional CUDA HLL kernel with: xmake f --cuda=y

set_project("BigData")
set_version("0.1.1")
set_languages("cxx17")
set_license("MIT")

-- MSVC has no gcov runtime, so only add the coverage mode where it can work.
if is_plat("windows") then
    add_rules("mode.debug", "mode.release")
else
    add_rules("mode.debug", "mode.release", "mode.coverage")
end
set_defaultmode("release")

option("cuda")
    set_default(false)
    set_showmenu(true)
    set_description("Enable the optional CUDA HyperLogLog kernel (-DHAS_CUDA)")
option_end()

option("tests")
    set_default(true)
    set_showmenu(true)
    set_description("Build the doctest suite")
option_end()

option("standalone")
    set_default(true)
    set_showmenu(true)
    set_description("Build the standalone example")
option_end()

-- Coverage is gcov-based (GCC/Clang). MSVC has no gcov runtime, so warn instead
-- of silently pretending the build is instrumented.
if is_mode("coverage") and is_plat("windows") then
    print("warning: coverage mode requires GCC/Clang (gcov); MSVC builds will not be instrumented")
end

add_requires("doctest")
add_requires("cxxopts")

target("bigdata")
    set_kind("headeronly")
    add_headerfiles("include/(bigdata/*.hpp)")
    add_includedirs("include", {public = true})
    add_rules("utils.install.cmake_importfiles")

if has_config("tests") then
    target("BigDataTests")
        set_kind("binary")
        add_deps("bigdata")
        add_packages("doctest")
        add_files("test/source/*.cpp")
        add_tests("default")
        set_warnings("all", "extra")
        add_cxflags("/permissive-", "/utf-8", "/wd4819", {tools = {"cl", "clang_cl"}})
        if has_config("cuda") then
            add_rules("cuda")
            add_files("source/hll_gpu.cu")
            add_defines("HAS_CUDA")
        end
end

if has_config("standalone") then
    target("BigData")
        set_kind("binary")
        add_deps("bigdata")
        add_packages("cxxopts")
        add_files("standalone/source/*.cpp")
        set_warnings("all", "extra")
        add_cxflags("/permissive-", "/utf-8", "/wd4819", {tools = {"cl", "clang_cl"}})
        on_load(function (target)
            local inc = path.join(target:autogendir(), "include")
            os.mkdir(path.join(inc, "bigdata"))
            io.writefile(
                path.join(inc, "bigdata", "version.h"),
                '#pragma once\n\n#define BIGDATA_VERSION "0.1.1"\n'
            )
            target:add("includedirs", inc)
        end)
end
