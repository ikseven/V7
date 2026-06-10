#include "NotificationService.h"
#include "DashboardManager.h"
#include <QDate>
#include <QGuiApplication>
#include <QDebug>
#include <QSettings>
#include <QStringList>
#include <QTimer>

#ifdef Q_OS_ANDROID
#include <QtCore/private/qandroidextras_p.h>
#include <QtCore/qjniobject.h>
#include <QtCore/qnativeinterface.h>
#endif

NotificationService::NotificationService(QObject *parent)
    : QObject(parent)
{
    connect(qGuiApp, &QGuiApplication::applicationStateChanged,
            this, [this](Qt::ApplicationState state) {
                if (state == Qt::ApplicationActive)
                    notifyExpirySummary(m_currentUserId);
            });
}

void NotificationService::setDashboardManager(DashboardManager *dashboardManager)
{
    m_dashboardManager = dashboardManager;
}

void NotificationService::setNotificationsEnabled(bool enabled)
{
    if (m_notificationsEnabled == enabled)
        return;
    m_notificationsEnabled = enabled;
    if (!enabled)
        return;
    requestNotificationPermission();
    notifyExpirySummary(m_currentUserId);
    QTimer::singleShot(1000, this, [this]() {
        notifyExpirySummary(m_currentUserId);
    });
}

void NotificationService::setCurrentUserId(int userId)
{
    m_currentUserId = userId;
    if (userId < 0)
        return;
    notifyExpirySummary(userId);
    QTimer::singleShot(1000, this, [this, userId]() {
        if (m_currentUserId == userId)
            notifyExpirySummary(userId);
    });
}

void NotificationService::requestNotificationPermission()
{
#ifdef Q_OS_ANDROID
    if (QNativeInterface::QAndroidApplication::sdkVersion() >= 33) {
        QtAndroidPrivate::requestPermission(
            QStringLiteral("android.permission.POST_NOTIFICATIONS"));
    }
#endif
}

void NotificationService::notifyExpirySummary(int userId)
{
    if (!m_notificationsEnabled || userId < 0 || !m_dashboardManager)
        return;

    QSettings settings;
    const QString today = QDate::currentDate().toString(Qt::ISODate);
    const QString settingsKey = QStringLiteral("notifications/expirySummaryDateV2/%1").arg(userId);
    if (settings.value(settingsKey).toString() == today)
        return;

    int expiredCount = 0;
    int expiringSoonCount = 0;
    if (!m_dashboardManager->getExpirySummary(expiredCount, expiringSoonCount))
        return;

    if (expiredCount == 0 && expiringSoonCount == 0)
        return;

    QStringList parts;
    if (expiredCount > 0)
        parts.append(tr("%1 种药品已过期").arg(expiredCount));
    if (expiringSoonCount > 0)
        parts.append(tr("%1 种药品将在 30 天内过期").arg(expiringSoonCount));

    if (showNotification(QStringLiteral("expiry_alerts_v2"),
                         tr("药品过期提醒"),
                         parts.join(tr("，")),
                         1000 + userId)) {
        settings.setValue(settingsKey, today);
    }
}

void NotificationService::notifyMedicineReminder(const QVariantMap &reminderInfo)
{
    if (!m_notificationsEnabled)
        return;

    QString memberName = reminderInfo.value(QStringLiteral("memberName")).toString();
    if (memberName == QStringLiteral("我"))
        memberName = tr("我");
    const QString medicineName = reminderInfo.value(QStringLiteral("medicineName")).toString();
    const QString dosage = reminderInfo.value(QStringLiteral("dosage")).toString();

    QString message = tr("%1，该服用 %2 了").arg(memberName, medicineName);
    if (!dosage.isEmpty())
        message += tr("，剂量：%1").arg(dosage);
    if (reminderInfo.value(QStringLiteral("expired")).toBool())
        message += tr("。注意：该药品已过期");
    else if (reminderInfo.value(QStringLiteral("outOfStock")).toBool())
        message += tr("。注意：库存不足");

    showNotification(QStringLiteral("medicine_reminders_v2"),
                     tr("服药提醒"),
                     message,
                     200000 + reminderInfo.value(QStringLiteral("id")).toInt());
}

bool NotificationService::showNotification(const QString &channelId,
                                           const QString &title,
                                           const QString &message,
                                           int notificationId)
{
    if (!m_notificationsEnabled)
        return false;

#ifdef Q_OS_ANDROID
    const QJniObject javaChannelId = QJniObject::fromString(channelId);
    const QJniObject javaTitle = QJniObject::fromString(title);
    const QJniObject javaMessage = QJniObject::fromString(message);
    const bool sent = QJniObject::callStaticMethod<jboolean>(
        "cn/drug/manage/NotificationHelper",
        "notify",
        "(Landroid/content/Context;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;I)Z",
        QNativeInterface::QAndroidApplication::context(),
        javaChannelId.object<jstring>(),
        javaTitle.object<jstring>(),
        javaMessage.object<jstring>(),
        notificationId);
    if (!sent)
        qWarning() << "Android notification was not sent:" << title << message;
    return sent;
#else
    Q_UNUSED(channelId)
    Q_UNUSED(title)
    Q_UNUSED(message)
    Q_UNUSED(notificationId)
    return false;
#endif
}
