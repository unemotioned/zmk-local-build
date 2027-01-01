#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

zmk_dir="$HOME/zmk"
venv_dir="$zmk_dir/.venv"

function mac_install_deps() {
    brew install \
        cmake ninja gperf python3 ccache qemu dtc wget openocd llvm yq
}

function arch_install_deps() {
    sudo pacman -Syu --needed \
        cmake ninja gperf python ccache qemu dtc wget openocd llvm base-devel yq
}

function setup_zephyr() {
    local zephyr
    if [[ "$OSTYPE" == darwin* ]]; then
        zephyr='zephyr-sdk-0.17.0_macos-aarch64.tar.xz'
    else
        zephyr='zephyr-sdk-0.17.0_linux-x86_64.tar.xz'
    fi

    cd "$zmk_dir"

    if [[ -d 'zephyr-sdk-0.17.0' ]]; then
        return 0
    fi

    wget "https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v0.17.0/$zephyr"
    tar -xf "$zephyr"

    cd zephyr-sdk-0.17.0
    ./setup.sh

    rm "$zmk_dir/$zephyr"
}

function make_venv() {
    if [[ ! -d "$venv_dir" ]]; then
        python3 -m venv "$venv_dir"
    else
        printf '%s\n' "$venv_dir already exists"
    fi
}

function init_west() {
    cd "$SCRIPT_DIR"

    # shellcheck disable=SC1091
    source "$venv_dir/bin/activate"

    pip3 install -U pip
    pip3 install west pyelftools

    if [[ ! -d ".west" ]]; then
        # initialize west workspace
        west init -l config
        # fetch project dependencies
        west update
        # export zephyr cmake package
        west zephyr-export
    else
        printf '%s\n' 'The .west directory already exists. Remove it and run it again.'
        sleep 1.5
    fi
}

function download_build_script() {
    if [[ ! -f build.sh ]]; then
        curl -fLO \
            https://raw.githubusercontent.com/unemotioned/zmk-local-build/main/build.sh
    fi

    [[ -x build.sh ]] || chmod +x build.sh
}

# ==============================================================================
# Entry point
# ==============================================================================

clear -x || true

while true; do
    read -rp 'Is this a ZMK repository? [y/n]: ' answer

    if [[ "${answer,,}" == y ]] || [[ "${answer,,}" == 'yes' ]]; then
        break

    elif [[ "${answer,,}" == n ]] || [[ "${answer,,}" == 'no' ]]; then
        printf '%s\n' 'Please run this script from ZMK repository'
        exit 1

    else
        printf '%s\n' 'Answer in \"y\" or \"n\".'
    fi
done

case "$OSTYPE" in
darwin*)
    mac_install_deps
    ;;
linux*)
    if [[ -f /etc/arch-release ]]; then
        arch_install_deps
    else
        printf '%s\n' 'This script only works with Apple silicon macOS or Arch Linux'
        exit 1
    fi
    ;;
*)
    printf '%s\n' 'This script only works with Apple silicon macOS or Arch Linux'
    exit 1
    ;;
esac

setup_zephyr

make_venv

init_west

download_build_script

clear -x || true

printf '================================================================================\n'
printf '%s\n' 'Setup complete!'
printf '%s\n' 'Run the following command to build ZMK firmware'
printf '%s\n' '$ ./build.sh'
printf '================================================================================\n'
