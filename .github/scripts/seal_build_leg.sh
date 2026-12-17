#!/bin/bash
# ----------------------------------------------------------------------------
# One leg of the upstream `build` service command (docker/docker-compose.yaml),
# split across parallel CI legs so every leg finishes inside the CI budget:
#   1. install what this leg needs with tests skipped (SEAL_PREBUILD_ARGS, e.g.
#      "-pl <modules> -am"; empty = the whole reactor),
#   2. run upstream's `install` with tests on this leg's module set only
#      (SEAL_TEST_MODULES, a Maven -pl selector),
#   3. on the leg with SEAL_RUN_SHADING=true, upstream's testsuite-shading
#      integration-test run.
# The legs' SEAL_TEST_MODULES partition the reactor, so each test runs in one leg.
# TEST_FILTER (the test-filter dispatch input) narrows step 2 to the selected tests.
# ----------------------------------------------------------------------------
set -e

# -Pboringssl (as upstream's build-boringssl-static service) instead of the OpenSSL-dynamic
# linux-x86_64-fedora tcnative, so the BoringSSL-only SSL tests (PkiTestingTlsTest, the
# TLSv1.3/OpenSSL cases) run instead of skipping for a missing native library.
FLAGS="-Pboringssl -Dio.netty.testsuite.badHost=netty.io -Drevapi.skip=true -Dcheckstyle.skip=true -Dforbiddenapis.skip=true"
FILTER=""
if [ -n "$TEST_FILTER" ]; then
  FILTER="-Dtest=$TEST_FILTER -Dsurefire.failIfNoSpecifiedTests=false -DskipAutobahnTestsuite=true -DskipHttp2Testsuite=true"
fi

./mvnw -B -ntp clean install -DskipTests -DskipAutobahnTestsuite=true -DskipHttp2Testsuite=true $SEAL_PREBUILD_ARGS $FLAGS
./mvnw -B -ntp install -pl "$SEAL_TEST_MODULES" $FLAGS $FILTER

if [ "$SEAL_RUN_SHADING" = "true" ] && [ -z "$TEST_FILTER" ]; then
  cd testsuite-shading
  ../mvnw -B -ntp integration-test failsafe:verify -Dtcnative.classifier=linux-x86_64-fedora -Drevapi.skip=true -Dcheckstyle.skip=true -Dforbiddenapis.skip=true
fi
