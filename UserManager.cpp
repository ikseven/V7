#include "UserManager.h"
#include <QDebug>
#include <QSettings>

UserManager::UserManager(IUserRepository *repo, QObject *parent)
    : QObject(parent)
    , m_repo(repo)
    , m_isLoggedIn(false)
{
}

bool UserManager::login(const QString &username, const QString &password)
{
    if (username.isEmpty() || password.isEmpty()) {
        emit loginFailed(tr("用户名或密码不能为空"));
        return false;
    }

    QVariantMap user = m_repo->getUser(username, password);
    if (!user.isEmpty()) {
        m_currentUserId = user["id"].toInt();
        m_currentUsername = user["username"].toString();
        m_isLoggedIn = true;

        // 检查是否需要初始化默认数据（比如没有家庭成员）
        if (!m_repo->isFamilyMembersExist(m_currentUserId)) {
            qDebug() << "用户" << m_currentUsername << "缺少家庭成员，正在初始化";
            m_repo->initDefaultData(m_currentUserId);
        }

        saveLoginState();
        emit usernameChanged();
        emit userIdChanged();
        emit loginStatusChanged();
        emit loginSuccess();
        qDebug() << "用户登录成功:" << m_currentUsername << "ID:" << m_currentUserId;
        return true;
    } else {
        emit loginFailed(tr("用户名或密码错误"));
        return false;
    }
}

bool UserManager::registerUser(const QString &username, const QString &password)
{
    if (username.isEmpty() || password.isEmpty()) {
        qDebug() << "注册失败: 用户名或密码不能为空";
        return false;
    }
    if (username.length() < 3) {
        qDebug() << "注册失败: 用户名至少3个字符";
        return false;
    }
    if (password.length() < 3) {
        qDebug() << "注册失败: 密码至少3个字符";
        return false;
    }

    if (m_repo->userExists(username)) {
        qDebug() << "注册失败: 用户名已存在";
        return false;
    }

    int newUserId = m_repo->createUser(username, password);
    if (newUserId == -1) {
        qDebug() << "注册失败: 数据库错误";
        return false;
    }

    qDebug() << "用户注册成功:" << username << "ID:" << newUserId;
    m_repo->initDefaultData(newUserId);
    return true;
}

void UserManager::ensureAdminInitialized()
{
    // 检查 admin 是否存在，且是否有家庭成员
    QVariantMap admin = m_repo->getUser("admin", "admin");
    if (!admin.isEmpty()) {
        int adminId = admin["id"].toInt();
        if (!m_repo->isFamilyMembersExist(adminId)) {
            qDebug() << "Admin 用户缺少家庭成员，正在初始化";
            m_repo->initDefaultData(adminId);
        }
    }
}

void UserManager::logout()
{
    m_currentUsername.clear();
    m_currentUserId = -1;
    m_isLoggedIn = false;
    clearLoginState();
    emit usernameChanged();
    emit userIdChanged();
    emit loginStatusChanged();
    emit logoutSuccess();
    qDebug() << "用户已登出";
}

void UserManager::restoreLoginState()
{
    QSettings settings;
    bool loggedIn = settings.value("login/loggedIn", false).toBool();
    QString username = settings.value("login/username", "").toString();
    int userId = settings.value("login/userId", -1).toInt();

    if (loggedIn && !username.isEmpty() && userId != -1) {
        m_currentUsername = username;
        m_currentUserId = userId;
        m_isLoggedIn = true;

        if (!m_repo->isFamilyMembersExist(userId)) {
            qDebug() << "恢复登录状态的用户" << username << "缺少家庭成员，正在补充初始化";
            m_repo->initDefaultData(userId);
        }

        emit usernameChanged();
        emit userIdChanged();
        emit loginStatusChanged();
        qDebug() << "恢复登录状态，用户:" << m_currentUsername << "ID:" << m_currentUserId;
    }
}

void UserManager::saveLoginState()
{
    QSettings settings;
    settings.setValue("login/loggedIn", m_isLoggedIn);
    settings.setValue("login/username", m_currentUsername);
    settings.setValue("login/userId", m_currentUserId);
}

void UserManager::clearLoginState()
{
    QSettings settings;
    settings.remove("login/loggedIn");
    settings.remove("login/username");
    settings.remove("login/userId");
}
