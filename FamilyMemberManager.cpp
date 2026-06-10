#include "FamilyMemberManager.h"
#include <QDebug>

FamilyMemberManager::FamilyMemberManager(IFamilyMemberRepository *repo, QObject *parent)
    : QObject(parent), m_repo(repo)
{
}

FamilyMemberManager::~FamilyMemberManager()
{
}

void FamilyMemberManager::setCurrentUserId(int userId)
{
    if (m_currentUserId != userId) {
        m_currentUserId = userId;
        emit currentUserIdChanged(userId);
    }
}

int FamilyMemberManager::addMember(const QString &name,
                                   const QString &gender,
                                   int age,
                                   const QString &allergies,
                                   const QString &medicalHistory,
                                   const QString &relationship)
{
    int id = m_repo->addMember(m_currentUserId, name, gender, age, allergies, medicalHistory, relationship);
    if (id == -1) {
        emit errorOccurred(tr("添加家庭成员失败"));
        return -1;
    }
    emit memberAdded(id);
    return id;
}

bool FamilyMemberManager::updateMember(int memberId,
                                       const QString &name,
                                       const QString &gender,
                                       int age,
                                       const QString &allergies,
                                       const QString &medicalHistory,
                                       const QString &relationship)
{
    bool ok = m_repo->updateMember(m_currentUserId, memberId, name, gender, age, allergies, medicalHistory, relationship);
    if (!ok) {
        emit errorOccurred(tr("更新家庭成员失败"));
        return false;
    }
    emit memberUpdated(memberId);
    return true;
}

bool FamilyMemberManager::deleteMember(int memberId)
{
    bool ok = m_repo->deleteMember(memberId, m_currentUserId);
    if (!ok) {
        emit errorOccurred(tr("删除家庭成员失败"));
        return false;
    }
    emit memberDeleted(memberId);
    return true;
}

QVariantList FamilyMemberManager::getAllMembers()
{
    return m_repo->getAllMembers(m_currentUserId);
}

QVariantMap FamilyMemberManager::getMemberDetails(int memberId)
{
    return m_repo->getMemberDetails(memberId, m_currentUserId);
}
