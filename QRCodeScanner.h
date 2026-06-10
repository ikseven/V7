#ifndef QRCODESCANNER_H
#define QRCODESCANNER_H

#include <QObject>
#include <QImage>
#include <QCamera>
#include <QMediaCaptureSession>
#include <QVideoSink>
#include <QTimer>

/**
 * @brief 二维码/条形码扫描器
 *
 * 使用 Qt Multimedia + quirc 实现跨平台扫描
 * 支持 Android、macOS 等平台
 */
class QRCodeScanner : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVideoSink* videoSink READ videoSink WRITE setVideoSink NOTIFY videoSinkChanged)
    Q_PROPERTY(bool scanning READ scanning NOTIFY scanningChanged)

public:
    explicit QRCodeScanner(QObject *parent = nullptr);
    ~QRCodeScanner();

    QVideoSink* videoSink() const;
    void setVideoSink(QVideoSink *sink);

    bool scanning() const;

    /**
     * @brief 启动扫描
     */
    Q_INVOKABLE void start();

    /**
     * @brief 停止扫描
     */
    Q_INVOKABLE void stop();

    /**
     * @brief 检查当前平台是否支持扫描
     */
    Q_INVOKABLE bool isSupported() const;

    /**
     * @brief 扫描图片文件中的二维码/条形码
     * @param filePath 图片文件路径 (支持 file:// 或绝对路径)
     */
    Q_INVOKABLE void scanImage(const QString &filePath);

signals:
    void videoSinkChanged();
    void scanningChanged();
    void scanSuccess(const QString &code);
    void scanFailed(const QString &error);

private slots:
    void processFrame();

private:
    QString decodeQRCode(const QImage &image);

    QCamera *m_camera = nullptr;
    QMediaCaptureSession *m_captureSession = nullptr;
    QVideoSink *m_videoSink = nullptr;
    QTimer *m_scanTimer = nullptr;
    bool m_scanning = false;
};

#endif // QRCODESCANNER_H
