#include "QRCodeScanner.h"
#include <quirc.h>
#include <QVideoFrame>
#include <QImage>
#include <QTimer>
#include <QDebug>
#include <QUrl>
#include <QFile>

QRCodeScanner::QRCodeScanner(QObject *parent)
    : QObject(parent)
    , m_camera(nullptr)
    , m_captureSession(nullptr)
    , m_videoSink(nullptr)
{
    m_scanTimer = new QTimer(this);
    connect(m_scanTimer, &QTimer::timeout, this, &QRCodeScanner::processFrame);
}

QRCodeScanner::~QRCodeScanner()
{
    stop();
}

QVideoSink* QRCodeScanner::videoSink() const
{
    return m_videoSink;
}

void QRCodeScanner::setVideoSink(QVideoSink *sink)
{
    if (m_videoSink == sink)
        return;

    m_videoSink = sink;
    emit videoSinkChanged();
}

bool QRCodeScanner::scanning() const
{
    return m_scanning;
}

bool QRCodeScanner::isSupported() const
{
    return true;
}

void QRCodeScanner::start()
{
    if (m_scanning) {
        qWarning() << "扫描已在进行中";
        return;
    }

    if (!m_videoSink) {
        emit scanFailed("未设置视频接收器");
        return;
    }

    qDebug() << "启动二维码扫描器";

    // 创建相机
    m_camera = new QCamera(this);

    // 创建捕获会话
    m_captureSession = new QMediaCaptureSession(this);
    m_captureSession->setCamera(m_camera);
    m_captureSession->setVideoOutput(m_videoSink);

    // 启动相机
    m_camera->start();

    // 启动定时器处理帧（每 500ms 处理一次，避免性能问题）
    m_scanTimer->start(500);

    m_scanning = true;
    emit scanningChanged();

    qDebug() << "二维码扫描器已启动";
}

void QRCodeScanner::stop()
{
    if (!m_scanning) {
        return;
    }

    qDebug() << "停止二维码扫描器";

    m_scanTimer->stop();

    if (m_camera) {
        m_camera->stop();
        m_camera->deleteLater();
        m_camera = nullptr;
    }

    if (m_captureSession) {
        m_captureSession->deleteLater();
        m_captureSession = nullptr;
    }

    m_scanning = false;
    emit scanningChanged();
}

void QRCodeScanner::processFrame()
{
    if (!m_videoSink || !m_videoSink->videoFrame().isValid()) {
        return;
    }

    // 获取当前视频帧
    QVideoFrame frame = m_videoSink->videoFrame();
    QImage image = frame.toImage();

    if (image.isNull()) {
        return;
    }

    // 解码二维码
    QString result = decodeQRCode(image);

    if (!result.isEmpty()) {
        qDebug() << "扫描成功:" << result;

        // 停止扫描
        stop();

        // 发送成功信号
        emit scanSuccess(result);
    }
}

QString QRCodeScanner::decodeQRCode(const QImage &image)
{
    if (image.isNull()) {
        return QString();
    }

    // 1. 创建 quirc 实例
    struct quirc *qr = quirc_new();
    if (!qr) {
        qWarning() << "创建 quirc 实例失败";
        return QString();
    }

    // 2. 调整内部缓冲区大小
    if (quirc_resize(qr, image.width(), image.height()) < 0) {
        qWarning() << "调整 quirc 缓冲区大小失败";
        quirc_destroy(qr);
        return QString();
    }

    // 3. 获取图像数据指针（必须是灰度图！）
    quint8 *imgData = quirc_begin(qr, nullptr, nullptr);

    // 4. 将 QImage 转为灰度并填充到 imgData
    QImage gray = image.convertToFormat(QImage::Format_Grayscale8);
    for (int y = 0; y < gray.height(); ++y) {
        const uchar *line = gray.scanLine(y);
        memcpy(imgData + y * gray.width(), line, gray.width());
    }

    // 5. 结束填充
    quirc_end(qr);

    // 6. 解码
    QString result;
    int numCodes = quirc_count(qr);
    qDebug() << "检测到" << numCodes << "个二维码";

    for (int i = 0; i < numCodes; ++i) {
        struct quirc_code code;
        struct quirc_data data;
        quirc_extract(qr, i, &code);

        if (quirc_decode(&code, &data) == QUIRC_SUCCESS) {
            result = QString::fromUtf8(reinterpret_cast<const char*>(data.payload), data.payload_len);
            qDebug() << "解码成功:" << result;
            break;
        }
    }

    // 7. 清理资源
    quirc_destroy(qr);

    return result;
}

void QRCodeScanner::scanImage(const QString &filePath)
{
    qDebug() << "开始扫描图片文件:" << filePath;

    // 处理 file:// URL
    QString path = filePath;
    if (path.startsWith("file://")) {
        path = QUrl(filePath).toLocalFile();
    }

    // 检查文件是否存在
    if (!QFile::exists(path)) {
        qWarning() << "文件不存在:" << path;
        emit scanFailed("文件不存在");
        return;
    }

    // 加载图片
    QImage image(path);
    if (image.isNull()) {
        qWarning() << "无法加载图片:" << path;
        emit scanFailed("无法加载图片");
        return;
    }

    qDebug() << "图片加载成功, 尺寸:" << image.size();

    // 解码二维码
    QString result = decodeQRCode(image);

    if (!result.isEmpty()) {
        qDebug() << "图片扫描成功:" << result;
        emit scanSuccess(result);
    } else {
        qWarning() << "未能识别二维码/条形码";
        emit scanFailed("未能识别二维码/条形码");
    }
}
