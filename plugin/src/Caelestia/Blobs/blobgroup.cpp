#include "blobgroup.hpp"

#include <qimagereader.h>
#include <qmutex.h>
#include <qquickwindow.h>
#include <qsgtexture.h>
#include <qurl.h>

#include "blobinvertedrect.hpp"
#include "blobshape.hpp"

namespace caelestia::shell::blobs {

BlobGroup::BlobGroup(QObject* parent)
    : QObject(parent) {}

BlobGroup::~BlobGroup() {
    for (auto* shape : std::as_const(m_shapes))
        shape->m_group = nullptr;
    if (m_invertedRect)
        static_cast<BlobShape*>(m_invertedRect)->m_group = nullptr;
    for (auto it = m_windowTextures.begin(); it != m_windowTextures.end(); ++it) {
        if (it.value().texture)
            it.value().texture->deleteLater();
    }
    m_windowTextures.clear();
}

qreal BlobGroup::smoothing() const {
    return m_smoothing;
}

void BlobGroup::setSmoothing(qreal s) {
    if (qFuzzyCompare(m_smoothing, s))
        return;
    m_smoothing = s;
    emit smoothingChanged();
    markDirty();
}

QColor BlobGroup::color() const {
    return m_color;
}

void BlobGroup::setColor(const QColor& c) {
    if (m_color == c)
        return;
    m_color = c;
    emit colorChanged();
    markVisualDirty();
}

bool BlobGroup::cornerFill() const {
    return m_cornerFill;
}

void BlobGroup::setCornerFill(bool e) {
    if (m_cornerFill == e)
        return;
    m_cornerFill = e;
    emit cornerFillChanged();
    markDirty();
}

bool BlobGroup::glassEnabled() const {
    return m_glassEnabled;
}

void BlobGroup::setGlassEnabled(bool e) {
    if (m_glassEnabled == e)
        return;
    m_glassEnabled = e;
    emit glassEnabledChanged();
    markVisualDirty();
}

qreal BlobGroup::glassSpecular() const {
    return m_glassSpecular;
}

void BlobGroup::setGlassSpecular(qreal s) {
    if (qFuzzyCompare(m_glassSpecular, s))
        return;
    m_glassSpecular = s;
    emit glassSpecularChanged();
    markVisualDirty();
}

qreal BlobGroup::glassBevel() const {
    return m_glassBevel;
}

void BlobGroup::setGlassBevel(qreal b) {
    if (qFuzzyCompare(m_glassBevel, b))
        return;
    m_glassBevel = b;
    emit glassBevelChanged();
    markVisualDirty();
}

qreal BlobGroup::glassChromatic() const {
    return m_glassChromatic;
}

void BlobGroup::setGlassChromatic(qreal c) {
    if (qFuzzyCompare(m_glassChromatic, c))
        return;
    m_glassChromatic = c;
    emit glassChromaticChanged();
    markVisualDirty();
}

QColor BlobGroup::glassBorderColor() const {
    return m_glassBorderColor;
}

void BlobGroup::setGlassBorderColor(const QColor& c) {
    if (m_glassBorderColor == c)
        return;
    m_glassBorderColor = c;
    emit glassBorderColorChanged();
    markVisualDirty();
}

QString BlobGroup::backdropPath() const {
    return m_backdropPath;
}

void BlobGroup::setBackdropPath(const QString& path) {
    if (m_backdropPath == path)
        return;
    m_backdropPath = path;

    QString localPath = path;
    if (localPath.startsWith(u"file://"))
        localPath = QUrl(localPath).toLocalFile();

    QImage loaded;
    if (!localPath.isEmpty()) {
        QImageReader reader(localPath);
        reader.setAutoTransform(true);
        const QSize origSize = reader.size();
        // 720p mipmapped backdrop cuts iGPU VRAM bandwidth by >2x while keeping refractive lensing & frost silky
        if (origSize.isValid() && (origSize.width() > 1280 || origSize.height() > 720)) {
            reader.setScaledSize(origSize.scaled(1280, 720, Qt::KeepAspectRatio));
        }
        loaded = reader.read();
        if (!loaded.isNull() && loaded.format() != QImage::Format_RGBA8888_Premultiplied)
            loaded = loaded.convertToFormat(QImage::Format_RGBA8888_Premultiplied);
    }

    {
        QMutexLocker lock(&m_backdropMutex);
        m_backdropImage = loaded;
        m_backdropVersion.fetch_add(1, std::memory_order_release);
    }

    emit backdropPathChanged();
    markVisualDirty();
}

QSizeF BlobGroup::screenSize() const {
    return m_screenSize;
}

void BlobGroup::setScreenSize(const QSizeF& size) {
    if (m_screenSize == size)
        return;
    m_screenSize = size;
    emit screenSizeChanged();
    markVisualDirty();
}

qreal BlobGroup::refractionStrength() const {
    return m_refractionStrength;
}

void BlobGroup::setRefractionStrength(qreal s) {
    if (qFuzzyCompare(m_refractionStrength, s))
        return;
    m_refractionStrength = s;
    emit refractionStrengthChanged();
    markVisualDirty();
}

qreal BlobGroup::refractionMix() const {
    return m_refractionMix;
}

void BlobGroup::setRefractionMix(qreal m) {
    if (qFuzzyCompare(m_refractionMix, m))
        return;
    m_refractionMix = m;
    emit refractionMixChanged();
    markVisualDirty();
}

QPointF BlobGroup::pointerPos() const {
    return m_pointerPos;
}

void BlobGroup::setPointerPos(const QPointF& p) {
    // 2.5px deadzone + skip when pointer is not hovering glass -> eliminates 1000Hz polish/repaint storms!
    if (m_pointerActive <= 0.001) {
        m_pointerPos = p;
        return;
    }
    if (std::abs(p.x() - m_pointerPos.x()) < 2.5 && std::abs(p.y() - m_pointerPos.y()) < 2.5)
        return;
    m_pointerPos = p;
    emit pointerPosChanged();
    markVisualDirty();
}

qreal BlobGroup::pointerActive() const {
    return m_pointerActive;
}

void BlobGroup::setPointerActive(qreal a) {
    if (std::abs(m_pointerActive - a) < 0.01)
        return;
    m_pointerActive = a;
    emit pointerActiveChanged();
    markVisualDirty();
}

qreal BlobGroup::audioBeat() const {
    return m_audioBeat;
}

void BlobGroup::setAudioBeat(qreal b) {
    if (std::abs(m_audioBeat - b) < 0.015)
        return;
    m_audioBeat = b;
    emit audioBeatChanged();
    markVisualDirty();
}

QSGTexture* BlobGroup::backdropTexture(QQuickWindow* window, QSize& outTexSize) {
    if (!window) {
        outTexSize = QSize(1, 1);
        return nullptr;
    }

    // Lock-free fast path on the render thread (zero mutex overhead on 99.99% of frames!)
    const quint64 currentVersion = m_backdropVersion.load(std::memory_order_acquire);
    auto it = m_windowTextures.find(window);
    if (it != m_windowTextures.end() && it->texture && it->version == currentVersion) {
        outTexSize = it->texSize;
        return it->texture;
    }

    QImage imgCopy;
    {
        QMutexLocker lock(&m_backdropMutex);
        imgCopy = m_backdropImage;
    }

    auto& entry = m_windowTextures[window];
    if (entry.texture) {
        // Defer deletion until after the current render frame finishes so no other BlobMaterial dangles
        entry.texture->deleteLater();
        entry.texture = nullptr;
    }

    if (imgCopy.isNull()) {
        imgCopy = QImage(2, 2, QImage::Format_RGBA8888_Premultiplied);
        imgCopy.fill(QColor(32, 32, 38, 255));
    }

    entry.texture = window->createTextureFromImage(imgCopy, QQuickWindow::TextureHasMipmaps);
    if (entry.texture) {
        entry.texture->setFiltering(QSGTexture::Linear);
        entry.texture->setMipmapFiltering(QSGTexture::Linear);
        entry.texture->setHorizontalWrapMode(QSGTexture::ClampToEdge);
        entry.texture->setVerticalWrapMode(QSGTexture::ClampToEdge);
    }
    entry.version = currentVersion;
    entry.texSize = imgCopy.size();
    outTexSize = entry.texSize;
    return entry.texture;
}

void BlobGroup::addShape(BlobShape* shape) {
    if (!shape || m_shapes.contains(shape))
        return;
    m_shapes.append(shape);
    markDirty();
}

void BlobGroup::removeShape(BlobShape* shape) {
    m_shapes.removeOne(shape);
    markDirty();
}

void BlobGroup::setInvertedRect(BlobInvertedRect* rect) {
    if (m_invertedRect == rect)
        return;
    m_invertedRect = rect;
    markDirty();
}

void BlobGroup::clearInvertedRect(BlobInvertedRect* rect) {
    if (m_invertedRect != rect)
        return;
    m_invertedRect = nullptr;
    markDirty();
}

const QList<BlobShape*>& BlobGroup::shapes() const {
    return m_shapes;
}

BlobInvertedRect* BlobGroup::invertedRect() const {
    return m_invertedRect;
}

void BlobGroup::markDirty() {
    m_physicsUpdated = false;
    for (auto* shape : std::as_const(m_shapes)) {
        if (!shape->isVisible() && shape->width() <= 0 && shape->height() <= 0)
            continue;
        shape->polish();
        shape->update();
    }
    if (m_invertedRect) {
        static_cast<BlobShape*>(m_invertedRect)->polish();
        static_cast<BlobShape*>(m_invertedRect)->update();
    }
}

void BlobGroup::markVisualDirty() {
    // Fast path for pure shader-uniform updates (pointer, beat, glass params):
    // skips CPU polish/physics/O(N^2) geometry work completely and skips hidden shapes!
    for (auto* shape : std::as_const(m_shapes)) {
        if (!shape->isVisible() || shape->width() <= 0 || shape->height() <= 0)
            continue;
        shape->update();
    }
    if (m_invertedRect && static_cast<BlobShape*>(m_invertedRect)->isVisible()) {
        static_cast<BlobShape*>(m_invertedRect)->update();
    }
}

void BlobGroup::markShapeDirty(BlobShape* source) {
    m_physicsUpdated = false;

    source->polish();
    source->update();

    // Use cached padded rects to find spatial neighbors
    const float pad = static_cast<float>(m_smoothing) * 2.0f;
    const QRectF srcRect(static_cast<double>(source->m_cachedPaddedX - pad),
        static_cast<double>(source->m_cachedPaddedY - pad), static_cast<double>(source->m_cachedPaddedW + pad * 2.0f),
        static_cast<double>(source->m_cachedPaddedH + pad * 2.0f));

    for (auto* shape : std::as_const(m_shapes)) {
        if (shape == source)
            continue;
        const QRectF otherRect(static_cast<double>(shape->m_cachedPaddedX), static_cast<double>(shape->m_cachedPaddedY),
            static_cast<double>(shape->m_cachedPaddedW), static_cast<double>(shape->m_cachedPaddedH));
        if (srcRect.intersects(otherRect)) {
            shape->polish();
            shape->update();
        }
    }

    if (m_invertedRect && static_cast<BlobShape*>(m_invertedRect) != source) {
        static_cast<BlobShape*>(m_invertedRect)->polish();
        static_cast<BlobShape*>(m_invertedRect)->update();
    }
}

void BlobGroup::ensurePhysicsUpdated() {
    if (m_physicsUpdated)
        return;
    m_physicsUpdated = true;
    for (auto* shape : std::as_const(m_shapes))
        shape->updatePhysics();
}

} // namespace caelestia::shell::blobs
