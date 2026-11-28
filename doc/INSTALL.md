# Raytracer — Installation Guide

This guide covers how to install all required dependencies and build the Raytracer project on every major OS and architecture.

---

## Prerequisites

| Dependency     | Minimum Version | Purpose                                      |
|----------------|-----------------|----------------------------------------------|
| **CMake**      | 3.16            | Build system                                 |
| **C++ compiler** | C++20 support (GCC 10+, Clang 12+, MSVC 19.29+) | Compilation |
| **SFML**       | 2.5             | Real-time graphical display (window, system, graphics, audio) |
| **libconfig++**| —               | Scene configuration file parsing (`.cfg`)    |
| **dl** (libdl) | —              | Dynamic library loading (`dlopen`/`dlsym`) — included on Linux/macOS |

---

## Linux

### Ubuntu / Debian (x86_64 & ARM64)

```bash
# Update package lists
sudo apt update

# Install build tools
sudo apt install -y build-essential cmake g++

# Install SFML 2.5
sudo apt install -y libsfml-dev

# Install libconfig++
sudo apt install -y libconfig++-dev
```

### Fedora / RHEL / CentOS (x86_64 & ARM64)

```bash
# Install build tools
sudo dnf groupinstall -y "Development Tools"
sudo dnf install -y cmake gcc-c++

# Install SFML
sudo dnf install -y SFML-devel

# Install libconfig++
sudo dnf install -y libconfig-devel
```

### Arch Linux / Manjaro (x86_64 & ARM64)

```bash
# Install build tools
sudo pacman -S --noconfirm base-devel cmake

# Install SFML
sudo pacman -S --noconfirm sfml

# Install libconfig
sudo pacman -S --noconfirm libconfig
```

### openSUSE (x86_64 & ARM64)

```bash
# Install build tools
sudo zypper install -y cmake gcc-c++ make

# Install SFML
sudo zypper install -y libsfml2-devel

# Install libconfig++
sudo zypper install -y libconfig-devel libconfig++-devel
```

### Alpine Linux (x86_64 & ARM64)

```bash
# Install build tools
apk add build-base cmake g++

# Install SFML
apk add sfml-dev

# Install libconfig
apk add libconfig-dev
```

### NixOS / Nix package manager

```bash
nix-shell -p cmake gnumake gcc sfml libconfig
```

---

## macOS

### macOS (Intel x86_64 & Apple Silicon ARM64 / M1–M4)

Using **Homebrew** (recommended):

```bash
# Install Homebrew if not installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install build tools (CMake)
brew install cmake

# Install SFML 2.5
brew install sfml

# Install libconfig
brew install libconfig

# If you are on Apple Silicon (M1/M2/M3/M4) or Homebrew is installed in /opt/homebrew (default for recent Intel Macs), you must tell CMake where to find Homebrew packages:
#
#   export CMAKE_PREFIX_PATH="/opt/homebrew"
#   cmake -DCMAKE_PREFIX_PATH=/opt/homebrew ..
#
# Or, if using CLion, add this to your CMake options:
#   -DCMAKE_PREFIX_PATH=/opt/homebrew
#
# This ensures CMake can find libconfig++ headers and libraries installed by Homebrew.
```

> **Note for Apple Silicon (M1/M2/M3/M4):** Homebrew installs to `/opt/homebrew`. You may need to set the following before running CMake:
>
> ```bash
> export CMAKE_PREFIX_PATH="/opt/homebrew"
> ```
>
> Or pass it directly:
>
> ```bash
> cmake -DCMAKE_PREFIX_PATH=/opt/homebrew ..
> ```

Using **MacPorts** (alternative):

```bash
sudo port install cmake sfml libconfig-hr
```

---

## Windows

### Windows (x86_64) — Using vcpkg

```powershell
# 1. Install Visual Studio 2022 with "Desktop development with C++" workload
#    (includes MSVC C++20 compiler and CMake integration)

# 2. Clone and bootstrap vcpkg
git clone https://github.com/microsoft/vcpkg.git
cd vcpkg
.\bootstrap-vcpkg.bat

# 3. Install dependencies
.\vcpkg install sfml:x64-windows
.\vcpkg install libconfig:x64-windows

# 4. Integrate with system (makes packages available to CMake)
.\vcpkg integrate install
```

