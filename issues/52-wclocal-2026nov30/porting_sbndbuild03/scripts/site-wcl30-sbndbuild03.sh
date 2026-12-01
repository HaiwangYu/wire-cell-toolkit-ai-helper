# Issue 52: site config for bin/run-pairs.sh on sbndbuild03 with the Nov30 release (scripts/setup-wcl30.sh).
# WCL_SETUP (host env, passed into the SL7 wrapper) picks the release: default Nov30; e.g. the issue-48
# setup-wcl.sh for a Nov16 baseline.  WCL_NO_RELEASE_ENV=1 runs the Nov30 build with every new knob off.
# The owner's load rules: at most half the machine (cores 32-63), half that 08:00-20:00.
source /exp/sbnd/app/users/yuhw/sbnd-wirecell-production/aurora/site/fnal-sbndbuild03.sh
export WC_SL7_SETUP=${WCL_SETUP:-/exp/sbnd/data/users/yuhw/wire-cell-toolkit-ai-helper/issues/52-wclocal-2026nov30/porting_sbndbuild03/scripts/setup-wcl30.sh}
export WC_MAXPAR=${WC_MAXPAR:-28} WC_DAY_MAXPAR=${WC_DAY_MAXPAR:-14}
export WC_DV2_BUNDLE=dv2max/sbnd/aurora_space/bundle.json
export GODEBUG=asyncpreemptoff=1
