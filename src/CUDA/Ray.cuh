#ifndef RAY_CUH
#define RAY_CUH

#include "Vector3D.cuh"

class Ray {
public:
    Point3D orig;
    Vector3D dir;

    __host__ __device__ Ray() {}
    __host__ __device__ Ray(const Point3D& origin, const Vector3D& direction) : orig(origin), dir(direction) {}

    __host__ __device__ Point3D origin() const { return orig; }
    __host__ __device__ Vector3D direction() const { return dir; }
    __host__ __device__ Point3D at(double t) const { return orig + dir * t; }
};

#endif