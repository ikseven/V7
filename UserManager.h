#ifndef USERMANAGER_H
#define USERMANAGER_H

#include <QObject>
#include <QString>
#include "src/AllRepositories.h"

class UserManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString currentUsername READ currentUsername NOTIFY usernameChanged)
    Q_PROPERTY(int currentUserId READ currentUserId NOTIFY userIdChanged)
    Q_PROPERTY(bool isLoggedIn READ isLoggedIn NOTIFY loginStatusChanged)

public:
    explicit UserManager(IUserRepository *repo, QObject *parent = nullptr);

    Q_INVOKABLE bool login(const QString &username, const QString &password);
    Q_INVOKABLE bool registerUser(const QString &username, const QString &password);
    Q_INVOKABLE void logout();
    Q_INVOKABLE void restoreLoginState();

    void ensureAdminInitialized();

    QString currentUsername() const { return m_currentUsername; }
    int currentUserId() const { return m_currentUserId; }
    bool isLoggedIn() const { return m_isLoggedIn; }

signals:
    void loginStatusChanged();
    void loginSuccess();
    void loginFailed(const QString &message);
    void usernameChanged();
    void userIdChanged();
    void logoutSuccess();

private:
    void saveLoginState();
    void clearLoginState();

    IUserRepository *m_repo;
    QString m_currentUsername;
    int m_currentUserId = -1;
    bool m_isLoggedIn = false;
};

#endif // USERMANAGER_H
