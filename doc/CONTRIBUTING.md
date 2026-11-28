# Contributing to Raytracer

Thank you for your interest in contributing to this project! This guide explains how to set up the project, code style conventions, and the process for adding new features.

---

## Getting Started

1. **Fork & clone** the repository
2. **Install dependencies** — see [INSTALL.md](INSTALL.md)
3. **Build** the project:
   ```bash
   mkdir -p build && cd build
   cmake ..
   cmake --build . -j$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)
   cd ..
   ```
4. **Run** with a test scene:
   ```bash
   ./raytracer scenes/sceneTuto.cfg
   ```

---

## Code Style

- **Language:** C++20
- **Naming conventions:**
  - Classes: `PascalCase` (e.g., `HittableList`, `DiffuseLight`)
  - Methods: `camelCase` (e.g., `createSpheres()`, `getRay()`)
  - Private members: `_camelCase` prefix (e.g., `_isRunning`, `_camera`)
  - Constants: `snake_case` (e.g., `samples_per_pixel`, `max_depth`)
- **Indentation:** 4 spaces (no tabs)
- **Braces:** Allman style (opening brace on new line for classes/functions)
- **Headers:** Use `#ifndef` / `#define` include guards with the convention `CLASSNAME_HPP_`
- **Namespaces:** All code lives in the `RayTracer` namespace

---

## Project Architecture

The project follows a **plugin architecture**. The core executable knows only about interfaces (`IPrimitive`, `IMaterial`, `ITexture`, `ILight`, `IDisplay`). Concrete implementations are compiled as shared libraries (`.so`/`.dylib`) and loaded at runtime.

### Key directories

| Directory       | Purpose                                        |
|-----------------|------------------------------------------------|
| `src/Interface/`| Pure virtual interfaces                        |
| `src/Abstract/` | Abstract base classes with default implementations |
| `src/Core/`     | Main orchestrator                              |
| `src/Factory/`  | Plugin discovery & instantiation               |
| `src/Primitives/`| Geometric primitive plugins                   |
| `src/Materials/` | Material plugins                              |
| `src/Lights/`   | Light plugins                                  |
| `src/Texture/`  | Texture plugins                                |
| `src/Libraries/` | Display backend plugins                       |
| `scenes/`       | Scene configuration files                      |

---

## Adding a New Plugin

This is the most common type of contribution. Every plugin must:

1. **Implement an interface** (or extend an abstract base class)
2. **Export two `extern "C"` functions:** `entryPoint(...)` and `getType()`
3. **Register in `CMakeLists.txt`** as a shared library

### Example: Adding a New Primitive

See the detailed guide in [README.md — Creating a New Plugin](README.md#creating-a-new-plugin).

### Example: Adding a New Material

1. Create `src/Materials/MyMaterial.hpp` and `src/Materials/MyMaterial.cpp`
2. Extend `AMaterial`:

```cpp
#include "AMaterial.hpp"

namespace RayTracer {
    class MyMaterial : public AMaterial {
    public:
        MyMaterial(const Color3D &color, double param);
        bool scatter(const Ray &rIn, const hitRecord &rec,
                     Color3D &attenuation, Ray &scattered) const override;
    private:
        Color3D _albedo;
        double _param;
    };
}
```

3. Export entry points:

```cpp
extern "C" {
    RayTracer::AMaterial *entryPoint(RayTracer::Color3D color, double fuzz) {
        return new RayTracer::MyMaterial(color, fuzz);
    }
    char *getType() {
        return (char *)"material_mymaterial";
    }
}
```

4. Add to `CMakeLists.txt`:

```cmake
add_library("mymaterial" SHARED
    src/Ray.cpp src/Ray.hpp
    src/Abstract/AMaterial.cpp src/Abstract/AMaterial.hpp
    src/Interface/IPrimitive.hpp src/Interface/IMaterial.hpp
    src/Vector3D.hpp src/Vector3D.cpp src/Color.hpp
    src/Materials/MyMaterial.cpp src/Materials/MyMaterial.hpp)
set_target_properties("mymaterial" PROPERTIES PREFIX "raytracer_")
target_link_libraries("mymaterial" -Ofast)
```

5. Use in a scene file:
```cfg
material = "mymaterial";
```

### Adding a New Texture

Same pattern — implement `ITexture::value(u, v, p)`, export `entryPoint(std::vector<double>)` and `getType()` returning `"texture_myname"`.

### Adding a New Light

Extend `ALight`, implement `getPosition()`, `getDirection()`, `getColor()`. Export with `getType()` returning `"light_myname"`.

### Adding a New Display Backend

Extend `ADisplay`, implement all `IDisplay` methods. Export with `getType()` returning `"display_MyBackend"`.

---

## Adding a New Scene

Create a `.cfg` file in `scenes/`. Reference [README.md — Scene Configuration](README.md#scene-configuration) for the full format specification.

Minimal scene template:

```cfg
camera:
{
    resolution  = { width = 800; height = 600; };
    position    = { x = 0.0; y = 1.0; z = -3.0; };
    rotation    = { x = 0.0; y = 0.0; z = 0.0; };
    vectorUp    = { x = 0.0; y = 1.0; z = 0.0; };
    fieldOfView = 90.0;
};

primitives:
{
    spheres = (
        {
            position = { x = 0.0; y = 0.0; z = 0.0; };
            r = 0.5;
            material = "lambertian";
            color = { r = 0.8; g = 0.3; b = 0.3; };
            fuzz = 0.0;
        }
    );
};

lights:
{
    ambient = { color = { r = 0.5; g = 0.7; b = 1.0; }; };
    point = ();
    directional = ();
};
```

---

## Testing

After making changes:

1. **Build** the project
2. **Test** with multiple scene files to ensure nothing is broken:
   ```bash
   ./raytracer scenes/sceneTuto.cfg
   ./raytracer scenes/scenePerlin.cfg
   ./raytracer scenes/sceneFinal.cfg
   ```
3. **Verify** the output `image.ppm` renders correctly
4. Ensure no memory leaks or crashes with edge cases

---

## Commit Convention

Use clear, descriptive commit messages:

```
feat: add torus primitive plugin
fix: correct cylinder UV mapping
docs: update scene configuration reference
refactor: extract texture creation into helper method
```
