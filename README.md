# Raytracer

A modular path-tracing raytracer built in **C++20** with a fully dynamic **plugin architecture**. Every primitive, material, texture, light and display backend is compiled as a separate shared library and loaded at runtime via `dlopen`/`dlsym`.

Developed as an EPITECH project (`B-OOP-400`).

<p align="center">
  <img src="./screenshots/SceneConeCylinder.png" alt="End Tutorial Render" width="600"/>
</p>

---

## Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Installation](#installation)
- [Building](#building)
- [Usage](#usage)
- [Scene Configuration](#scene-configuration)
  - [Camera](#camera)
  - [Graphical Display](#graphical-display-optional)
  - [Primitives](#primitives)
  - [Materials](#materials)
  - [Textures](#textures)
  - [Lights](#lights)
- [Keyboard Controls](#keyboard-controls)
- [Rendering Pipeline](#rendering-pipeline)
- [Plugin System](#plugin-system)
  - [Creating a New Plugin](#creating-a-new-plugin)
- [Project Structure](#project-structure)
- [Class Reference](#class-reference)
- [Design Patterns](#design-patterns)
- [Screenshots](#screenshots)
- [Authors](#authors)

---

## Features

| Category       | Details                                                                                   |
|----------------|-------------------------------------------------------------------------------------------|
| **Primitives** | Sphere, Plane, Rectangle (XY/XZ/YZ), Cylinder, Cone                                      |
| **Materials**  | Lambertian (diffuse), Metal (reflective + fuzz), Dielectric (glass, Snell + Schlick), Diffuse Light (emissive) |
| **Textures**   | Solid Color, Checkerboard, Perlin Noise (with turbulence)                                 |
| **Lights**     | Ambient, Point, Directional                                                               |
| **Display**    | SFML 2.5 real-time preview with progressive rendering                                     |
| **Output**     | PPM image file (`image.ppm`), PNG screenshots via SFML                                    |
| **Rendering**  | Recursive path tracing — 100 samples/pixel, 50 bounces max, gamma 2.0 correction         |
| **Threading**  | Automatic multi-threaded rendering (auto-detects CPU cores)                               |
| **Plugins**    | Fully modular — add new primitives/materials/textures without modifying the core           |
| **Config**     | Scene description via libconfig `.cfg` files                                              |
| **Hot-reload** | Press **R** to restart and re-read the scene file without recompiling                     |

---

## Architecture

```
Main → Core → Factory → Wrapper (dlopen/dlsym) → Plugin .so/.dylib files
              ↓
         LibConfig (libconfig++) → .cfg scene files
              ↓
         Camera + HittableList (world) → render threads → PPM output + optional SFML display
```

**Execution flow:**

1. `main()` validates arguments, creates `Core(scenePath, "plugins")`, calls `core.run()`
2. `Core` constructor loads the `Factory` (scans all `.so`/`.dylib` in `plugins/`), parses the scene via `LibConfig`, creates `Camera`, objects, and lights
3. `Core::run()` divides the image into horizontal bands and spawns one `std::thread` per CPU core
4. Each thread calls `Core::render()`, firing 100 rays per pixel with recursive `RayColor()` (up to 50 bounces)
5. If SFML is enabled, a dedicated display thread updates the window progressively
6. Output is written to `image.ppm`; the rendering loop supports pause, restart, and screenshot via keyboard

---

## Installation

See [INSTALL.md](INSTALL.md) for detailed, platform-specific installation instructions covering:

- **Linux** — Ubuntu/Debian, Fedora/RHEL, Arch, openSUSE, Alpine, NixOS
- **macOS** — Intel x86_64 & Apple Silicon ARM64 (Homebrew & MacPorts)
- **Windows** — vcpkg, MSYS2/MinGW, WSL2
- **FreeBSD**

### Quick Start (Ubuntu/Debian)

```bash
sudo apt update
sudo apt install -y build-essential cmake g++ libsfml-dev libconfig++-dev
```

### Quick Start (macOS — Homebrew)

```bash
brew install cmake sfml libconfig
```

---

## Building

```bash
mkdir -p build && cd build
cmake ..
cmake --build . -j$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)
cd ..
```

This produces:
- `./raytracer` — the main executable
- `./plugins/` — all plugin shared libraries (`raytracer_*.so` or `raytracer_*.dylib`)

### Compiled Plugins

| Plugin File                  | Type      | Description            |
|------------------------------|-----------|------------------------|
| `raytracer_sphere.so`        | Primitive | Sphere                 |
| `raytracer_plane.so`         | Primitive | Infinite plane         |
| `raytracer_rectangle.so`     | Primitive | Axis-aligned rectangle |
| `raytracer_cylinder.so`      | Primitive | Cylinder               |
| `raytracer_cone.so`          | Primitive | Cone                   |
| `raytracer_lambertian.so`    | Material  | Diffuse (Lambertian)   |
| `raytracer_metal.so`         | Material  | Reflective metal       |
| `raytracer_dielectric.so`    | Material  | Glass / transparent    |
| `raytracer_diffuse_light.so` | Material  | Emissive light         |
| `raytracer_point.so`         | Light     | Point light            |
| `raytracer_directional.so`   | Light     | Directional light      |
| `raytracer_ambient.so`       | Light     | Ambient light          |
| `raytracer_checker.so`       | Texture   | Checkerboard pattern   |
| `raytracer_noise.so`         | Texture   | Perlin noise           |
| `raytracer_sfml.so`          | Display   | SFML window            |
| `raytracer_threads.so`       | Thread    | Threading support      |

---

## Usage

```
USAGE: ./raytracer <SCENE_FILE>
    SCENE_FILE: scene configuration (.cfg file)
```

```bash
# Render with SFML real-time preview
./raytracer scenes/sceneTuto.cfg

# Headless rendering (scenes without a "graphical" block output only image.ppm)
./raytracer scenes/scene.cfg

# Display help
./raytracer --help
```

The output image is saved as `image.ppm` in the project root directory.

---

## Scene Configuration

Scene files use the [libconfig](https://hyperrealm.github.io/libconfig/) format (`.cfg`). A scene file contains up to four top-level blocks: `graphical`, `camera`, `primitives`, and `lights`.

### Camera

```cfg
camera:
{
    resolution = { width = 1280; height = 720; };
    position   = { x = -2.0; y = 2.0; z = 1.0; };    # Camera position (lookFrom)
    rotation   = { x = 0.0;  y = 0.0; z = -1.0; };   # Look-at target point
    vectorUp   = { x = 0.0;  y = 1.0; z = 0.0; };    # Up vector
    fieldOfView = 90.0;                                 # FOV in degrees
};
```

| Field          | Type    | Description                              |
|----------------|---------|------------------------------------------|
| `resolution`   | `{w,h}` | Render resolution in pixels             |
| `position`     | `{x,y,z}` | Camera origin (look-from point)       |
| `rotation`     | `{x,y,z}` | Look-at target point                  |
| `vectorUp`     | `{x,y,z}` | View-up vector (usually `{0,1,0}`)   |
| `fieldOfView`  | `double` | Vertical field of view in degrees      |

### Graphical Display (Optional)

If this block is present, an SFML window opens for real-time progressive rendering. If omitted, rendering is headless (PPM only).

```cfg
graphical:
{
    library    = "SFML";
    title      = "Raytracer";
    resolution = { width = 1280; height = 720; };
    fps        = 60;
};
```

| Field        | Type     | Description                         |
|--------------|----------|-------------------------------------|
| `library`    | `string` | Display library name (`"SFML"`)     |
| `title`      | `string` | Window title                        |
| `resolution` | `{w,h}`  | Window size (can differ from camera) |
| `fps`        | `int`    | Frame rate limit                    |

### Primitives

All primitives are defined inside the `primitives` block as named arrays.

#### Sphere

```cfg
primitives:
{
    spheres = (
        {
            position = { x = 0.0; y = 0.0; z = -1.0; };
            r = 0.5;                          # Radius (negative = hollow sphere)
            material = "lambertian";
            color = { r = 0.7; g = 0.3; b = 0.3; };
            fuzz = 0.0;
        }
    );
};
```

| Field      | Type     | Description                                                  |
|------------|----------|--------------------------------------------------------------|
| `position` | `{x,y,z}` | Center of the sphere                                       |
| `r`        | `double`  | Radius (use negative for a hollow/inverted sphere)          |
| `material` | `string`  | `"lambertian"`, `"metal"`, `"dielectric"`, `"diffuse_light"` |
| `color`    | `{r,g,b}` | Color in `[0, 1]` float range                              |
| `fuzz`     | `double`  | Fuzz for metal (0=mirror), refraction index for dielectric  |
| `texture`  | `string`  | *(optional)* `"checker"` or `"noise"` — overrides solid color |
| `value1`–`value6` | `double` | *(optional)* Texture parameters                     |

#### Plane

```cfg
planes = (
    {
        normal   = { x = 0.0; y = -1.0; z = 0.0; };
        distance = 0.0;
        material = "lambertian";
        color    = { r = 1.0; g = 0.7; b = 0.0; };
        fuzz     = 0.0;
    }
);
```

| Field      | Type       | Description                      |
|------------|------------|----------------------------------|
| `normal`   | `{x,y,z}` | Plane normal vector              |
| `distance` | `double`   | Distance from origin along normal |
| `texture`  | `string`   | *(optional)* `"checker"` or `"noise"` |
| `value1`–`value6` | `double` | *(optional)* Texture parameters |

#### Rectangle

```cfg
rectangles = (
    {
        position = { x = -1.0; y = 0.0; z = -0.5; };
        x0 = 0.0;  x1 = 1.5;
        y0 = 0.0;  y1 = 1.0;
        k  = -2.0;
        material = "diffuse_light";
        color    = { r = 0.8; g = 0.8; b = 0.0; };
        fuzz     = 0.0;
    }
);
```

| Field      | Type       | Description                      |
|------------|------------|----------------------------------|
| `position` | `{x,y,z}` | Offset position                  |
| `x0`, `x1` | `double`  | X bounds                         |
| `y0`, `y1` | `double`  | Y bounds                         |
| `k`        | `double`   | Position on the remaining axis   |

#### Cylinder

```cfg
cylinders = (
    {
        position = { x = 3.0; y = 0.0; z = -1.0; };
        r = 0.5;
        h = 0.5;
        material = "lambertian";
        color    = { r = 0.7; g = 0.3; b = 0.3; };
        fuzz     = 0.0;
    }
);
```

| Field      | Type       | Description       |
|------------|------------|-------------------|
| `position` | `{x,y,z}` | Base center       |
| `r`        | `double`   | Radius            |
| `h`        | `double`   | Height            |

#### Cone

```cfg
cones = (
    {
        position = { x = -0.25; y = 1.0; z = 0.0; };
        r = 0.25;
        h = 1.0;
        material = "lambertian";
        color    = { r = 0.7; g = 0.3; b = 0.3; };
        fuzz     = 0.0;
    }
);
```

| Field      | Type       | Description       |
|------------|------------|-------------------|
| `position` | `{x,y,z}` | Apex position     |
| `r`        | `double`   | Base radius       |
| `h`        | `double`   | Height            |

### Materials

Materials are specified per-primitive via the `material` and `fuzz` fields.

| Material         | `material` value   | Behavior                                                                 |
|------------------|--------------------|--------------------------------------------------------------------------|
| **Lambertian**   | `"lambertian"`     | Diffuse scattering via random unit vector. Supports solid color or texture albedo. |
| **Metal**        | `"metal"`          | Specular reflection with configurable `fuzz` (0 = perfect mirror, up to 1). |
| **Dielectric**   | `"dielectric"`     | Glass/transparent: refraction using Snell's law with Schlick's reflectance approximation. `fuzz` = index of refraction (e.g., 1.5 for glass). |
| **Diffuse Light** | `"diffuse_light"` | Emissive material — does not scatter rays, emits the configured color.   |

### Textures

Textures override the solid color for **Lambertian** materials. Add `texture` and `value1`–`value6` fields to a primitive:

#### Checkerboard

```cfg
texture = "checker";
value1 = 0.0;  value2 = 0.0;  value3 = 0.0;    # Color A (RGB)
value4 = 1.0;  value5 = 1.0;  value6 = 1.0;    # Color B (RGB)
```

Creates an alternating two-color pattern based on sine functions of the coordinates.

#### Perlin Noise

```cfg
texture = "noise";
value1 = 4.0;    # Scale factor (higher = more detail)
```

Generates a procedural noise texture using Perlin noise with turbulence.

### Lights

```cfg
lights:
{
    # Ambient light — sets the background color for rays that hit nothing
    ambient = {
        color = { r = 0.8; g = 0.8; b = 1.0; };
    };

    # Point lights (array)
    point = (
        {
            position = { x = 0.0; y = 0.0; z = 0.0; };
            color    = { r = 0.8; g = 0.8; b = 0.0; };
        }
    );

    # Directional lights (array)
    directional = (
        {
            position  = { x = 0.0; y = 10.0; z = 0.0; };
            direction = { x = 0.0; y = -1.0;  z = 0.0; };
            color     = { r = 1.0; g = 1.0;   b = 1.0; };
        }
    );
};
```

| Light Type      | Fields                                       | Description                                      |
|-----------------|----------------------------------------------|--------------------------------------------------|
| **Ambient**     | `color {r,g,b}`                              | Background color when rays miss all objects       |
| **Point**       | `position {x,y,z}`, `color {r,g,b}`         | Omnidirectional light from a position             |
| **Directional** | `position {x,y,z}`, `direction {x,y,z}`, `color {r,g,b}` | Parallel rays from a direction     |

---

## Keyboard Controls

When running with the SFML graphical display:

| Key              | Action                                                |
|------------------|-------------------------------------------------------|
| **Escape**       | Close the window and stop rendering                   |
| **Space**        | Toggle pause / resume rendering                       |
| **R**            | Restart — re-reads the scene file (hot-reload)        |
| **T**            | Save screenshot to `screenshots/screenshot.png`       |
| **L**            | Previous display library                              |
| **M**            | Next display library                                  |
| Window close (X) | Close the window and stop rendering                  |

---

## Rendering Pipeline

The rendering engine is a **recursive path tracer** implemented in `Core::RayColor()`:

```
For each pixel:
  For s in 0..99 (100 samples):
    1. Generate ray from camera through pixel (u, v) with random jitter
    2. RayColor(ray, background, world, depth=50):
       a. If depth ≤ 0 → return black (bounce limit)
       b. If no intersection → return background (ambient) color
       c. Get emitted color from the hit material
       d. If material scatters → return emitted + attenuation × RayColor(scattered, ..., depth-1)
       e. If no scatter (e.g. DiffuseLight) → return emitted color only
  Accumulate and average color, apply gamma correction (γ = 2.0, via sqrt)
```

### Parameters

| Parameter          | Value | Description                       |
|--------------------|-------|-----------------------------------|
| `samples_per_pixel` | 100  | Anti-aliasing samples per pixel   |
| `max_depth`        | 50    | Maximum ray bounces               |
| Gamma              | 2.0   | Tone mapping via square-root      |

### Multi-threading

1. Queries `std::thread::hardware_concurrency()` for CPU core count (falls back to 2)
2. If SFML is enabled, one thread is reserved for the display loop
3. Remaining threads divide the image height into equal horizontal bands
4. Each thread renders its band independently, pushing pixels to the SFML display in real-time
5. After all threads join, the combined buffer is written to `image.ppm`

---

## Plugin System

The raytracer uses a **dynamic plugin architecture** based on POSIX shared libraries.

### How it works

1. **Discovery** — `Factory` scans the `plugins/` directory for `.so`/`.dylib` files
2. **Identification** — Each plugin exports `extern "C" char* getType()` returning a type string (e.g., `"primitive_sphere"`, `"material_metal"`)
3. **Registration** — The factory parses the prefix and stores each plugin path in the appropriate map (`_primitivesLibraries`, `_materialsLibraries`, etc.)
4. **Instantiation** — When needed, the factory loads the plugin via `Wrapper` (dlopen/dlsym) and calls `entryPoint(...)` to create an instance

### Type naming convention

| Category  | `getType()` return value                                                        |
|-----------|---------------------------------------------------------------------------------|
| Primitive | `"primitive_sphere"`, `"primitive_plane"`, `"primitive_rectangle"`, `"primitive_cylinder"`, `"primitive_cone"` |
| Material  | `"material_lambertian"`, `"material_metal"`, `"material_dielectric"`, `"material_diffuse_light"` |
| Light     | `"light_point"`, `"light_directional"`, `"light_ambient"`                       |
| Texture   | `"texture_checker"`, `"texture_noise"`                                          |
| Display   | `"display_SFML"`                                                                |

### Creating a New Plugin

To add a new primitive (e.g., a Torus):

1. **Create the source files** — `src/Primitives/Torus.cpp` and `Torus.hpp`
2. **Implement the interface** — Extend `APrimitive`, implement `hit()` and optionally `boundingBox()`
3. **Export the entry points:**

```cpp
extern "C" {
    RayTracer::APrimitive *entryPoint(
        RayTracer::Point3D center,
        std::vector<double> variables,
        std::shared_ptr<RayTracer::IMaterial> material)
    {
        return new RayTracer::Torus(center, variables[0], variables[1], material);
    }

    char *getType()
    {
        return (char *)"primitive_torus";
    }
}
```

4. **Add to CMakeLists.txt:**

```cmake
add_library("torus" SHARED
    src/Ray.cpp src/Ray.hpp
    src/Abstract/APrimitive.cpp src/Abstract/APrimitive.hpp
    src/Interface/IMaterial.hpp
    src/Vector3D.hpp src/Vector3D.cpp
    src/Primitives/Torus.cpp src/Primitives/Torus.hpp)
set_target_properties("torus" PROPERTIES PREFIX "raytracer_")
target_link_libraries("torus" -Ofast)
```

5. **Rebuild** — The new plugin is automatically discovered at runtime

The same pattern applies to Materials (`AMaterial`), Textures (`ITexture`), Lights (`ALight`), and Display backends (`ADisplay`).

---

## Project Structure

```
Raytracer/
├── CMakeLists.txt              # Build configuration
├── INSTALL.md                  # Installation guide
├── README.md                   # This file
├── doc/
│   └── src/documentation.tex   # LaTeX documentation source
├── plugins/                    # Compiled plugin shared libraries (output)
├── scenes/                     # Scene configuration files
│   ├── scene.cfg
│   ├── sceneFinal.cfg
│   ├── scenePerlin.cfg
│   ├── sceneTuto.cfg
│   ├── sceneTuto2.cfg
│   └── sceneTutoSFML.cfg
├── screenshots/                # Saved render outputs
└── src/
    ├── Main.cpp                # Entry point
    ├── Camera.cpp/hpp          # Perspective camera (FOV, lookFrom/lookAt)
    ├── Ray.cpp/hpp             # Ray class (origin + direction)
    ├── Vector3D.cpp/hpp        # 3D vector (aliased as Point3D, Color3D)
    ├── Color.hpp               # PPM color output with gamma correction
    ├── HittableList.hpp        # Composite container for scene objects
    ├── Abstract/               # Abstract base classes with default implementations
    │   ├── ADisplay.cpp/hpp
    │   ├── ALight.cpp/hpp
    │   ├── AMaterial.cpp/hpp
    │   ├── APrimitive.cpp/hpp
    │   └── AThread.cpp/hpp
    ├── Config/
    │   └── LibConfig.cpp/hpp   # libconfig++ wrapper for .cfg parsing
    ├── Core/
    │   └── Core.cpp/hpp        # Main orchestrator (parse, render, threads)
    ├── Exception/
    │   ├── FactoryException.hpp
    │   ├── Library.hpp
    │   └── Usage/Usage.cpp/hpp # CLI argument validation
    ├── Factory/
    │   └── Factory.hpp         # Plugin discovery & dynamic object creation
    ├── Interface/              # Pure virtual interfaces
    │   ├── IDisplay.hpp
    │   ├── ILight.hpp
    │   ├── IMaterial.hpp
    │   ├── IPrimitive.hpp
    │   ├── ITexture.hpp
    │   ├── IThread.hpp
    │   └── Struct.hpp          # Shared enums & structs
    ├── Libraries/Graphical/
    │   └── SFML/SFML.cpp/hpp   # SFML display plugin
    ├── Lights/
    │   ├── Ambient.cpp/hpp
    │   ├── Directional.cpp/hpp
    │   └── Point.cpp/hpp
    ├── Materials/
    │   ├── Dielectric.cpp/hpp
    │   ├── DiffuseLight.cpp/hpp
    │   ├── Lambertian.cpp/hpp
    │   └── Metal.cpp/hpp
    ├── Math/
    │   ├── AxisAlignement.hpp  # AABB bounding box
    │   └── Math.cpp/hpp        # Utility (pi, infinity, random, clamp)
    ├── Primitives/
    │   ├── Cone.cpp/hpp
    │   ├── Cylinder.cpp/hpp
    │   ├── Plane.cpp/hpp
    │   ├── Rectangle.cpp/hpp
    │   └── Sphere.cpp/hpp
    ├── Texture/
    │   ├── CheckerTexture.cpp/hpp
    │   ├── NoiseTexture.cpp/hpp
    │   ├── SolidColorTexture.cpp/hpp
    │   └── Perlin/Perlin.cpp/hpp
    └── Wrapper/
        └── Wrapper.cpp/hpp     # dlopen/dlsym wrapper
```

---

## Class Reference

### Core Infrastructure

| Class       | File                  | Description                                                     |
|-------------|-----------------------|-----------------------------------------------------------------|
| `Core`      | `src/Core/Core.hpp`   | Main orchestrator: parses config, creates scene, spawns threads |
| `Factory`   | `src/Factory/Factory.hpp` | Plugin discovery and dynamic object creation                |
| `Wrapper`   | `src/Wrapper/Wrapper.hpp` | `dlopen`/`dlsym` wrapper for shared library loading         |
| `LibConfig` | `src/Config/LibConfig.hpp` | Templated wrapper around libconfig++ for reading `.cfg`    |
| `Usage`     | `src/Exception/Usage/Usage.hpp` | CLI argument validation and help display              |

### Math & Geometry

| Class                 | File                          | Description                                            |
|-----------------------|-------------------------------|--------------------------------------------------------|
| `Vector3D`            | `src/Vector3D.hpp`            | 3D vector (aliased as `Point3D` and `Color3D`). Full operator overloading, dot/cross, reflect, refract, random sampling |
| `Ray`                 | `src/Ray.hpp`                 | Origin + direction ray with `at(t)`                    |
| `Camera`              | `src/Camera.hpp`              | Perspective camera: FOV, lookFrom/lookAt, generates rays |
| `Math`                | `src/Math/Math.hpp`           | Utilities: infinity, pi, random, clamp, deg↔rad        |
| `AxisAlignedBoundBox` | `src/Math/AxisAlignement.hpp` | AABB bounding box with ray intersection test           |
| `Color`               | `src/Color.hpp`               | Static `writeColor()` for PPM output with gamma correction |

### Interfaces

| Interface    | File                       | Key Methods                                        |
|--------------|----------------------------|----------------------------------------------------|
| `IPrimitive` | `src/Interface/IPrimitive.hpp` | `hit(ray, tMin, tMax, rec)`, `boundingBox(t0, t1, box)` |
| `IMaterial`  | `src/Interface/IMaterial.hpp`  | `scatter(ray, rec, attenuation, scattered)`, `emitted(u, v, p)` |
| `ITexture`   | `src/Interface/ITexture.hpp`   | `value(u, v, p)` → `Color3D`                      |
| `ILight`     | `src/Interface/ILight.hpp`     | `getPosition()`, `getDirection(point)`, `getColor()` |
| `IDisplay`   | `src/Interface/IDisplay.hpp`   | `init()`, `update()`, `clear()`, `close()`, `display()`, `isOpen()`, `addPixel()`, `getEvent()` |

### Scene Container

| Class         | File                    | Description                                               |
|---------------|-------------------------|-----------------------------------------------------------|
| `HittableList`| `src/HittableList.hpp`  | Composite container: holds `vector<shared_ptr<IPrimitive>>` and `vector<shared_ptr<ILight>>`. `hit()` iterates all objects and returns closest intersection. |
| `hitRecord`   | `src/Interface/IPrimitive.hpp` | Struct: hit point, normal, t-value, UV, front-face flag, material pointer |

### Primitives (Plugins)

| Class       | `getType()`              | Parameters                    |
|-------------|--------------------------|-------------------------------|
| `Sphere`    | `"primitive_sphere"`     | center, radius                |
| `Plane`     | `"primitive_plane"`      | normal vector, distance       |
| `Rectangle` | `"primitive_rectangle"`  | x0, x1, y0, y1, k            |
| `Cylinder`  | `"primitive_cylinder"`   | base center, radius, height   |
| `Cone`      | `"primitive_cone"`       | position, radius, height      |

### Materials (Plugins)

| Class          | `getType()`                 | Behavior                                                |
|----------------|-----------------------------|---------------------------------------------------------|
| `Lambertian`   | `"material_lambertian"`     | Diffuse scattering. Supports solid color or texture.    |
| `Metal`        | `"material_metal"`          | Specular reflection with configurable fuzz (0–1)        |
| `Dielectric`   | `"material_dielectric"`     | Glass: refraction + Schlick reflectance. `fuzz` = IOR.  |
| `DiffuseLight` | `"material_diffuse_light"`  | Emissive only — `scatter()` returns false, `emitted()` returns color |

### Lights (Plugins)

| Class         | `getType()`             | Description           |
|---------------|-------------------------|-----------------------|
| `Ambient`     | `"light_ambient"`       | Background color      |
| `Point`       | `"light_point"`         | Omnidirectional light |
| `Directional` | `"light_directional"`   | Parallel light rays   |

### Textures (Plugins)

| Class              | `getType()`         | Description                                 |
|--------------------|---------------------|---------------------------------------------|
| `SolidColorTexture`| *(internal)*        | Single solid color                          |
| `CheckerTexture`   | `"texture_checker"` | Two-color checkerboard via sine modulation  |
| `NoiseTexture`     | `"texture_noise"`   | Perlin noise with turbulence                |
| `Perlin`           | *(internal)*        | Perlin noise generator                      |

### Display (Plugin)

| Class  | `getType()`      | Description                                        |
|--------|------------------|----------------------------------------------------|
| `SFML` | `"display_SFML"` | Real-time SFML window with progressive rendering   |

---

## Design Patterns

| Pattern                | Where                          | Description                                                                |
|------------------------|--------------------------------|----------------------------------------------------------------------------|
| **Plugin Architecture** | `Factory` + `Wrapper`         | Every component is a dynamically loaded shared library                     |
| **Abstract Factory**   | `Factory` class                | Creates object families without knowing concrete types                     |
| **Interface Segregation** | `IPrimitive`, `IMaterial`, etc. | Clean contracts — plugins implement only what they need              |
| **Template Method**    | `APrimitive`, `AMaterial`, etc. | Default no-op implementations; plugins override selectively               |
| **Composite**          | `HittableList`                 | Collection of `IPrimitive` that itself implements `IPrimitive::hit()`     |
| **Strategy**           | Material system                | Each material encapsulates a different ray scattering algorithm            |
| **Observer**           | `IDisplay::getEvent()` → `Core::checkEvents()` | Display polls events, core reacts (pause, restart, close) |

---

## Complete Scene Example

```cfg
# ─── Graphical Display (optional) ─────────────────────────
graphical:
{
    library    = "SFML";
    title      = "My Scene";
    resolution = { width = 1280; height = 720; };
    fps        = 60;
};

# ─── Camera ───────────────────────────────────────────────
camera:
{
    resolution  = { width = 1280; height = 720; };
    position    = { x = -2.0; y = 2.0; z = 1.0; };
    rotation    = { x = 0.0;  y = 0.0; z = -1.0; };
    vectorUp    = { x = 0.0;  y = 1.0; z = 0.0; };
    fieldOfView = 90.0;
};

# ─── Primitives ───────────────────────────────────────────
primitives:
{
    spheres = (
        # Diffuse sphere with Perlin noise texture
        {
            position = { x = 0.0; y = 0.5; z = -1.0; };
            r = 0.5;
            material = "lambertian";
            texture  = "noise";
            value1   = 4.0;
            color    = { r = 0.7; g = 0.3; b = 0.3; };
            fuzz     = 0.0;
        },
        # Glass sphere (hollow)
        {
            position = { x = -1.0; y = 0.5; z = -1.0; };
            r = 0.5;
            material = "dielectric";
            color    = { r = 0.8; g = 0.8; b = 0.8; };
            fuzz     = 1.5;    # Index of refraction
        },
        # Metal sphere
        {
            position = { x = 1.0; y = 0.5; z = -1.0; };
            r = 0.5;
            material = "metal";
            color    = { r = 0.8; g = 0.6; b = 0.2; };
            fuzz     = 0.0;    # Perfect mirror
        }
    );

    planes = (
        # Ground plane with checkerboard texture
        {
            normal   = { x = 0.0; y = -1.0; z = 0.0; };
            distance = 0.0;
            texture  = "checker";
            value1   = 0.0; value2 = 0.0; value3 = 0.0;    # Black
            value4   = 1.0; value5 = 1.0; value6 = 1.0;    # White
            material = "lambertian";
            color    = { r = 1.0; g = 0.7; b = 0.0; };
            fuzz     = 0.0;
        }
    );

    rectangles = (
        # Light panel
        {
            position = { x = -1.0; y = 0.0; z = -0.5; };
            x0 = 0.0; x1 = 1.5;
            y0 = 0.0; y1 = 1.0;
            k  = -2.0;
            material = "diffuse_light";
            color    = { r = 0.8; g = 0.8; b = 0.0; };
            fuzz     = 0.0;
        }
    );

    cylinders = (
        {
            position = { x = 3.0; y = 0.0; z = -1.0; };
            r = 0.5; h = 0.5;
            material = "lambertian";
            color    = { r = 0.7; g = 0.3; b = 0.3; };
            fuzz     = 0.0;
        }
    );

    cones = (
        {
            position = { x = -0.25; y = 1.0; z = 0.0; };
            r = 0.25; h = 1.0;
            material = "lambertian";
            color    = { r = 0.7; g = 0.3; b = 0.3; };
            fuzz     = 0.0;
        }
    );
};

# ─── Lights ───────────────────────────────────────────────
lights:
{
    ambient = {
        color = { r = 0.8; g = 0.8; b = 1.0; };
    };

    point = (
        {
            position = { x = 0.0; y = 0.0; z = 0.0; };
            color    = { r = 0.8; g = 0.8; b = 0.0; };
        }
    );

    directional = ();
};
```

---

## Screenshots

| Render | Description |
|--------|-------------|
| `screenshots/EndTuto.ppm` | Full tutorial scene with all primitives |
| `screenshots/MidTuto.ppm` | Mid-tutorial render |
| `screenshots/DiffuseLightMaterial.ppm` | Diffuse light material demo |
| `screenshots/ImageDoubleCircleRedBlue.ppm` | Two spheres (red & blue) |
| `screenshots/RectangleLight.png` | Rectangle light panel |
| `screenshots/SceneConeCylinder.png` | Cone and cylinder scene |

---

## Authors

- **Alexandre DE FREITAS MARTINS**
- **Gwenaël HUBLER**
- **Roman LOPEZ**
- **Stephane FIEVEZ**

EPITECH — B-OOP-400 — 2023
