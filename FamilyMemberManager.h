#ifndef FAMILYMEMBERMANAGER_H
#define FAMILYMEMBERMANAGER_H

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QVariantList>
#include "src/AllRepositories.h"

class FamilyMemberManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int currentUserId READ currentUserId WRITE setCurrentUserId NOTIFY currentUserIdChanged)

public:
    explicit FamilyMemberManager(IFamilyMemberRepository *repo, QObject *parent = nullptr);
    ~FamilyMemberManager();

    int currentUserId() const { return m_currentUserId; }
    void setCurrentUserId(int userId);

    Q_INVOKABLE int addMember(const QString &name,
                              const QString &gender,
                              int age,
                              const QString &allergies,
                              const QString &medicalHistory,
                              const QString &relationship);

    Q_INVOKABLE bool updateMember(int memberId,
                                  const QString &name,
                                  const QString &gender,
                                  int age,
                                  const QString &allergies,
                                  const QString &medicalHistory,
                                  const QString &relationship);

    Q_INVOKABLE bool deleteMember(int memberId);

    Q_INVOKABLE QVariantList getAllMembers();
    Q_INVOKABLE QVariantMap getMemberDetails(int memberId);

signals:
    void memberAdded(int memberId);
    void memberUpdated(int memberId);
    void memberDeleted(int memberId);
    void errorOccurred(const QString &message);
    void currentUserIdChanged(int userId);

private:
    IFamilyMemberRepository *m_repo;
    int m_currentUserId = -1;
};

#endif // FAMILYMEMBERMANAGER_H
