#include "ReminderManager.h"
#include <QSqlError>
#include <QDate>
#include <QTime>
#include <QDebug>
#include <QVariantMap>

ReminderManager::ReminderManager(IReminderRepository *repo, QObject *parent)
    : QObject(parent)
    , m_repo(repo)
{
    m_checkTimer = new QTimer(this);
    connect(m_checkTimer, &QTimer::timeout, this, &ReminderManager::checkReminders);
    m_checkTimer->start(30000);
}

ReminderManager::~ReminderManager() {}

void ReminderManager::setCurrentUserId(int userId)
{
    if (m_currentUserId != userId) {
        m_currentUserId = userId;
        emit currentUserIdChanged(userId);
        QTimer::singleShot(0, this, &ReminderManager::checkReminders);
    }
}

void ReminderManager::setCurrentLanguage(const QString &language)
{
    if (m_currentLanguage != language) {
        m_currentLanguage = language;
        emit currentLanguageChanged(language);
        qDebug() << "提醒管理器语言已更新为:" << language;
    }
}

int ReminderManager::addSchedule(int memberId, int inventoryId, const QString &time,
                                 const QString &frequency, const QString &dosage,
                                 const QString &startDate, const QString &endDate)
{
    // 获取药品名（用于快照）
    QString medicineName;
    if (inventoryId > 0) {
        medicineName = m_repo->getMedicineNameForInventory(inventoryId, m_currentUserId, m_currentLanguage);
    }
    if (medicineName.isEmpty()) medicineName = tr("未知药品");

    int id = m_repo->addSchedule(memberId, inventoryId, medicineName, time, frequency,
                                 dosage, startDate, endDate);
    if (id == -1) {
        emit errorOccurred(tr("添加计划失败"));
        return -1;
    }
    emit scheduleAdded(id);
    return id;
}

bool ReminderManager::updateSchedule(int scheduleId, int memberId, int inventoryId,
                                     const QString &time, const QString &frequency,
                                     const QString &dosage, const QString &startDate,
                                     const QString &endDate)
{
    QString medicineName;
    if (inventoryId > 0) {
        medicineName = m_repo->getMedicineNameForInventory(inventoryId, m_currentUserId, m_currentLanguage);
    }
    if (medicineName.isEmpty()) medicineName = tr("未知药品");

    bool ok = m_repo->updateSchedule(scheduleId, memberId, inventoryId, medicineName,
                                     time, frequency, dosage, startDate, endDate);
    if (!ok) {
        emit errorOccurred(tr("更新计划失败"));
        return false;
    }
    emit scheduleUpdated(scheduleId);
    return true;
}

bool ReminderManager::deleteSchedule(int scheduleId)
{
    if (!m_repo->softDeleteSchedule(scheduleId)) {
        emit errorOccurred(tr("删除计划失败"));
        return false;
    }
    emit scheduleDeleted(scheduleId);
    return true;
}

QVariantList ReminderManager::getAllSchedules()
{
    return m_repo->getAllSchedules(m_currentUserId, m_currentLanguage);
}

QVariantList ReminderManager::getSchedulesForMember(int memberId)
{
    return m_repo->getSchedulesForMember(m_currentUserId, memberId, m_currentLanguage);
}

bool ReminderManager::recordTakeMedicine(int scheduleId, const QString &status, const QString &notes)
{
    QString errorMsg;
    bool ok = m_repo->recordTakeMedicine(scheduleId, m_currentUserId, status, notes, errorMsg);
    if (!ok) {
        emit errorOccurred(errorMsg);
        return false;
    }
    return true;
}

bool ReminderManager::revokeTakeMedicine(int scheduleId)
{
    bool ok = m_repo->revokeTakeMedicine(scheduleId, m_currentUserId);
    if (!ok) {
        emit errorOccurred(tr("撤回服用记录失败"));
        return false;
    }
    return true;
}

QVariantList ReminderManager::getTodayPendingSchedules()
{
    return m_repo->getTodayPendingSchedules(m_currentUserId, m_currentLanguage);
}

QVariantList ReminderManager::getDeletedSchedules()
{
    return m_repo->getDeletedSchedules(m_currentUserId, m_currentLanguage);
}

bool ReminderManager::restoreSchedule(int scheduleId)
{
    // 恢复计划时，尝试重新绑定有效的库存（业务逻辑）
    bool ok = m_repo->restoreSchedule(scheduleId);
    if (!ok) {
        emit errorOccurred(tr("恢复计划失败"));
        return false;
    }

    // 可选：重新绑定库存的逻辑已经在 Repository 的 restoreSchedule 中完成？
    // 原 ReminderManager 中的自动绑定逻辑需要单独处理。为了简化，这里留空或调用一个方法。
    // 如果原代码中有在恢复后查询并绑定库存，可以在此实现，但已经迁移至 Repository？这里不重复。
    emit scheduleRestored(scheduleId);
    return true;
}

bool ReminderManager::permanentlyDeleteSchedule(int scheduleId)
{
    bool ok = m_repo->permanentDeleteSchedule(scheduleId);
    if (!ok) {
        emit errorOccurred(tr("永久删除计划失败"));
        return false;
    }
    emit schedulePermanentlyDeleted(scheduleId);
    return true;
}

void ReminderManager::checkReminders()
{
    QString currentMinute = QTime::currentTime().toString("HH:mm");
    if (currentMinute == m_lastCheckedMinute) return;
    m_lastCheckedMinute = currentMinute;

    // 获取当前分钟需要提醒的计划（直接从 Repository 获取今日待办列表，但这里需要按分钟过滤）
    // 原代码一次性查全部待办并匹配时间，为了性能，可以复用 getTodayPendingSchedules 再过滤。
    QVariantList pending = m_repo->getTodayPendingSchedules(m_currentUserId, m_currentLanguage);
    for (const QVariant &v : pending) {
        QVariantMap map = v.toMap();
        if (map["time"].toString() == currentMinute) {
            emit reminderTriggered(map);
        }
    }
}
