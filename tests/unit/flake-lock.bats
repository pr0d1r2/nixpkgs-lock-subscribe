#!/usr/bin/env bats

setup() {
    load "${BATS_LIB_PATH}/bats-support/load.bash"
    load "${BATS_LIB_PATH}/bats-assert/load.bash"
}

# nixpkgs 3c1b4aef12b6d7161428c0a4caf721a9ebc69277 is the first revision pinned here
# shipping brotli 1.2.1 and ruby 3.4.12 (CVE-2026-111497, CVE-2026-97229).
# Any older pin, not just the previous one, would reintroduce the vulnerabilities.
@test "flake.lock pins nixpkgs no older than the revision with fixed brotli/ruby" {
    run sed -n '/"nixpkgs": {/,/}/s/.*"lastModified": \([0-9]*\).*/\1/p' flake.lock
    assert_success
    assert_output --regexp '^[0-9]+$'
    (( output >= 1796497007 ))
}
