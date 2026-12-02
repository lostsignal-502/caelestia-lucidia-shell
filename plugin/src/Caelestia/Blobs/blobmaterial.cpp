#include "blobmaterial.hpp"

#include <cstring>

namespace caelestia::shell::blobs {

using Qt::StringLiterals::operator""_s;

static_assert(sizeof(decltype(BlobRectData::excludeMask)) == sizeof(float),
    "BlobMaterial packs excludeMask into a float slot via memcpy");

QSGMaterialType* BlobMaterial::type() const {
    static QSGMaterialType s_type;
    return &s_type;
}

QSGMaterialShader* BlobMaterial::createShader(QSGRendererInterface::RenderMode mode) const {
    Q_UNUSED(mode);
    return new BlobMaterialShader;
}

int BlobMaterial::compare(const QSGMaterial* other) const {
    if (this < other)
        return -1;
    if (this > other)
        return 1;
    return 0;
}

BlobMaterialShader::BlobMaterialShader() {
    setShaderFileName(VertexStage, u":/shaders/blob.vert.qsb"_s);
    setShaderFileName(FragmentStage, u":/shaders/blob.frag.qsb"_s);
}

bool BlobMaterialShader::updateUniformData(RenderState& state, QSGMaterial* newMaterial, QSGMaterial* oldMaterial) {
    Q_UNUSED(oldMaterial);
    auto* mat = static_cast<BlobMaterial*>(newMaterial);
    QByteArray* buf = state.uniformData();
    if (!buf || buf->size() < 1440)
        return false;

    if (state.isMatrixDirty()) {
        const QMatrix4x4 m = state.combinedMatrix();
        memcpy(buf->data(), m.constData(), 64);
    }
    if (state.isOpacityDirty()) {
        const float opacity = state.opacity();
        memcpy(buf->data() + 64, &opacity, 4);
    }

    // Padded rect (offset 68)
    memcpy(buf->data() + 68, &mat->m_paddedX, 4);
    memcpy(buf->data() + 72, &mat->m_paddedY, 4);
    memcpy(buf->data() + 76, &mat->m_paddedW, 4);
    memcpy(buf->data() + 80, &mat->m_paddedH, 4);

    // Smooth factor (offset 84)
    memcpy(buf->data() + 84, &mat->m_smoothFactor, 4);

    // Rect count (offset 88)
    memcpy(buf->data() + 88, &mat->m_rectCount, 4);

    // My index (offset 92)
    memcpy(buf->data() + 92, &mat->m_myIndex, 4);

    // Color as vec4 (offset 96, 16 bytes)
    const float color[4] = {
        mat->m_color.redF(),
        mat->m_color.greenF(),
        mat->m_color.blueF(),
        mat->m_color.alphaF(),
    };
    memcpy(buf->data() + 96, color, 16);

    // Has inverted (offset 112)
    memcpy(buf->data() + 112, &mat->m_hasInverted, 4);

    // Inverted radius (offset 116)
    memcpy(buf->data() + 116, &mat->m_invertedRadius, 4);

    // Padding at 120-127 (skip)

    // Inverted outer (offset 128, 16 bytes)
    memcpy(buf->data() + 128, mat->m_invertedOuter, 16);

    // Inverted inner (offset 144, 16 bytes)
    memcpy(buf->data() + 144, mat->m_invertedInner, 16);

    // Rect data (offset 160, each rect = 5 vec4s = 80 bytes)
    const int count = qMin(mat->m_rectCount, k_maxRects);
    for (int i = 0; i < count; ++i) {
        const auto& r = mat->m_rects[i];
        const int base = 160 + i * 80;
        // Pack excludeMask into props.x via bit-cast (read in shader with floatBitsToInt)
        float maskAsFloat;
        memcpy(&maskAsFloat, &r.excludeMask, sizeof(float));
        const float d0[4] = { r.cx, r.cy, r.hw, r.hh };
        const float d1[4] = { maskAsFloat, r.offsetX, r.offsetY, r.minEig };
        const float d3[4] = { r.screenHalfX, r.screenHalfY, 0.0f, 0.0f };
        memcpy(buf->data() + base, d0, 16);
        memcpy(buf->data() + base + 16, d1, 16);
        memcpy(buf->data() + base + 32, r.invDeform, 16);
        memcpy(buf->data() + base + 48, d3, 16);
        memcpy(buf->data() + base + 64, r.radius, 16);
    }

    // Liquid Glass params (offset 1440, 16 bytes)
    if (buf->size() >= 1456) {
        const float glassParams[4] = {
            mat->m_glassEnabled,
            mat->m_glassSpecular,
            mat->m_glassBevel,
            mat->m_glassChromatic,
        };
        memcpy(buf->data() + 1440, glassParams, 16);
    }

    // Liquid Glass border/specular color (offset 1456, 16 bytes)
    if (buf->size() >= 1472) {
        const float glassBorder[4] = {
            mat->m_glassBorderColor.redF(),
            mat->m_glassBorderColor.greenF(),
            mat->m_glassBorderColor.blueF(),
            mat->m_glassBorderColor.alphaF(),
        };
        memcpy(buf->data() + 1456, glassBorder, 16);
    }

    // Backdrop metrics (offset 1472, 16 bytes)
    if (buf->size() >= 1488) {
        const float backdropMetrics[4] = {
            mat->m_screenW,
            mat->m_screenH,
            mat->m_texW,
            mat->m_texH,
        };
        memcpy(buf->data() + 1472, backdropMetrics, 16);
    }

    // Refraction params (offset 1488, 16 bytes)
    if (buf->size() >= 1504) {
        const float refractParams[4] = {
            mat->m_refractStrength,
            mat->m_refractMix,
            mat->m_hasBackdrop,
            3.0f, // interior mipmap frost LOD
        };
        memcpy(buf->data() + 1488, refractParams, 16);
    }

    // Interactive cursor-tracking + audio-reactive rim params (offset 1504, 16 bytes)
    if (buf->size() >= 1520) {
        const float interactiveParams[4] = {
            mat->m_pointerX,
            mat->m_pointerY,
            mat->m_pointerActive,
            mat->m_audioBeat,
        };
        memcpy(buf->data() + 1504, interactiveParams, 16);
    }

    return true;
}

void BlobMaterialShader::updateSampledImage(RenderState& state, int binding, QSGTexture** texture,
    QSGMaterial* newMaterial, QSGMaterial* oldMaterial) {
    Q_UNUSED(oldMaterial);
    if (binding == 1) {
        auto* mat = static_cast<BlobMaterial*>(newMaterial);
        if (QSGTexture* tex = mat->m_backdropTexture.data()) {
            if (state.rhi() && state.resourceUpdateBatch())
                tex->commitTextureOperations(state.rhi(), state.resourceUpdateBatch());
            *texture = tex;
        }
    }
}

} // namespace caelestia::shell::blobs
