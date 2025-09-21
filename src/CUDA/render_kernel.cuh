#ifndef RENDER_KERNEL_CUH
#define RENDER_KERNEL_CUH

#include "Color.hpp"
#include "Camera.cuh"
#include "IPrimitive.cuh"

__global__ void renderKernel(
    Color3D *frameBuffer,
    int width, int height,
    int samples_per_pixel, int max_depth,
    Camera *camera, IPrimitive *world,
    Color3D background
);

#endif
