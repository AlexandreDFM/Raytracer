# Plugin Development Guide

This guide provides a detailed reference for creating new plugins for the Raytracer. The plugin system is the primary extension mechanism — every primitive, material, texture, light, and display backend is a plugin.

---

## Table of Contents

- [How Plugins Work](#how-plugins-work)
- [Plugin Lifecycle](#plugin-lifecycle)
- [Required Exports](#required-exports)
- [Plugin Types & Entry Point Signatures](#plugin-types--entry-point-signatures)
  - [Primitive Plugin](#primitive-plugin)
  - [Material Plugin](#material-plugin)
  - [Texture Plugin](#texture-plugin)
  - [Light Plugin](#light-plugin)
  - [Display Plugin](#display-plugin)
- [CMake Registration](#cmake-registration)
- [Scene Configuration Integration](#scene-configuration-integration)
- [Complete Example: Torus Primitive](#complete-example-torus-primitive)
- [Debugging Plugins](#debugging-plugins)

---

## How Plugins Work

```
Factory constructor
  └─ Scans plugins/ directory for .so / .dylib files
     └─ For each library:
        1. dlopen(path, RTLD_LAZY)
        2. dlsym("getType") → e.g. "primitive_sphere"
        3. Parse prefix → register in appropriate map

Scene parsing
  └─ Factory::createPrimitive("sphere", ...)
     1. Look up "sphere" in _primitivesLibraries map → get .so path
     2. dlopen(path) via Wrapper
     3. dlsym("entryPoint") → call with parameters
     4. Return shared_ptr<IPrimitive>
```

Plugins are:
- **Compiled as shared libraries** (`.so` on Linux, `.dylib` on macOS)
- **Discovered automatically** — just place the `.so`/`.dylib` in the `plugins/` directory
- **Named with prefix** `raytracer_` (e.g., `raytracer_sphere.so`)
- **Self-identifying** via `getType()` which returns a string like `"primitive_sphere"`

---

## Plugin Lifecycle

1. **Load** — `dlopen()` loads the shared library into the process
2. **Identity** — `getType()` is called to determine what kind of plugin it is
3. **Registration** — The factory stores the path for later use
4. **Instantiation** — When the scene parser needs an object, `entryPoint()` is called
5. **Usage** — The returned object is used through its interface (`IPrimitive`, `IMaterial`, etc.)
6. **Destruction** — When the Core is destroyed or restarted, shared pointers clean up

---

## Required Exports

Every plugin **must** export exactly two `extern "C"` functions:

```cpp
extern "C" {
    // Creates and returns a new instance of the plugin object
    <ReturnType> *entryPoint(<parameters>);

    // Returns a type identifier string: "category_name"
    char *getType();
}
```

The `getType()` return value format is: `"<category>_<name>"` where:
- `category` is one of: `primitive`, `material`, `light`, `texture`, `display`, `thread`
- `name` is the identifier used in scene config files (e.g., `sphere`, `lambertian`, `SFML`)

---

## Plugin Types & Entry Point Signatures

### Primitive Plugin

**Interface:** `IPrimitive` → **Base class:** `APrimitive`

**Methods to implement:**
```cpp
bool hit(const Ray &r, double tMin, double tMax, hitRecord &rec) const override;
bool boundingBox(double time0, double time1, AxisAlignedBoundBox &outputBox) const override; // optional
```

**Entry point signature:**
```cpp
extern "C" {
    RayTracer::APrimitive *entryPoint(
        RayTracer::Point3D center,
        std::vector<double> variables,
        std::shared_ptr<RayTracer::IMaterial> material
    );
    char *getType(); // returns "primitive_<name>"
}
```

**Parameters:**
- `center` — Position (x, y, z) from the scene config
- `variables` — Shape-specific parameters as a vector of doubles:

| Primitive   | `variables` contents                  |
|-------------|---------------------------------------|
| Sphere      | `[radius]`                            |
| Plane       | `[distance]`                          |
| Rectangle   | `[x0, x1, y0, y1, k]`                |
| Cylinder    | `[radius, height]`                    |
| Cone        | `[radius, height]`                    |

- `material` — The material to assign to this primitive

**`hitRecord` structure** (populated by `hit()`):
```cpp
struct hitRecord {
    Point3D p;                          // Hit point
    Vector3D normal;                    // Surface normal
    std::shared_ptr<IMaterial> matPtr;  // Material at hit point
    double t;                           // Ray parameter
    double u;                           // Texture coordinate U
    double v;                           // Texture coordinate V
    bool frontFace;                     // Whether ray hit front face
};
```

---

### Material Plugin

**Interface:** `IMaterial` → **Base class:** `AMaterial`

**Methods to implement:**
```cpp
bool scatter(const Ray &rIn, const hitRecord &rec,
             Color3D &attenuation, Ray &scattered) const override;
Color3D emitted(double u, double v, const Point3D &p) const override; // optional, default returns black
```

**Entry point signatures (two possible):**
```cpp
extern "C" {
    // Standard entry point (solid color)
    RayTracer::AMaterial *entryPoint(RayTracer::Color3D color, double fuzz);

    // Texture entry point (for materials that accept textures)
    RayTracer::AMaterial *textureEntryPoint(std::shared_ptr<RayTracer::ITexture> texture, double fuzz);

    char *getType(); // returns "material_<name>"
}
```

**Parameters:**
- `color` — RGB color in `[0, 1]` range
- `fuzz` — Material-specific parameter:
  - **Metal:** fuzziness (0 = perfect mirror, 1 = rough)
  - **Dielectric:** index of refraction (e.g., 1.5 for glass)
  - **Lambertian/DiffuseLight:** unused (typically 0)
- `texture` — An `ITexture` instance for textured materials

---

### Texture Plugin

**Interface:** `ITexture`

**Methods to implement:**
```cpp
Color3D value(double u, double v, const Point3D &p) const override;
```

**Entry point signature:**
```cpp
extern "C" {
    RayTracer::ITexture *entryPoint(std::vector<double> values);
    char *getType(); // returns "texture_<name>"
}
```

**Parameters:**
- `values` — Up to 6 doubles (`value1`–`value6` from the scene config):

| Texture     | `values` usage                                           |
|-------------|----------------------------------------------------------|
| Checker     | `[r1, g1, b1, r2, g2, b2]` — two alternating colors     |
| Noise       | `[scale, -, -, -, -, -]` — Perlin noise scale factor     |

---

### Light Plugin

**Interface:** `ILight` → **Base class:** `ALight`

**Methods to implement:**
```cpp
Point3D getPosition() const override;
Vector3D getDirection(const Point3D &point) const override;
Color3D getColor() const override;
```

**Entry point signature:**
```cpp
extern "C" {
    RayTracer::ALight *entryPoint(
        RayTracer::Point3D position,
        RayTracer::Point3D direction,
        RayTracer::Color3D color
    );
    char *getType(); // returns "light_<name>"
}
```

---

### Display Plugin

**Interface:** `IDisplay` → **Base class:** `ADisplay`

**Methods to implement:**
```cpp
void init(int width, int height, int camW, int camH, int fps, std::string &title) override;
void update() override;
void clear() override;
void close() override;
void display() override;
bool isOpen() override;
void addPixel(int x, int y, double r, double g, double b, int samples_per_pixel) override;
RayTracer::EventType getEvent() override;
```

**Entry point signature:**
```cpp
extern "C" {
    RayTracer::ADisplay *entryPoint(
        int width, int height,
        int cameraResolutionWidth, int cameraResolutionHeight,
        int fps, std::string title
    );
    char *getType(); // returns "display_<name>"
}
```

**`EventType` enum** (return from `getEvent()`):
```cpp
enum EventType {
    NOTHING,    // No event
    LIBPREV,    // Switch to previous display library
    LIBNEXT,    // Switch to next display library
    CLOSE,      // Close the application
    RESTART,    // Restart / hot-reload scene
    PAUSE,      // Toggle pause
    MENU,       // Open menu
    SAVE        // Save screenshot
};
```

**Important:** The `addPixel()` method receives raw accumulated color values. You must apply gamma correction:
```cpp
auto scale = 1.0 / samples_per_pixel;
r = std::sqrt(scale * r);  // gamma 2.0
g = std::sqrt(scale * g);
b = std::sqrt(scale * b);
// Then clamp to [0, 0.999] and scale to [0, 255]
```

---

## CMake Registration

Add your plugin as a shared library in `CMakeLists.txt`:

```cmake
# My new plugin
add_library("<name>" SHARED
    src/Ray.cpp src/Ray.hpp
    src/Abstract/A<Category>.cpp src/Abstract/A<Category>.hpp
    src/Interface/I<Category>.hpp
    src/Vector3D.hpp src/Vector3D.cpp
    src/<Category>/<MyPlugin>.cpp src/<Category>/<MyPlugin>.hpp
)
set_target_properties("<name>" PROPERTIES PREFIX "raytracer_")
target_link_libraries("<name>" -Ofast)
```

The output will be `plugins/raytracer_<name>.so` (or `.dylib` on macOS).

---

## Scene Configuration Integration

Once your plugin is compiled and placed in `plugins/`, it is automatically available. Use it in scene files by referencing its name:

**Primitives:**
```cfg
spheres = (
    { ...; material = "mymaterial"; ... }
);
```

**Materials:**
```cfg
material = "<name>";   # name from getType(): "material_<name>"
```

**Textures:**
```cfg
texture = "<name>";    # name from getType(): "texture_<name>"
value1 = ...;          # up to value6
```

**Lights:**
```cfg
point = (
    { position = {...}; color = {...}; }
);
```

---

## Complete Example: Torus Primitive

### 1. Header — `src/Primitives/Torus.hpp`

```cpp
#ifndef TORUS_HPP_
    #define TORUS_HPP_

    #include "APrimitive.hpp"

namespace RayTracer {
    class Torus : public APrimitive {
    public:
        Torus(Point3D center, double majorRadius, double minorRadius,
              std::shared_ptr<IMaterial> material);
        bool hit(const Ray &r, double tMin, double tMax,
                 hitRecord &rec) const override;
    private:
        Point3D _center;
        double _majorRadius;
        double _minorRadius;
        std::shared_ptr<IMaterial> _material;
    };
}

#endif
```

### 2. Implementation — `src/Primitives/Torus.cpp`

```cpp
#include "Torus.hpp"

namespace RayTracer {
    Torus::Torus(Point3D center, double majorR, double minorR,
                 std::shared_ptr<IMaterial> material)
        : _center(center), _majorRadius(majorR),
          _minorRadius(minorR), _material(material) {}

    bool Torus::hit(const Ray &r, double tMin, double tMax,
                    hitRecord &rec) const
    {
        // Implement ray-torus intersection...
        // Set rec.p, rec.normal, rec.t, rec.u, rec.v, rec.matPtr, rec.frontFace
        return false; // placeholder
    }
}

// Plugin exports
extern "C" {
    RayTracer::APrimitive *entryPoint(
        RayTracer::Point3D center,
        std::vector<double> variables,
        std::shared_ptr<RayTracer::IMaterial> material)
    {
        // variables[0] = major radius, variables[1] = minor radius
        return new RayTracer::Torus(center, variables[0], variables[1], material);
    }

    char *getType()
    {
        return (char *)"primitive_torus";
    }
}
```

### 3. CMake — Add to `CMakeLists.txt`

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

### 4. Scene Config — Add parsing in `Core.cpp`

Add a `createToruses()` method in `Core.cpp` following the pattern of `createCylinders()`:

```cpp
void Core::createToruses()
{
    for (int i = 0, length = this->_configHelper->getLength("primitives.toruses"); i < length; i++) {
        auto x = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "position.x", i, 0);
        auto y = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "position.y", i, 0);
        auto z = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "position.z", i, 0);
        auto majorR = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "R", i, 0);
        auto minorR = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "r", i, 0);
        auto materialType = this->_configHelper->getLineValueFromArray<std::string>("primitives.toruses", "material", i, "");
        auto colorR = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "color.r", i, 0);
        auto colorG = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "color.g", i, 0);
        auto colorB = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "color.b", i, 0);
        auto fuzz = this->_configHelper->getLineValueFromArray<double>("primitives.toruses", "fuzz", i, 0);
        auto mat = this->_factory->createMaterial(materialType, Color3D(colorR, colorG, colorB), fuzz);
        this->_world.add(this->_factory->createPrimitive("torus", Point3D(x, y, z), {majorR, minorR}, mat));
    }
}
```

### 5. Use in a scene file

```cfg
primitives:
{
    toruses = (
        {
            position = { x = 0.0; y = 1.0; z = 0.0; };
            R = 1.0;     # Major radius
            r = 0.3;     # Minor radius
            material = "metal";
            color = { r = 0.8; g = 0.6; b = 0.2; };
            fuzz = 0.1;
        }
    );
};
```

---

## Debugging Plugins

### Plugin not loading

The factory logs detected libraries to `stderr`:
```
Detected library: plugins/raytracer_torus.so
Detected type: primitive_torus
```

If your plugin doesn't appear, check:
1. The file is in the `plugins/` directory
2. The file extension is `.so` (Linux) or `.dylib` (macOS)
3. The file prefix is `raytracer_`

### Symbol resolution errors

If `dlsym` fails, ensure your exports use `extern "C"`:
```cpp
extern "C" {
    // Both functions must be inside extern "C" block
    RayTracer::APrimitive *entryPoint(...);
    char *getType();
}
```

### Runtime crashes

- Enable debug symbols: the project builds with `-g3` by default
- Use `valgrind` or AddressSanitizer to detect memory issues
- Check that your `hit()` function properly sets all fields of `hitRecord`
