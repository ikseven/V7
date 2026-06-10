#include "DatabaseManager.h"
#include <QSqlError>
#include <QDir>
#include <QStandardPaths>
#include <QDebug>
#include <QSqlQuery>
#include <QVariantMap>
#include <QSqlRecord>

DatabaseManager& DatabaseManager::instance()
{
    static DatabaseManager instance;
    return instance;
}

DatabaseManager::DatabaseManager(QObject *parent)
    : QObject(parent)
    , m_connectionName("DrugManageConnection")
{
}

DatabaseManager::~DatabaseManager()
{
    if (m_database.isOpen()) {
        m_database.close();
    }
}

QSqlDatabase& DatabaseManager::database()
{
    return m_database;
}

bool DatabaseManager::isOpen() const
{
    return m_database.isOpen();
}

bool DatabaseManager::initDatabase()
{
    if (m_database.isOpen()) return true;

    QString dataPath = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir dir(dataPath);
    if (!dir.exists()) dir.mkpath(dataPath);

    QString dbPath = dataPath + "/drugmanage.db";
    m_database = QSqlDatabase::addDatabase("QSQLITE", m_connectionName);
    m_database.setDatabaseName(dbPath);
    if (!m_database.open()) {
        qDebug() << "无法打开数据库:" << m_database.lastError().text();
        return false;
    }
    qDebug() << "数据库已打开:" << dbPath;
    return createTables();
}

