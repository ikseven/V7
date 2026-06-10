#pragma once

#include <QObject>
#include <QSqlDatabase>
//#include <QSqlQuery>
#include <QString>

class DatabaseManager : public QObject
{
    Q_OBJECT

public:
    static DatabaseManager& instance();

    // 初始化数据库
    Q_INVOKABLE bool initDatabase();

    // 获取数据库连接
    QSqlDatabase& database();

    // 检查数据库是否打开
    Q_INVOKABLE bool isOpen() const;

    // 获取/设置系统配置
    Q_INVOKABLE QString getSetting(const QString &key, const QString &defaultValue = "") const;
    Q_INVOKABLE bool setSetting(const QString &key, const QString &value);

    // 回收站接口
    Q_INVOKABLE bool softDelete(const QString &tableName, int id);
    Q_INVOKABLE QVariantList getDeletedItems(const QString &tableName) const;
    Q_INVOKABLE bool restoreItem(const QString &tableName, int id);
    Q_INVOKABLE bool permanentDelete(const QString &tableName, int id);

private:
    explicit DatabaseManager(QObject *parent = nullptr);
    ~DatabaseManager();
    DatabaseManager(const DatabaseManager&) = delete;
    DatabaseManager& operator=(const DatabaseManager&) = delete;

    bool createTables();
    /// 将 schedules.inventory_id 改为可空，以便删除库存后保留用药计划（首页显示为「请先添加药品」）
    bool migrateSchedulesNullableInventoryId();

    QSqlDatabase m_database;
    QString m_connectionName;
};
