# Build ZMK firmware locally

Scripts for building ZMK keyboard firmware locally without using Docker on Apple
silicon macOS and Arch Linux.

## Overview

Build time comparison:

| Build Method         | Time            | Speedup        |
| -------------------- | --------------- | -------------- |
| GitHub Actions       | ~2 minutes      | 1x             |
| Local (Apple M1 Pro) | **~12 seconds** | **10x faster** |
| Local (Apple M3 Pro) | **~7 seconds**  | **17x faster** |

**GitHub Actions** is significantly slower because it runs on fresh VM every
time.

> [!NOTE]
> This `README.md` is for instructions only. You **_DO NOT_** have to clone this
> repository.

## Table of contents

- [Structure](#structure)

- [1. setup.sh](#1-setupsh)
  - [1.1 Run setup script](#11-run-setup-script)
  - [1.2 What setup script does](#12-what-setup-script-does)
  - [1.3 Initialize workspace](#13-initialize-workspace)

- [2. build.sh](#2-buildsh)
  - [2.1 Run build script](#21-run-build-script)
  - [2.2 What build script does](#22-what-build-script-does)
  - [2.3 Build options](#23-build-options)
  - [2.4 Generated firmware files](#24-generated-firmware-files)

- [3. Troubleshooting](#3-troubleshooting)
  - [3.1 Configuring incomplete, errors occurred!](#31-configuring-incomplete-errors-occurred)
  - [3.2 Invalid SHIELD;](#32-invalid-shield)

- [See also](#see-also)

---

## Structure

Recommended structure:

```txt
~/zmk
  ├── .venv/
  ├── corne-zmk/
  ├── charbdis-zmk/
  └── zephyr-sdk-0.17.0/
```

1. Clone your keyboard repositrories under `~/zmk` directory.
2. Execute `setup.sh` and `build.sh` scripts from one of the keyboard
  repositrory.
3. `.venv` and `zephyr-sdk-0.17.0` will be created and downloaded by `setup.sh`.

> [!TIP]
> Add `.west`, `build`, `modules`, `zephyr`, `zmk` and `output` directories to
> `.gitignore`.

---

## 1. setup.sh

### 1.1 Run setup script

> [!IMPORTANT]
> Run the following commands from a ZMK keyboard repositrory.

```sh
curl -fLO https://raw.githubusercontent.com/unemotioned/zmk-local-build/main/setup.sh

# Make script executable
chmod +x setup.sh

./setup.sh
```

### 1.2 What setup script does

1. Install dependencies.

- `base-devel`: For Arch Linux only.
- `ccache`
- `cmake`
- `dtc`
- `gperf`
- `install`
- `llvm`
- `ninja`
- `openocd`
- `python3`
- `qemu`
- `wget`: For Downloading Zephyr SDK
- `yq`: For parsing `build.yaml`.

2. Download Zephyr SDK 0.17.0 under `~/zmk` and set it up.
3. Create Python virtual environment at `~/zmk/.venv`.
4. Install West.
5. Initialize workspace with West.
6. Download the `build.sh` script.

### 1.3 Initialize workspace

> [!IMPORTANT]
> You need to setup Zephyr SKD and install West in Python virtual environment
> only once, but each ZMK keyboard repository needs to be initialized
> separately.

```sh
source ~/zmk/.venv/bin/activate

west init -l config && west update && west zephyr-export
```

1. Activates Python virtual environment.
2. Initialize west workspace.
3. Fetch project dependencies.
4. Export zephyr cmake package.

---

## 2. build.sh

### 2.1 Run build script

```sh
./build.sh
```

With arguments:

```sh
./build.sh -r -c
```

- `-r`: Build reset file
- `-c`: Perform clean build

### 2.2 What build script does

1. Parse `build.yaml` with `yq` to get **Board** and **Shield** names.
2. Activates the Python virtual environment.
3. Export the Zephyr SDK environment variables.
4. Builds the left and right keyboard halves.
5. Builds the settings-reset firmware when enabled.
6. Backs up previously generated firmware files to `output/bak`.
7. Copies the generated UF2 files into `output`.
8. Prompt to open `output`.

### 2.3 Build options

The build script uses the following West and CMake options:

| Option                           | Description                                          |
| -------------------------------- | ---------------------------------------------------- |
| `west build`                     | Invokes the Zephyr build system.                     |
| `-d`                             | Specifies the build directory.                       |
| `-p always`                      | Performs a pristine build.                           |
| `-b`                             | Specifies the target board.                          |
| `-s`                             | Specifies the application source directory.          |
| `--`                             | Separates West arguments from CMake arguments.       |
| `-DSHIELD`                       | Specifies the ZMK keyboard shield.                   |
| `-DZMK_CONFIG`                   | Specifies the ZMK configuration directory.           |
| `-DBOARD_ROOT`                   | Adds a custom board root directory.                  |
| `-DCMAKE_POLICY_VERSION_MINIMUM` | Sets the minimum CMake policy compatibility version. |

### 2.4 Generated firmware files

After a successful build, the generated UF2 files are available at:

| Firmware       | Output path                           |
| -------------- | ------------------------------------- |
| Left half      | `build/left/zephyr/zmk.uf2`           |
| Right half     | `build/right/zephyr/zmk.uf2`          |
| Settings reset | `build/settings_reset/zephyr/zmk.uf2` |

---

## 3. Troubleshooting

### 3.1 `Configuring incomplete, errors occurred!`

Remove `build` directory and then try running `build.sh` again.

### 3.2 `Invalid SHIELD;`

If you have the `board/` outside `config/` then West will not find it and fail
at build time.

- Move `board/` under `config/`

Or

- Add following option at the `$ west build` to make it look at `board/` under
  project root.

```sh
west build -- -DBOARD_ROOT="$PWD"
```

In `build.sh` change it to:

```sh
west build \
    -d "$build_dir" \
    -p always \
    -b "$controller" \
    -s zmk/app \
    -- \
    -DSHIELD="$shield" \
    -DZMK_CONFIG="$ROOT_DIR/config" \
    -DBOARD_ROOT="$ROOT_DIR" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5
```

---

## See also

- [ZMK Documentation](https://zmk.dev/docs)
- [ZMK Firmware Repository](https://github.com/zmkfirmware/zmk)
- [Zephyr Documentation](https://docs.zephyrproject.org/)
- [Zephyr SDK Releases](https://github.com/zephyrproject-rtos/sdk-ng/releases)
- [West Documentation](https://docs.zephyrproject.org/latest/develop/west/index.html)