bool DatabaseManager::createTables()
{
    QSqlQuery query(m_database);

    // 1. 用户表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            avatar TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    )")) { qDebug() << "创建用户表失败"; return false; }

    // 2. 家庭成员表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS family_members (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            age INTEGER,
            gender TEXT,
            allergies TEXT,
            medical_history TEXT,
            relationship TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )
    )")) { qDebug() << "创建家庭成员表失败"; return false; }

    // 3. 药品主表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS medicines (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            barcode TEXT,
            name TEXT NOT NULL,
            symptoms TEXT,
            type TEXT,
            manufacturer TEXT,
            dosage_guidance TEXT,
            description TEXT,
            usage_instruction TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id)
        )
    )")) { qDebug() << "创建药品主表失败"; return false; }

    // 4. 库存表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS inventory (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            medicine_id INTEGER NOT NULL,
            expiry_date DATE,
            production_date DATE,
            quantity INTEGER DEFAULT 0,
            location TEXT,
            purchase_price REAL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id),
            FOREIGN KEY (medicine_id) REFERENCES medicines(id)
        )
    )")) { qDebug() << "创建库存表失败"; return false; }

    // 5. 用药计划表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS schedules (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            member_id INTEGER NOT NULL,
            inventory_id INTEGER,
            medicine_name TEXT,
            time TEXT NOT NULL,
            frequency TEXT,
            dosage TEXT,
            start_date DATE,
            end_date DATE,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
            FOREIGN KEY (inventory_id) REFERENCES inventory(id)
        )
    )")) { qDebug() << "创建用药计划表失败"; return false; }

    if (!migrateSchedulesNullableInventoryId()) {
        qDebug() << "schedules 表迁移失败";
        return false;
    }
    query.exec("ALTER TABLE schedules ADD COLUMN medicine_name TEXT");

    // 6. 用药记录表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS records (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            schedule_id INTEGER NOT NULL,
            take_time DATETIME DEFAULT CURRENT_TIMESTAMP,
            status TEXT,
            notes TEXT,
            FOREIGN KEY (schedule_id) REFERENCES schedules(id) ON DELETE CASCADE
        )
    )")) { qDebug() << "创建用药记录表失败"; return false; }

    // 7. 过期/清理记录表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS disposal (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            inventory_id INTEGER NOT NULL,
            dispose_time DATETIME DEFAULT CURRENT_TIMESTAMP,
            reason TEXT,
            FOREIGN KEY (inventory_id) REFERENCES inventory(id) ON DELETE CASCADE
        )
    )")) { qDebug() << "创建清理记录表失败"; return false; }

    // 8. 药品元数据表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS medicine_metadata (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            barcode TEXT UNIQUE NOT NULL,
            name TEXT NOT NULL,
            name_en TEXT,
            name_ru TEXT,
            symptoms TEXT,
            symptoms_en TEXT,
            symptoms_ru TEXT,
            description TEXT,
            description_en TEXT,
            description_ru TEXT,
            type TEXT,
            manufacturer TEXT,
            usage_instruction TEXT,
            usage_instruction_en TEXT,
            usage_instruction_ru TEXT
        )
    )")) { qDebug() << "创建药品元数据表失败"; return false; }
    // 初始化药品元数据（如果表为空）
    query.exec("SELECT COUNT(*) FROM medicine_metadata");
    if (query.next() && query.value(0).toInt() == 0) {
        qDebug() << "正在初始化药品元数据...";
        struct MetaData {
            QString barcode;
            QString name;
            QString nameEn;
            QString nameRu;
            QString symptoms;
            QString symptomsEn;
            QString symptomsRu;
            QString description;
            QString descriptionEn;
            QString descriptionRu;
            QString usageInstruction;
            QString usageInstructionEn;
            QString usageInstructionRu;
        };

        QVector<MetaData> metaTemplates = {
            {
                "100001",
                "对乙酰氨基酚", "Paracetamol", "Парацетамол",
                "发热、头痛、身体疼痛", "Fever, headache, body aches", "Лихорадка, головная боль, боли в теле",
                "解热镇痛药，用于退烧、止痛等症状", "Antipyretic analgesic for fever and pain relief", "Жаропонижающее обезболивающее средство",
                "口服。成人一次 0.3～0.6g，一日 3～4 次，每 4～6 小时重复用药一次。饭后服用。",
                "Oral. Adults: 0.3-0.6g per dose, 3-4 times daily, repeat every 4-6 hours. Take after meals.",
                "Прием внутрь. Взрослые: 0,3-0,6 г за раз, 3-4 раза в день. Принимать после еды."
            },
            {
                "100002",
                "布洛芬", "Ibuprofen", "Ибупрофен",
                "发热、头痛、关节痛、炎症", "Fever, headache, joint pain, inflammation", "Лихорадка, головная боль, боль в суставах, воспаление",
                "非甲类抗炎药，用于消炎、止痛、退烧", "NSAID for anti-inflammation, pain relief and fever reduction", "НПВС для уменьшения воспаления и боли",
                "口服。成人一次 0.2～0.4g，每 4～6 小时一次，一日最大量不超过 2.4g。饭后服用，避免胃部不适。",
                "Oral. Adults: 0.2-0.4g per dose, every 4-6 hours, max 2.4g/day. Take after meals to avoid stomach discomfort.",
                "Прием внутрь. Взрослые: 0,2-0,4 г, макс. 2,4 г/сутки. Принимать после еды."
            },
            {
                "100003",
                "复方氨酚烷胺片", "Compound Paracetamol and Amantadine", "Комплекс парацетамола и амантадина",
                "感冒引起的发热、头痛、鼻塞、咕嗽", "Cold-induced fever, headache, nasal congestion, cough", "Простуда: лихорадка, головная боль, насморк, кашель",
                "综合感冒药，用于缓解感冒的多种症状", "Compound cold medicine for multiple cold symptoms", "Комплексное противопростудное средство",
                "口服。成人一次 2 片，一日 2 次。饭后或饭中服用，避免空腹服药。服药期间应多饮水、多休息。",
                "Oral. Adults: 2 tablets, twice daily. Take with or after meals. Drink plenty of water and rest.",
                "Прием внутрь. Взрослые: 2 таблетки 2 раза в день. Принимать с едой."
            },
            {
                "100004",
                "连花清瘟胶囊", "Lianhua Qingwen Capsule", "Капсулы Лянхуа Цинвэн",
                "流感、新冠轻症、发热、咕嗽、咐痛", "Flu, mild COVID-19, fever, cough, sore throat", "Грипп, легкая COVID-19, лихорадка, кашель",
                "中成药，清热解毒，用于流感、新冠轻症等", "TCM formula for clearing heat and detoxification", "Китайская медицина, жаропонижающее",
                "口服。成人一次 4 粒，一日 3 次。饭后半小时服用，温开水送服。症状轻微者可适当减量。",
                "Oral. Adults: 4 capsules, 3 times daily. Take 30 minutes after meals with warm water.",
                "Прием внутрь. Взрослые: 4 капсулы 3 раза в день. Принимать через 30 мин после еды."
            },
            {
                "100005",
                "板蓝根颗粒", "Isatis Root Granules", "Гранулы вайды",
                "感冒、咐喉肿痛、发热", "Cold, sore throat, fever", "Простуда, боль в горле, лихорадка",
                "中成药，清热解毒，用于预防和缓解感冒症状", "TCM formula for cold prevention and symptom relief", "Китайская медицина для профилактики простуды",
                "开水冲服。成人一次 1～2 袋，一日 3～4 次。预防性服用可减半。孕妇慎用。",
                "Dissolve in hot water. Adults: 1-2 sachets, 3-4 times daily. For prevention, reduce dosage. Caution in pregnancy.",
                "Растворить в горячей воде. Взрослые: 1-2 пакета 3-4 раза в день."
            }
        };

        for (const auto &meta : metaTemplates) {
            query.prepare(R"(
                INSERT INTO medicine_metadata (
                    barcode, name, name_en, name_ru,
                    symptoms, symptoms_en, symptoms_ru,
                    description, description_en, description_ru,
                    usage_instruction, usage_instruction_en, usage_instruction_ru
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            )");
            query.addBindValue(meta.barcode);
            query.addBindValue(meta.name);
            query.addBindValue(meta.nameEn);
            query.addBindValue(meta.nameRu);
            query.addBindValue(meta.symptoms);
            query.addBindValue(meta.symptomsEn);
            query.addBindValue(meta.symptomsRu);
            query.addBindValue(meta.description);
            query.addBindValue(meta.descriptionEn);
            query.addBindValue(meta.descriptionRu);
            query.addBindValue(meta.usageInstruction);
            query.addBindValue(meta.usageInstructionEn);
            query.addBindValue(meta.usageInstructionRu);
            if (!query.exec()) {
                qDebug() << "插入元数据失败:" << query.lastError().text();
            }
        }
    }
    // 9. 设置表
    if (!query.exec(R"(
        CREATE TABLE IF NOT EXISTS settings (
            key TEXT PRIMARY KEY,
            value TEXT
        )
    )")) { qDebug() << "创建配置表失败"; return false; }

    // 默认用户
    query.exec("SELECT id FROM users WHERE username = 'admin'");
    if (!query.next()) {
        query.prepare("INSERT INTO users (username, password) VALUES (?, ?)");
        query.addBindValue("admin");
        query.addBindValue("admin");
        query.exec();
    }

    // ========== 为所有需要软删除的表添加 deleted 列 ==========
    auto ensureColumn = [&](const QString &table) {
        QSqlQuery check(m_database);
        check.exec(QString("PRAGMA table_info(%1)").arg(table));
        bool hasDeleted = false;
        while (check.next()) {
            if (check.value(1).toString() == "deleted") {
                hasDeleted = true;
                break;
            }
        }
        if (!hasDeleted) {
            if (!query.exec(QString("ALTER TABLE %1 ADD COLUMN deleted INTEGER DEFAULT 0").arg(table))) {
                qWarning() << "为表" << table << "添加 deleted 列失败:" << query.lastError().text();
            } else {
                qDebug() << "已为表" << table << "添加 deleted 列";
            }
        }
    };
    ensureColumn("medicines");
    ensureColumn("inventory");
    ensureColumn("schedules");
    // ========================================================

    return true;
}

bool DatabaseManager::migrateSchedulesNullableInventoryId()
{
    QSqlQuery pragma(m_database);
    if (!pragma.exec(QStringLiteral("PRAGMA table_info(schedules)"))) {
        qDebug() << "PRAGMA table_info(schedules) 失败:" << pragma.lastError().text();
        return false;
    }

    bool needMigrate = false;
    while (pragma.next()) {
        if (pragma.value(1).toString() == QLatin1String("inventory_id")) {
            needMigrate = (pragma.value(3).toInt() != 0);
            break;
        }
    }

    if (!needMigrate) return true;

    if (!m_database.transaction()) return false;
    auto rollback = [this]() { m_database.rollback(); };

    QSqlQuery q(m_database);
    const QString createMigr = QStringLiteral(R"(
        CREATE TABLE schedules_migr (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            member_id INTEGER NOT NULL,
            inventory_id INTEGER,
            medicine_name TEXT,
            time TEXT NOT NULL,
            frequency TEXT,
            dosage TEXT,
            start_date DATE,
            end_date DATE,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE,
            FOREIGN KEY (inventory_id) REFERENCES inventory(id)
        )
    )");

    if (!q.exec(createMigr)) { rollback(); return false; }
    if (!q.exec(QStringLiteral(
            "INSERT INTO schedules_migr "
            "(id, member_id, inventory_id, medicine_name, time, frequency, dosage, start_date, end_date, created_at) "
            "SELECT id, member_id, inventory_id, medicine_name, time, frequency, dosage, start_date, end_date, created_at "
            "FROM schedules"))) { rollback(); return false; }
    if (!q.exec(QStringLiteral("DROP TABLE schedules"))) { rollback(); return false; }
    if (!q.exec(QStringLiteral("ALTER TABLE schedules_migr RENAME TO schedules"))) { rollback(); return false; }
    if (!m_database.commit()) { rollback(); return false; }
    return true;
}

QString DatabaseManager::getSetting(const QString &key, const QString &defaultValue) const
{
    QSqlQuery query(m_database);
    query.prepare("SELECT value FROM settings WHERE key = ?");
    query.addBindValue(key);
    if (query.exec() && query.next()) return query.value(0).toString();
    return defaultValue;
}

bool DatabaseManager::setSetting(const QString &key, const QString &value)
{
    QSqlQuery query(m_database);
    query.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)");
    query.addBindValue(key);
    query.addBindValue(value);
    return query.exec();
}

