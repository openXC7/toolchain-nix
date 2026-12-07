# The database the chipdb generator and the bitstream tools all read.
#
# Pinned to the openXC7/prjxray-db tip.  The engine's CI still names b12466df
# (PRJXRAY_DB_REV); since the previous pin (0c3504f2), #45-#53 add the zynq7
# xc7z015 fabric and its xc7z015clg485-{1,2,3} parts, IOB_Y0.LVDS_25.DIFF_TERM
# in LIOB33/RIOB33 for artix7, spartan7, zynq7 and kintex7,
# CFG_CENTER_MID.DNA_PORT.IN_USE for the same four families,
# GTPE2_COMMON.GTGREFCLK0_USED, and the monitor_bot XADC configuration, enable
# and site pin pips.
#
# The engine's CI revision is older than this tip because its workflow pins a
# reproducible database, not a compatibility boundary; the database format is
# unchanged and these commits add parts and fix bit rows.
{ lib, fetchFromGitHub }:

fetchFromGitHub {
  owner = "openXC7";
  repo = "prjxray-db";
  rev = "6ce4c9ce5126517ca7c688994629e4d2496575c7";
  hash = "sha256-u77NyFIewYHvq3fgVUUozGSsktvRRb7zbyCu7pG5f2w=";
}
