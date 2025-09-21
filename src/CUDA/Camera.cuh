#ifndef CAMERA_CUH
#define CAMERA_CUH

#include "Ray.cuh"
#include <math_constants.h>

class Camera {
public:
    __host__ __device__ Camera() = default;

    __host__ __device__ Camera(int width, int height, Point3D lookFrom, Point3D lookAt, Vector3D vectorUp, double fov, double aspectRatio) {
        auto theta = fov * CUDART_PI / 180.0;
        auto h = tan(theta / 2.0);
        auto viewportHeight = 2.0 * h;
        auto viewportWidth = aspectRatio * viewportHeight;

        Vector3D w = unitVector(lookFrom - lookAt);
        Vector3D u = unitVector(cross(vectorUp, w));
        Vector3D v = cross(w, u);

        _origin = lookFrom;
        _horizontal = u * viewportWidth;
        _vertical = v * viewportHeight;
        _lower_left_corner = _origin - _horizontal / 2 - _vertical / 2 - w;
    }

    __device__ Ray getRay(float u, float v) const {
        return Ray(_origin, _lower_left_corner + _horizontal * u + _vertical * v - _origin);
    }

    __host__ __device__ void getResolution(int &w, int &h) const {
        w = _width;
        h = _height;
    }

public:
    int _width, _height;
    Point3D _origin, _lower_left_corner;
    Vector3D _horizontal, _vertical;
};

#endif