// ========== 回收站接口实现 ==========
bool DatabaseManager::softDelete(const QString &tableName, int id)
{
    QSqlQuery query(m_database);
    query.prepare(QString("UPDATE %1 SET deleted = 1 WHERE id = ?").arg(tableName));
    query.addBindValue(id);
    return query.exec();
}

QVariantList DatabaseManager::getDeletedItems(const QString &tableName) const
{
    QVariantList items;
    QSqlQuery query(m_database);
    query.prepare(QString("SELECT * FROM %1 WHERE deleted = 1 ORDER BY id DESC").arg(tableName));
    if (!query.exec()) return items;
    while (query.next()) {
        QVariantMap item;
        int colCount = query.record().count();
        for (int i = 0; i < colCount; ++i)
            item[query.record().fieldName(i)] = query.value(i);
        items.append(item);
    }
    return items;
}

bool DatabaseManager::restoreItem(const QString &tableName, int id)
{
    QSqlQuery query(m_database);
    query.prepare(QString("UPDATE %1 SET deleted = 0 WHERE id = ?").arg(tableName));
    query.addBindValue(id);
    return query.exec();
}

bool DatabaseManager::permanentDelete(const QString &tableName, int id)
{
    QSqlQuery query(m_database);
    query.prepare(QString("DELETE FROM %1 WHERE id = ?").arg(tableName));
    query.addBindValue(id);
    return query.exec();
}
