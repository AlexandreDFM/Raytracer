#include <curand_kernel.h>
#include "Color.hpp"
#include "Ray.hpp"
#include "Camera.hpp"
#include "IPrimitive.cuh"

__global__ void renderKernel(Color3D *frameBuffer, int width, int height, int samples_per_pixel, int max_depth, Camera *camera, IPrimitive *world, Color3D background) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= width || y >= height) return;

    int index = y * width + x;

    Color3D pixelColor(0, 0, 0);
    for (int s = 0; s < samples_per_pixel; ++s) {
        float u = float(x + curand_uniform(&state)) / (width - 1);
        float v = float(y + curand_uniform(&state)) / (height - 1);
        Ray r = camera->getRay(u, v);
        pixelColor += rayColor(r, background, *world, max_depth);
    }

    frameBuffer[index] = pixelColor;
}
