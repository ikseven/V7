#ifndef SETTINGSMANAGER_H
#define SETTINGSMANAGER_H

#include <QObject>
#include <QString>
#include <QTranslator>
#include "src/AllRepositories.h"

class SettingsManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)
    Q_PROPERTY(bool notificationsEnabled READ notificationsEnabled WRITE setNotificationsEnabled NOTIFY notificationsEnabledChanged)
    Q_PROPERTY(bool elderMode READ elderMode WRITE setElderMode NOTIFY elderModeChanged)

public:
    explicit SettingsManager(ISettingsRepository *repo, QObject *parent = nullptr);

    bool elderMode() const { return m_elderMode; }
    void setElderMode(bool enabled);

    QString language() const { return m_language; }
    void setLanguage(const QString &language);

    bool notificationsEnabled() const { return m_notificationsEnabled; }
    void setNotificationsEnabled(bool enabled);

    void reloadTranslator();

    Q_INVOKABLE bool backupDatabase(const QString &targetPath);
    Q_INVOKABLE bool restoreDatabase(const QString &sourcePath);
    Q_INVOKABLE QString getDatabasePath() const;

signals:
    void languageChanged();
    void notificationsEnabledChanged();
    void messageReceived(const QString &message, bool isError);
    void elderModeChanged();

private:
    ISettingsRepository *m_repo;
    QString m_language;
    bool m_notificationsEnabled = true;
    QTranslator *m_translator = nullptr;
    bool m_elderMode = false;
};

#endif // SETTINGSMANAGER_H
