#pragma once

#include <atomic>

#include <qcolor.h>
#include <qhash.h>
#include <qimage.h>
#include <qlist.h>
#include <qmutex.h>
#include <qobject.h>
#include <qqmlengine.h>
#include <qsize.h>
#include <qstring.h>

class QQuickWindow;
class QSGTexture;

namespace caelestia::shell::blobs {

class BlobShape;
class BlobInvertedRect;

class BlobGroup : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(qreal smoothing READ smoothing WRITE setSmoothing NOTIFY smoothingChanged)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY colorChanged)
    Q_PROPERTY(bool cornerFill READ cornerFill WRITE setCornerFill NOTIFY cornerFillChanged)
    Q_PROPERTY(bool glassEnabled READ glassEnabled WRITE setGlassEnabled NOTIFY glassEnabledChanged)
    Q_PROPERTY(qreal glassSpecular READ glassSpecular WRITE setGlassSpecular NOTIFY glassSpecularChanged)
    Q_PROPERTY(qreal glassBevel READ glassBevel WRITE setGlassBevel NOTIFY glassBevelChanged)
    Q_PROPERTY(qreal glassChromatic READ glassChromatic WRITE setGlassChromatic NOTIFY glassChromaticChanged)
    Q_PROPERTY(QColor glassBorderColor READ glassBorderColor WRITE setGlassBorderColor NOTIFY glassBorderColorChanged)
    Q_PROPERTY(QString backdropPath READ backdropPath WRITE setBackdropPath NOTIFY backdropPathChanged)
    Q_PROPERTY(QSizeF screenSize READ screenSize WRITE setScreenSize NOTIFY screenSizeChanged)
    Q_PROPERTY(qreal refractionStrength READ refractionStrength WRITE setRefractionStrength NOTIFY refractionStrengthChanged)
    Q_PROPERTY(qreal refractionMix READ refractionMix WRITE setRefractionMix NOTIFY refractionMixChanged)
    Q_PROPERTY(QPointF pointerPos READ pointerPos WRITE setPointerPos NOTIFY pointerPosChanged)
    Q_PROPERTY(qreal pointerActive READ pointerActive WRITE setPointerActive NOTIFY pointerActiveChanged)
    Q_PROPERTY(qreal audioBeat READ audioBeat WRITE setAudioBeat NOTIFY audioBeatChanged)

public:
    explicit BlobGroup(QObject* parent = nullptr);
    ~BlobGroup() override;

    [[nodiscard]] qreal smoothing() const;
    void setSmoothing(qreal s);

    [[nodiscard]] QColor color() const;
    void setColor(const QColor& c);

    [[nodiscard]] bool cornerFill() const;
    void setCornerFill(bool e);

    [[nodiscard]] bool glassEnabled() const;
    void setGlassEnabled(bool e);

    [[nodiscard]] qreal glassSpecular() const;
    void setGlassSpecular(qreal s);

    [[nodiscard]] qreal glassBevel() const;
    void setGlassBevel(qreal b);

    [[nodiscard]] qreal glassChromatic() const;
    void setGlassChromatic(qreal c);

    [[nodiscard]] QColor glassBorderColor() const;
    void setGlassBorderColor(const QColor& c);

    [[nodiscard]] QString backdropPath() const;
    void setBackdropPath(const QString& path);

    [[nodiscard]] QSizeF screenSize() const;
    void setScreenSize(const QSizeF& size);

    [[nodiscard]] qreal refractionStrength() const;
    void setRefractionStrength(qreal s);

    [[nodiscard]] qreal refractionMix() const;
    void setRefractionMix(qreal m);

    [[nodiscard]] QPointF pointerPos() const;
    void setPointerPos(const QPointF& p);

    [[nodiscard]] qreal pointerActive() const;
    void setPointerActive(qreal a);

    [[nodiscard]] qreal audioBeat() const;
    void setAudioBeat(qreal b);

    // Called on the scene graph render thread from BlobShape::updatePaintNode
    [[nodiscard]] QSGTexture* backdropTexture(QQuickWindow* window, QSize& outTexSize);

    void addShape(BlobShape* shape);
    void removeShape(BlobShape* shape);

    void setInvertedRect(BlobInvertedRect* rect);
    void clearInvertedRect(BlobInvertedRect* rect);

    [[nodiscard]] const QList<BlobShape*>& shapes() const;
    [[nodiscard]] BlobInvertedRect* invertedRect() const;

    void markDirty();
    void markVisualDirty();
    void markShapeDirty(BlobShape* source);
    void ensurePhysicsUpdated();

signals:
    void smoothingChanged();
    void colorChanged();
    void cornerFillChanged();
    void glassEnabledChanged();
    void glassSpecularChanged();
    void glassBevelChanged();
    void glassChromaticChanged();
    void glassBorderColorChanged();
    void backdropPathChanged();
    void screenSizeChanged();
    void refractionStrengthChanged();
    void refractionMixChanged();
    void pointerPosChanged();
    void pointerActiveChanged();
    void audioBeatChanged();

private:
    struct WindowTexEntry {
        QSGTexture* texture = nullptr;
        quint64 version = 0;
        QSize texSize;
    };

    qreal m_smoothing = 32.0;
    QColor m_color{ 0x44, 0x88, 0xff };
    bool m_cornerFill = true;
    bool m_glassEnabled = true;
    qreal m_glassSpecular = 0.95;
    qreal m_glassBevel = 26.0;
    qreal m_glassChromatic = 0.55;
    QColor m_glassBorderColor{ 255, 255, 255, 140 };
    QString m_backdropPath;
    QSizeF m_screenSize{ 1920.0, 1080.0 };
    qreal m_refractionStrength = 34.0;
    qreal m_refractionMix = 0.92;
    QPointF m_pointerPos{ -9999.0, -9999.0 };
    qreal m_pointerActive = 0.0;
    qreal m_audioBeat = 0.0;
    QMutex m_backdropMutex;
    QImage m_backdropImage;
    std::atomic<quint64> m_backdropVersion{ 0 };
    QHash<QQuickWindow*, WindowTexEntry> m_windowTextures;
    QList<BlobShape*> m_shapes;
    BlobInvertedRect* m_invertedRect = nullptr;
    bool m_physicsUpdated = false;
};

} // namespace caelestia::shell::blobs
