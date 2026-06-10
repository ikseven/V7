#include "SettingsManager.h"
#include <QFile>
#include <QFileInfo>
#include <QDir>
#include <QStandardPaths>
#include <QDebug>
#include <QUrl>
#include <QCoreApplication>

SettingsManager::SettingsManager(ISettingsRepository *repo, QObject *parent)
    : QObject(parent)
    , m_repo(repo)
{
    m_language = m_repo->getSetting("language", "ru_RU");
    m_elderMode = m_repo->getSetting("elderMode", "false") == "true";
    m_notificationsEnabled = m_repo->getSetting("notifications/enabled", "true") == "true";
    reloadTranslator();
}

void SettingsManager::setElderMode(bool enabled)
{
    if (m_elderMode == enabled) return;
    m_elderMode = enabled;
    m_repo->setSetting("elderMode", enabled ? "true" : "false");
    emit elderModeChanged();
}

void SettingsManager::setLanguage(const QString &language)
{
    if (m_language != language) {
        m_language = language;
        m_repo->setSetting("language", m_language);
        reloadTranslator();
        emit languageChanged();
    }
}

void SettingsManager::setNotificationsEnabled(bool enabled)
{
    if (m_notificationsEnabled == enabled) return;
    m_notificationsEnabled = enabled;
    m_repo->setSetting("notifications/enabled", enabled ? "true" : "false");
    emit notificationsEnabledChanged();
}

void SettingsManager::reloadTranslator()
{
    if (m_translator) {
        QCoreApplication::removeTranslator(m_translator);
        delete m_translator;
        m_translator = nullptr;
    }
    m_translator = new QTranslator(this);
    QString translationFile = "MedMind_" + m_language;
    if (m_translator->load(translationFile, ":/i18n")) {
        QCoreApplication::installTranslator(m_translator);
        qDebug() << "Translation loaded:" << translationFile;
    } else {
        qDebug() << "Failed to load translation:" << translationFile;
        delete m_translator;
        m_translator = nullptr;
    }
}

bool SettingsManager::backupDatabase(const QString &targetUrl)
{
    // 与原实现完全相同，因为备份不涉及 Repository 接口
    // 这里保留原代码，省略（可复用你原来的实现）
    // 为了完整，我这里简单写一下，你可以保留你原来的逻辑
    QString targetPath = targetUrl;
    if (targetPath.startsWith("file:")) targetPath = QUrl(targetUrl).toLocalFile();
    if (targetPath.isEmpty()) {
        emit messageReceived(tr("无效的保存路径"), true);
        return false;
    }
    QString dbPath = getDatabasePath();
    if (dbPath.isEmpty() || !QFile::exists(dbPath)) {
        emit messageReceived(tr("数据库文件尚未初始化"), true);
        return false;
    }
    if (!targetPath.startsWith("content:")) {
        QFileInfo info(targetPath);
        QDir dir(info.absolutePath());
        if (!dir.exists() && !dir.mkpath(info.absolutePath())) {
            emit messageReceived(tr("无法创建目标目录"), true);
            return false;
        }
        if (QFile::exists(targetPath) && !QFile::remove(targetPath)) {
            emit messageReceived(tr("无法覆盖现有文件"), true);
            return false;
        }
    }
    if (QFile::copy(dbPath, targetPath)) {
        if (!targetPath.startsWith("content:"))
            QFile::setPermissions(targetPath, QFile::ReadOwner | QFile::WriteOwner);
        emit messageReceived(tr("数据备份成功"), false);
        return true;
    }
    emit messageReceived(tr("数据备份失败，请检查存储权限"), true);
    return false;
}

bool SettingsManager::restoreDatabase(const QString &sourceUrl)
{
    // 与原实现相同，省略细节
    QString sourcePath = sourceUrl;
    if (sourcePath.startsWith("file://")) sourcePath = QUrl(sourceUrl).toLocalFile();
    if (!QFile::exists(sourcePath)) {
        emit messageReceived(tr("备份文件不存在"), true);
        return false;
    }
    QString dbPath = getDatabasePath();
    if (QFile::exists(dbPath) && !QFile::remove(dbPath)) {
        emit messageReceived(tr("无法移除旧数据库文件"), true);
        return false;
    }
    if (QFile::copy(sourcePath, dbPath)) {
        emit messageReceived(tr("数据恢复成功，请重启应用"), false);
        return true;
    }
    emit messageReceived(tr("数据恢复失败"), true);
    return false;
}

QString SettingsManager::getDatabasePath() const
{
    QString dataPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    return dataPath + "/drugmanage.db";
}