Then build with:

```powershell
cmake -B build -DCMAKE_TOOLCHAIN_FILE=<path-to-vcpkg>/scripts/buildsystems/vcpkg.cmake
cmake --build build --config Release
```

> **Note:** The plugin system uses `dlopen`/`dlsym` (POSIX). On Windows, you would need to adapt `Wrapper.cpp` to use `LoadLibrary`/`GetProcAddress` or use a compatibility layer like **dlfcn-win32**:
>
> ```powershell
> .\vcpkg install dlfcn-win32:x64-windows
> ```

### Windows (x86_64) — Using MSYS2 / MinGW

```bash
# Install MSYS2 from https://www.msys2.org/

# Open MSYS2 UCRT64 terminal, then:
pacman -Syu
pacman -S --noconfirm mingw-w64-ucrt-x86_64-cmake
pacman -S --noconfirm mingw-w64-ucrt-x86_64-gcc
pacman -S --noconfirm mingw-w64-ucrt-x86_64-sfml
pacman -S --noconfirm mingw-w64-ucrt-x86_64-libconfig
```

### Windows — Using WSL2 (Recommended for full compatibility)

Since the project uses POSIX `dlopen`/`dlsym`, the easiest approach on Windows is **WSL2**:

```powershell
# Enable WSL2 (PowerShell as Administrator)
wsl --install -d Ubuntu
```

Then open the Ubuntu terminal and follow the **Ubuntu / Debian** instructions above. For SFML display output, ensure WSLg is enabled (default on Windows 11).

---

## FreeBSD (x86_64 & ARM64)

```bash
# Install build tools
pkg install cmake

# Install SFML
pkg install sfml

# Install libconfig
pkg install libconfig
```

---

## Building the Project

Once all dependencies are installed, the build steps are the same on every platform:

```bash
# Clone the repository (if not already done)
git clone https://github.com/AlexandreDFM/Raytracer.git
cd Raytracer

# Create build directory and configure
mkdir -p build && cd build
cmake ..

# Build (use -j for parallel compilation)
cmake --build . -j$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)

# Return to project root (executable is placed here)
cd ..
```

After building, you will find:
- `./raytracer` — the main executable
- `./plugins/` — all plugin shared libraries (`raytracer_*.so` or `raytracer_*.dylib`)

---

## Running

```bash
# Render a scene
./raytracer scenes/sceneTuto.cfg

# Headless rendering (scenes without a "graphical" block)
./raytracer scenes/scene.cfg
```

The output image is saved as `image.ppm` in the project root.

---

## Troubleshooting

### SFML not found by CMake

If CMake reports `Could NOT find SFML`, try specifying the path:

```bash
# Linux / macOS
cmake -DSFML_DIR=/usr/lib/cmake/SFML ..

# macOS Apple Silicon (Homebrew)
cmake -DCMAKE_PREFIX_PATH=/opt/homebrew ..

# Custom SFML install
cmake -DSFML_DIR=/path/to/sfml/lib/cmake/SFML ..
```

### libconfig++ not found

Make sure the development package is installed (the `-dev` or `-devel` suffix):

```bash
# Debian/Ubuntu
sudo apt install libconfig++-dev

# Fedora
sudo dnf install libconfig-devel

# Arch
sudo pacman -S libconfig
```

### `dlopen` / `dlsym` not found (link error)

This typically only happens on minimal Linux installs. Install the libc development package:

```bash
# Debian/Ubuntu
sudo apt install libc6-dev

# Fedora
sudo dnf install glibc-devel
```

### macOS: `library not loaded` at runtime

If plugins can't find SFML dylibs at runtime:

```bash
export DYLD_LIBRARY_PATH="/opt/homebrew/lib:$DYLD_LIBRARY_PATH"
```

### Compiler doesn't support C++20

Ensure your compiler is recent enough:

| Compiler | Minimum Version |
|----------|-----------------|
| GCC      | 10              |
| Clang    | 12              |
| MSVC     | 19.29 (VS 2019 16.10+) |

```bash
# Check versions
g++ --version
clang++ --version
```

On Ubuntu, install a newer GCC if needed:

```bash
sudo apt install g++-12
export CXX=g++-12
cmake ..
```
