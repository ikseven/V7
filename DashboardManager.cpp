#include "DashboardManager.h"
#include <QDebug>

DashboardManager::DashboardManager(IDashboardRepository *repo, QObject *parent)
    : QObject(parent)
    , m_repo(repo)
{
    refreshStats();
}

DashboardManager::~DashboardManager() {}

void DashboardManager::setCurrentUserId(int userId)
{
    if (m_currentUserId != userId) {
        m_currentUserId = userId;
        refreshStats();
        emit currentUserIdChanged(userId);
    }
}

void DashboardManager::refreshStats()
{
    loadStats();
    emit statsChanged();
}

void DashboardManager::loadStats()
{
    loadTotalMedicines();
    loadExpiringStats();
    loadLowStockStats();
    loadTodayReminders();
    loadFamilyMembers();
}

void DashboardManager::loadTotalMedicines()
{
    m_totalMedicines = m_repo->getTotalMedicines(m_currentUserId);
}

void DashboardManager::loadExpiringStats()
{
    m_expiringSoon = m_repo->getExpiringSoonCount(m_currentUserId);
    m_expired = m_repo->getExpiredCount(m_currentUserId);
}

void DashboardManager::loadLowStockStats()
{
    m_lowStock = m_repo->getLowStockCount(m_currentUserId);
}

void DashboardManager::loadTodayReminders()
{
    m_todayReminders = m_repo->getTodayRemindersCount(m_currentUserId);
}

void DashboardManager::loadFamilyMembers()
{
    m_familyMembers = m_repo->getFamilyMembersCount(m_currentUserId);
}

QVariantList DashboardManager::getMedicineCategories()
{
    return m_repo->getMedicineCategories(m_currentUserId, m_currentLanguage);
}

QVariantList DashboardManager::getConsumptionTrend()
{
    return m_repo->getConsumptionTrend(m_currentUserId);
}

QVariantList DashboardManager::getTodayReminders()
{
    return m_repo->getTodayRemindersList(m_currentUserId, m_currentLanguage);
}

QVariantList DashboardManager::getExpiringSoonList()
{
    return m_repo->getExpiringSoonList(m_currentUserId, m_currentLanguage);
}

QVariantList DashboardManager::getExpiredList()
{
    return m_repo->getExpiredList(m_currentUserId, m_currentLanguage);
}

QVariantList DashboardManager::getLowStockList()
{
    return m_repo->getLowStockList(m_currentUserId, m_currentLanguage);
}

bool DashboardManager::getExpirySummary(int &expiredCount, int &expiringSoonCount)
{
    if (!m_repo) return false;
    return m_repo->getExpirySummary(m_currentUserId, expiredCount, expiringSoonCount);
}
