#pragma once

#include <qcolor.h>
#include <qpointer.h>
#include <qsgmaterial.h>
#include <qsgmaterialshader.h>
#include <qsgtexture.h>

namespace caelestia::shell::blobs {

// Max rects the shader smins over; must match the loop bounds in blob.frag
inline constexpr int k_maxRects = 16;

struct BlobRectData {
    float cx = 0, cy = 0, hw = 0, hh = 0;
    float offsetX = 0, offsetY = 0;
    float minEig = 1.0f;
    // Inverse of 2x2 deformation matrix, column-major for GLSL
    float invDeform[4] = { 1, 0, 0, 1 };
    // Screen-space AABB half-extents of the deformed rect
    float screenHalfX = 0, screenHalfY = 0;
    // Effective per-corner radii (tr, br, bl, tl), pre-computed on CPU
    float radius[4] = { 0, 0, 0, 0 };
    // Bitmask of indices in this rect's m_cachedRects that mutually exclude (or are excluded by) this rect.
    // Used by the shader to skip smin between excluded pairs.
    quint32 excludeMask = 0;
};

class BlobMaterial : public QSGMaterial {
public:
    [[nodiscard]] QSGMaterialType* type() const override;
    [[nodiscard]] QSGMaterialShader* createShader(QSGRendererInterface::RenderMode mode) const override;
    int compare(const QSGMaterial* other) const override;

    float m_paddedX = 0;
    float m_paddedY = 0;
    float m_paddedW = 0;
    float m_paddedH = 0;
    float m_smoothFactor = 32.0f;
    int m_rectCount = 0;
    int m_myIndex = -2;
    QColor m_color{ 0x44, 0x88, 0xff };
    int m_hasInverted = 0;
    float m_invertedRadius = 0;
    float m_invertedOuter[4] = {};
    float m_invertedInner[4] = {};
    BlobRectData m_rects[k_maxRects] = {};
    float m_glassEnabled = 1.0f;
    float m_glassSpecular = 0.95f;
    float m_glassBevel = 26.0f;
    float m_glassChromatic = 0.55f;
    QColor m_glassBorderColor{ 255, 255, 255, 140 };
    QPointer<QSGTexture> m_backdropTexture;
    float m_screenW = 1920.0f;
    float m_screenH = 1080.0f;
    float m_texW = 2.0f;
    float m_texH = 2.0f;
    float m_refractStrength = 34.0f;
    float m_refractMix = 0.92f;
    float m_hasBackdrop = 0.0f;
    float m_pointerX = -9999.0f;
    float m_pointerY = -9999.0f;
    float m_pointerActive = 0.0f;
    float m_audioBeat = 0.0f;
};

class BlobMaterialShader : public QSGMaterialShader {
public:
    BlobMaterialShader();
    bool updateUniformData(RenderState& state, QSGMaterial* newMaterial, QSGMaterial* oldMaterial) override;
    void updateSampledImage(RenderState& state, int binding, QSGTexture** texture, QSGMaterial* newMaterial,
        QSGMaterial* oldMaterial) override;
};

} // namespace caelestia::shell::blobs
