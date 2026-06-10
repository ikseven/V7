#ifndef REMINDERMANAGER_H
#define REMINDERMANAGER_H

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>
#include <QTimer>
#include "src/AllRepositories.h"

class ReminderManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int currentUserId READ currentUserId WRITE setCurrentUserId NOTIFY currentUserIdChanged)
    Q_PROPERTY(QString currentLanguage READ currentLanguage WRITE setCurrentLanguage NOTIFY currentLanguageChanged)

public:
    explicit ReminderManager(IReminderRepository *repo, QObject *parent = nullptr);
    ~ReminderManager();

    int currentUserId() const { return m_currentUserId; }
    void setCurrentUserId(int userId);
    QString currentLanguage() const { return m_currentLanguage; }
    void setCurrentLanguage(const QString &language);

    // 计划管理
    Q_INVOKABLE int addSchedule(int memberId, int inventoryId, const QString &time,
                                const QString &frequency, const QString &dosage,
                                const QString &startDate, const QString &endDate = "");
    Q_INVOKABLE bool updateSchedule(int scheduleId, int memberId, int inventoryId,
                                    const QString &time, const QString &frequency,
                                    const QString &dosage, const QString &startDate,
                                    const QString &endDate = "");
    Q_INVOKABLE bool deleteSchedule(int scheduleId);
    Q_INVOKABLE QVariantList getAllSchedules();
    Q_INVOKABLE QVariantList getSchedulesForMember(int memberId);
    Q_INVOKABLE bool recordTakeMedicine(int scheduleId, const QString &status = "taken", const QString &notes = "");
    Q_INVOKABLE bool revokeTakeMedicine(int scheduleId);
    Q_INVOKABLE QVariantList getTodayPendingSchedules();

    // 回收站
    Q_INVOKABLE QVariantList getDeletedSchedules();
    Q_INVOKABLE bool restoreSchedule(int scheduleId);
    Q_INVOKABLE bool permanentlyDeleteSchedule(int scheduleId);

signals:
    void scheduleAdded(int scheduleId);
    void scheduleUpdated(int scheduleId);
    void scheduleDeleted(int scheduleId);
    void reminderTriggered(const QVariantMap &reminderInfo);
    void errorOccurred(const QString &message);
    void currentUserIdChanged(int userId);
    void currentLanguageChanged(const QString &language);
    void scheduleRestored(int scheduleId);
    void schedulePermanentlyDeleted(int scheduleId);

private slots:
    void checkReminders();

private:
    IReminderRepository *m_repo;
    int m_currentUserId = -1;
    QString m_currentLanguage = "zh";
    QTimer *m_checkTimer;
    QString m_lastCheckedMinute;
};

#endif // REMINDERMANAGER_H
