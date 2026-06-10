#ifndef DASHBOARDMANAGER_H
#define DASHBOARDMANAGER_H

#include <QObject>
#include <QVariantMap>
#include <QVariantList>
#include "src/AllRepositories.h"

class DashboardManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int totalMedicines READ totalMedicines NOTIFY statsChanged)
    Q_PROPERTY(int expiringSoon READ expiringSoon NOTIFY statsChanged)
    Q_PROPERTY(int expired READ expired NOTIFY statsChanged)
    Q_PROPERTY(int lowStock READ lowStock NOTIFY statsChanged)
    Q_PROPERTY(int todayReminders READ todayReminders NOTIFY statsChanged)
    Q_PROPERTY(int familyMembers READ familyMembers NOTIFY statsChanged)
    Q_PROPERTY(int currentUserId READ currentUserId WRITE setCurrentUserId NOTIFY currentUserIdChanged)

public:
    explicit DashboardManager(IDashboardRepository *repo, QObject *parent = nullptr);
    ~DashboardManager();

    int currentUserId() const { return m_currentUserId; }
    void setCurrentUserId(int userId);

    Q_INVOKABLE void refreshStats();

    int totalMedicines() const { return m_totalMedicines; }
    int expiringSoon() const { return m_expiringSoon; }
    int expired() const { return m_expired; }
    int lowStock() const { return m_lowStock; }
    int todayReminders() const { return m_todayReminders; }
    int familyMembers() const { return m_familyMembers; }

    Q_INVOKABLE QVariantList getMedicineCategories();
    Q_INVOKABLE QVariantList getConsumptionTrend();
    Q_INVOKABLE QVariantList getTodayReminders();
    Q_INVOKABLE QVariantList getExpiringSoonList();
    Q_INVOKABLE QVariantList getExpiredList();
    Q_INVOKABLE QVariantList getLowStockList();
    Q_INVOKABLE bool getExpirySummary(int &expiredCount, int &expiringSoonCount);

signals:
    void statsChanged();
    void currentUserIdChanged(int userId);

private:
    void loadStats();
    void loadTotalMedicines();
    void loadExpiringStats();
    void loadLowStockStats();
    void loadTodayReminders();
    void loadFamilyMembers();

    IDashboardRepository *m_repo;
    int m_currentUserId = -1;
    int m_totalMedicines = 0;
    int m_expiringSoon = 0;
    int m_expired = 0;
    int m_lowStock = 0;
    int m_todayReminders = 0;
    int m_familyMembers = 0;
    QString m_currentLanguage = "zh";
};

#endif // DASHBOARDMANAGER_H
