#ifndef VECTOR3D_CUH
#define VECTOR3D_CUH

#include <cmath>
#include <curand_kernel.h>

class Vector3D {
public:
    double e[3];

    __host__ __device__ Vector3D() : e{0, 0, 0} {}
    __host__ __device__ Vector3D(double x, double y, double z) : e{x, y, z} {}

    __host__ __device__ double x() const { return e[0]; }
    __host__ __device__ double y() const { return e[1]; }
    __host__ __device__ double z() const { return e[2]; }

    __host__ __device__ Vector3D operator-() const { return Vector3D(-e[0], -e[1], -e[2]); }
    __host__ __device__ Vector3D operator+(const Vector3D &v) const { return Vector3D(e[0] + v.e[0], e[1] + v.e[1], e[2] + v.e[2]); }
    __host__ __device__ Vector3D operator-(const Vector3D &v) const { return Vector3D(e[0] - v.e[0], e[1] - v.e[1], e[2] - v.e[2]); }
    __host__ __device__ Vector3D operator*(double t) const { return Vector3D(t * e[0], t * e[1], t * e[2]); }
    __host__ __device__ Vector3D operator/(double t) const { return *this * (1 / t); }

    __host__ __device__ double length() const { return sqrt(lengthSquared()); }
    __host__ __device__ double lengthSquared() const { return e[0]*e[0] + e[1]*e[1] + e[2]*e[2]; }

    __host__ __device__ static double dot(const Vector3D &u, const Vector3D &v) {
        return u.e[0]*v.e[0] + u.e[1]*v.e[1] + u.e[2]*v.e[2];
    }

    __host__ __device__ static Vector3D cross(const Vector3D &u, const Vector3D &v) {
        return Vector3D(
            u.e[1]*v.e[2] - u.e[2]*v.e[1],
            u.e[2]*v.e[0] - u.e[0]*v.e[2],
            u.e[0]*v.e[1] - u.e[1]*v.e[0]
        );
    }

    __host__ __device__ static Vector3D unitVector(const Vector3D &v) {
        return v / v.length();
    }
};

typedef Vector3D Point3D;
typedef Vector3D Color3D;

#endif