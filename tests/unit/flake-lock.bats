#!/usr/bin/env bats

setup() {
    load "${BATS_LIB_PATH}/bats-support/load.bash"
    load "${BATS_LIB_PATH}/bats-assert/load.bash"
}

@test "flake.lock does not pin the nixpkgs revision with vulnerable brotli/ruby" {
    run grep -c '062346a6d85bc4b49dfaa61c986e9c5be21217d1' flake.lock
    assert_output "0"
}
