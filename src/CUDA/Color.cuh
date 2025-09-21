#ifndef COLOR_CUH
#define COLOR_CUH

#include "Vector3D.cuh"

__host__ __device__ inline Color3D clampColor(const Color3D& c, int samplesPerPixel) {
    auto scale = 1.0 / samplesPerPixel;
    auto r = sqrt(scale * c.x());
    auto g = sqrt(scale * c.y());
    auto b = sqrt(scale * c.z());
    return Color3D(r, g, b);
}

#endif
