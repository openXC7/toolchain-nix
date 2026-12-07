# openXC7/nextpnr — the engine the nextpnr-xilinx line continues into.
#
# Only the binary and the tools are built here; the chip databases are their
# own derivations (nix/nextpnr-chipdb.nix) because a family's database is
# minutes of generator time and the devshell needs several families.
#
# The executable the openXC7 makefiles call is `nextpnr-xilinx`: this package
# installs it as the flag-translating shim the repo itself ships in
# .github/scripts/nextpnr-xilinx-shim.sh, next to the real nextpnr-himbaechel.
# Renaming the binary would not work — the makefiles pass --xdc/--fasm, which
# nextpnr-himbaechel does not take — and teaching it the fork's CLI is an
# upstream change to a binary that serves every himbaechel uarch.
#
# 12b4fb47 is main's merge of #288.  Since the previous pin (42d06c5f), the
# xilinx uarch gained --timing-cal, whose calibration tables price each arc from
# silicon measurement, with the xc7a50t-1 slow corner matched to Vivado and an
# xc7vx485t-2 table, plus DSP48E1 arcs and per-input-pin LUT route-throughs;
# XADC, DNA_PORT.IN_USE, LVDS_25 DIFF_TERM in HR banks, XDC PULLUP/PULLDOWN/
# KEEPER, GTPE2_COMMON reference clocks on GTGREFCLK including a neighbour's,
# BUFH clocking routed through the global clocks and kept in its clock region,
# MMCME2 dynamic fine phase shift, several IDELAYCTRLs sharing a REFCLK, the
# xc7z015 device and the Zynq HP IOLOGIC sites; ICAPE2 placement and its
# ICAP.IN_USE, partial-reconfiguration windows, and the place-metrics,
# macro-region, replicate, sweep and sparse-refine options.  placer_heap takes
# a seed file, legalise-only and legalise-effort settings and an arc weight,
# and the static placer's wirelength exponent is relative to a net's bounding
# box.  Timing counts a clock's opposite-edge paths, RAMB36 read, address and
# data-in arcs, and leaves out the block RAM address cascade pips.  The frontend
# rejects a module that instantiates itself.
{ lib
, stdenv
, fetchFromGitHub
, cmake
, pkg-config
, python3
, boost
, eigen
, prjxray-db
}:

let
  src = fetchFromGitHub {
    owner = "openXC7";
    repo = "nextpnr";
    rev = "12b4fb47e13de471fe434ef957baebbf2c090545";
    hash = "sha256-+qE5vrhf3tLEH4isOsidubTL2nA+833QEWAvvr4Yhv0=";
    fetchSubmodules = true;
  };
in
stdenv.mkDerivation {
  pname = "nextpnr";
  version = "1.0.0";
  inherit src;

  nativeBuildInputs = [ cmake pkg-config python3 ];

  buildInputs = [ boost eigen ];

  cmakeFlags = [
    "-DARCH=himbaechel"
    "-DHIMBAECHEL_UARCH=xilinx"
    "-DBUILD_GUI=OFF"
    "-DBUILD_PYTHON=OFF"
    "-DBUILD_TESTS=OFF"
    "-DUSE_OPENMP=ON"
    "-DCMAKE_BUILD_TYPE=Release"
    # Configure needs the database even when no chipdb target is built.
    "-DHIMBAECHEL_PRJXRAY_DB=${prjxray-db}"
    # Empty on purpose.  Every device in this list gets a chipdb target, and
    # the `nextpnr-himbaechel` target DEPENDS on it (see the make rules for
    # nextpnr-himbaechel-xilinx-chipdb), so leaving the list at its default --
    # all fifteen dies -- turns what looks like a binary build into fifteen
    # xilinx_gen.py runs under one make -j: 1-2 GB of Python each, which
    # OOMed a 62 GB box.  The databases are their own derivations
    # (nix/nextpnr-chipdb.nix) and reach the binary through --chipdb.
    "-DHIMBAECHEL_XILINX_DEVICES="
  ];

  # Build the two targets the devshell needs, not `all`.
  buildPhase = ''
    runHook preBuild
    cmake --build . --target nextpnr-himbaechel bbasm --parallel $NIX_BUILD_CORES
    runHook postBuild
  '';

  # The cmake hook builds outside the unpacked tree, so every source path here
  # is ${src}-qualified; only the built artefacts are relative to $PWD.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp nextpnr-himbaechel bba/bbasm $out/bin/

    # The compatibility name.  Point BIN at our own binary so the shim works
    # when invoked by absolute path, not only via $out/bin on PATH.
    install -m755 ${src}/.github/scripts/nextpnr-xilinx-shim.sh $out/bin/nextpnr-xilinx
    substituteInPlace $out/bin/nextpnr-xilinx \
      --replace-fail 'BIN="nextpnr-himbaechel"' "BIN=\"$out/bin/nextpnr-himbaechel\""

    # The chipdb generator and everything its imports reach: xilinx_gen.py
    # appends gen/../../.. to sys.path and imports himbaechel_dbgen, computes
    # its default --metadata/--constids paths from its own location, and the
    # site metadata is the openXC7/nextpnr-xilinx-meta submodule.
    mkdir -p $out/share/nextpnr/himbaechel/uarch/xilinx
    cp -r ${src}/himbaechel/uarch/xilinx/gen $out/share/nextpnr/himbaechel/uarch/xilinx/
    cp -r ${src}/himbaechel/uarch/xilinx/meta $out/share/nextpnr/himbaechel/uarch/xilinx/
    cp ${src}/himbaechel/uarch/xilinx/constids.inc $out/share/nextpnr/himbaechel/uarch/xilinx/
    cp -r ${src}/himbaechel/himbaechel_dbgen $out/share/nextpnr/himbaechel/

    # fasm2frames and xc7frames2bit read the database too; keep the devshell's
    # PRJXRAY_DB_DIR pointing at one copy rather than a second fetch.
    mkdir -p $out/share/nextpnr/external
    cp -r ${prjxray-db} $out/share/nextpnr/external/prjxray-db

    runHook postInstall
  '';

  meta = with lib; {
    description = "Portable FPGA place and route tool (himbaechel xilinx uarch)";
    homepage = "https://github.com/openXC7/nextpnr";
    license = licenses.isc;
    mainProgram = "nextpnr-xilinx";
    platforms = platforms.unix;
  };
}
