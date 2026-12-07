# The frame tools (fasm2frames, xc7frames2bit) the chipdb generator's FASM is
# assembled with, and the `prjxray` Python package fasm2frames imports.
#
# Pinned to the openXC7/prjxray tip.  The engine's CI still names 54fea88c
# (PRJXRAY_REV); since the previous pin (1cd6ae3e), fasm2frames reports a
# missing database or part, values that do not fit and bad input without a
# traceback, and writes its output atomically (#57); the settings and fuzzers
# add the xc7z015 fabric with its xc7z015clg485 parts (#60) and map the xc7z007s
# to the xc7z010 fabric; PRJXRAY_USE_SYSTEM_LIBS builds against installed
# abseil, gflags, yaml-cpp and googletest (#61); download-latest-db.sh clones
# openXC7/prjxray-db (#118); and the fuzzers write one specimen where top.py
# fixes the seed (#119) and pin their documentation dependencies (#58).  The
# database format these tools read is unchanged.
{ stdenv, lib, fetchFromGitHub, cmake, git, python312Packages, eigen, python312
, ... }:
stdenv.mkDerivation rec {
  pname = "prjxray";
  version = "0.9.2";

  src = fetchFromGitHub {
    owner = "openXC7";
    repo = "prjxray";
    rev = "5b7b4ce06e7e3c15cc8eea73ad9d31f39bfe7f48";
    hash = "sha256-m6Y4/mU+dgZpbaZ2rCOPxaSYpXDRFZmj/M39JE0mkRo=";
    fetchSubmodules = true;
    leaveDotGit = true;
    postFetch = ''rm -rf $out/.git'';
  };

  nativeBuildInputs = [ cmake git ];
  buildInputs = [ python312Packages.boost python312 eigen ];

  # Add flags to fix compiling errors from the project being umaintained
  NIX_CFLAGS_COMPILE = "-include stdint.h -Wno-free-nonheap-object";

  patchPhase = ''
    sed -i 's/cmake /cmake -Wno-deprecated /g' Makefile
    sed -i 's/cmake /cmake -Wno-deprecated /g' Makefile
    sed -i 's/VERSION 3.5.0/VERSION 3.14.0/g' CMakeLists.txt
    sed -i '29 itarget_compile_options(libprjxray PUBLIC "-Wno-deprecated")' lib/CMakeLists.txt
  '';

  installPhase = ''
    mkdir -p $out/bin
    cp -v tools/xc7frames2bit tools/bitread tools/xc7patch $out/bin
    cp -v $srcs/utils/fasm2frames.py $out/bin/fasm2frames
    chmod 755 $out/bin/fasm2frames
    cp -v $srcs/utils/bit2fasm.py $out/bin/bit2fasm
    chmod 755 $out/bin/bit2fasm
    mkdir -p $out/usr/share/python3/
    cp -rv $srcs/prjxray $out/usr/share/python3/
  '';

  doCheck = false;

  meta = with lib; {
    description = "Xilinx series 7 FPGA bitstream documentation";
    homepage = "https://github.com/f4pga/prjxray";
    license = licenses.isc;
    platforms = platforms.all;
  };
}
