#ifndef NOTIFICATIONSERVICE_H
#define NOTIFICATIONSERVICE_H

#include <QObject>
#include <QVariantMap>

class DashboardManager;   // 前向声明

class NotificationService : public QObject
{
    Q_OBJECT
public:
    explicit NotificationService(QObject *parent = nullptr);

    void setCurrentUserId(int userId);
    void setNotificationsEnabled(bool enabled);
    void setDashboardManager(DashboardManager *dashboardManager);   // 新增

    void notifyExpirySummary(int userId);
    void notifyMedicineReminder(const QVariantMap &reminderInfo);

private:
    void requestNotificationPermission();
    bool showNotification(const QString &channelId,
                          const QString &title,
                          const QString &message,
                          int notificationId);

    int m_currentUserId = -1;
    bool m_notificationsEnabled = false;
    DashboardManager *m_dashboardManager = nullptr;   // 新增
};

#endif // NOTIFICATIONSERVICE_H
