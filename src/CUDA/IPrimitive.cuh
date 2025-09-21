#ifndef ISHAPE_CUH
#define ISHAPE_CUH

#include "Ray.hpp"
#include "Vector3D.hpp"
#include "Math/AxisAlignement.hpp"

namespace RayTracer {

    struct hitRecord {
        Point3D p;
        double t;
        double u;
        double v;
        bool front_face;
        Vector3D normal;
        int materialIndex; // Use index or flat array instead of shared_ptr

        __device__ void set_face_normal(const RayTracer::Ray& r, const Vector3D& outward_normal) {
            front_face = Vector3D::dot(r.direction(), outward_normal) < 0;
            normal = front_face ? outward_normal : -outward_normal;
        }
    };

    // ShapeType enum for dispatching
    enum class PrimitiveType {
        Sphere,
        Plane,
        // Add more if needed
    };

    // Simplified flat struct to represent a shape
    struct IPrimitive {
        PrimitiveType type;
        Point3D position;
        Vector3D normal; // For planes
        double radius;   // For spheres
        double height;   // For cylinders/cones if needed
        int materialIndex;

        // Example of dispatch function (sphere vs plane)
        __device__ bool hit(const RayTracer::Ray& r, double tMin, double tMax, hitRecord& rec) const {
            switch (type) {
                case PrimitiveType::Sphere:
                    return hitSphere(r, tMin, tMax, rec);
                case PrimitiveType::Plane:
                    return hitPlane(r, tMin, tMax, rec);
                default:
                    return false;
            }
        }

        __device__ bool hitSphere(const RayTracer::Ray& r, double tMin, double tMax, hitRecord& rec) const {
            Vector3D oc = r.origin() - position;
            auto a = r.direction().lengthSquared();
            auto half_b = Vector3D::dot(oc, r.direction());
            auto c = oc.lengthSquared() - radius * radius;
            auto discriminant = half_b * half_b - a * c;

            if (discriminant < 0) return false;
            auto sqrtd = sqrt(discriminant);

            auto root = (-half_b - sqrtd) / a;
            if (root < tMin || tMax < root) {
                root = (-half_b + sqrtd) / a;
                if (root < tMin || tMax < root)
                    return false;
            }

            rec.t = root;
            rec.p = r.at(rec.t);
            Vector3D outward_normal = (rec.p - position) / radius;
            rec.set_face_normal(r, outward_normal);
            rec.materialIndex = materialIndex;
            return true;
        }

        __device__ bool hitPlane(const RayTracer::Ray& r, double tMin, double tMax, hitRecord& rec) const {
            double denom = Vector3D::dot(normal, r.direction());
            if (fabs(denom) > 1e-6) {
                Vector3D p0l0 = position - r.origin();
                double t = Vector3D::dot(p0l0, normal) / denom;
                if (t >= tMin && t <= tMax) {
                    rec.t = t;
                    rec.p = r.at(t);
                    rec.set_face_normal(r, normal);
                    rec.materialIndex = materialIndex;
                    return true;
                }
            }
            return false;
        }
    };
}

#endif // ISHAPE_CUH
