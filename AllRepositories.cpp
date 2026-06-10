#include "AllRepositories.h"
#include "DatabaseManager.h"          // 请确保路径正确
#include <QSqlQuery>
#include <QSqlError>
#include <QDebug>
#include <QDate>
#include <QRegularExpression>
#include <QObject>

// ================== SqliteMedicineRepository 实现 ==================
int SqliteMedicineRepository::getOrCreateMedicineId(int userId,
                                                    const QString &barcode,
                                                    const QString &name,
                                                    const QString &symptoms,
                                                    const QString &usageInstruction,
                                                    QString &outError)
{
    outError.clear();
    auto &db = DatabaseManager::instance();
    QSqlDatabase database = db.database();

    if (userId <= 0) {
        outError = QObject::tr("无效的用户ID");
        return -1;
    }

    if (!barcode.isEmpty()) {
        QSqlQuery query(database);
        query.prepare("SELECT id FROM medicines WHERE user_id = ? AND barcode = ? AND deleted = 0");
        query.addBindValue(userId);
        query.addBindValue(barcode);
        if (query.exec() && query.next()) {
            int mid = query.value(0).toInt();
            QSqlQuery upd(database);
            upd.prepare("UPDATE medicines SET symptoms = ?, usage_instruction = ? WHERE id = ? AND user_id = ?");
            upd.addBindValue(symptoms);
            upd.addBindValue(usageInstruction);
            upd.addBindValue(mid);
            upd.addBindValue(userId);
            upd.exec();
            return mid;
        }
    }

    QSqlQuery insert(database);
    if (barcode.isEmpty()) {
        insert.prepare("INSERT INTO medicines (user_id, name, symptoms, usage_instruction, deleted) VALUES (?, ?, ?, ?, 0)");
        insert.addBindValue(userId);
        insert.addBindValue(name);
        insert.addBindValue(symptoms);
        insert.addBindValue(usageInstruction);
    } else {
        insert.prepare("INSERT INTO medicines (user_id, barcode, name, symptoms, usage_instruction, deleted) VALUES (?, ?, ?, ?, ?, 0)");
        insert.addBindValue(userId);
        insert.addBindValue(barcode);
        insert.addBindValue(name);
        insert.addBindValue(symptoms);
        insert.addBindValue(usageInstruction);
    }
    if (!insert.exec()) {
        outError = insert.lastError().text();
        return -1;
    }
    return insert.lastInsertId().toInt();
}

int SqliteMedicineRepository::addInventory(int userId,
                                           const QString &barcode,
                                           const QString &name,
                                           const QString &symptoms,
                                           const QString &usageInstruction,
                                           const QDate &expiryDate,
                                           int quantity,
                                           const QString &nameEn,
                                           const QString &nameRu,
                                           const QString &symptomsEn,
                                           const QString &symptomsRu,
                                           const QString &usageInstructionEn,
                                           const QString &usageInstructionRu,
                                           QString &outError)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) {
        outError = QObject::tr("数据库未打开");
        return -1;
    }

    if (!expiryDate.isValid()) {
        outError = QObject::tr("无效的过期日期格式");
        return -1;
    }

    QSqlDatabase database = db.database();
    database.transaction();

    int medicineId = getOrCreateMedicineId(userId, barcode, name, symptoms, usageInstruction, outError);
    if (medicineId == -1) {
        database.rollback();
        return -1;
    }

    if (!barcode.isEmpty() && (!nameEn.isEmpty() || !nameRu.isEmpty())) {
        QSqlQuery metaQuery(database);
        metaQuery.prepare("SELECT id FROM medicine_metadata WHERE barcode = ?");
        metaQuery.addBindValue(barcode);
        if (metaQuery.exec() && metaQuery.next()) {
            metaQuery.prepare(R"(
                UPDATE medicine_metadata
                SET name = ?, name_en = ?, name_ru = ?,
                    symptoms = ?, symptoms_en = ?, symptoms_ru = ?,
                    usage_instruction = ?, usage_instruction_en = ?, usage_instruction_ru = ?
                WHERE barcode = ?
            )");
            metaQuery.addBindValue(name);
            metaQuery.addBindValue(nameEn);
            metaQuery.addBindValue(nameRu);
            metaQuery.addBindValue(symptoms);
            metaQuery.addBindValue(symptomsEn);
            metaQuery.addBindValue(symptomsRu);
            metaQuery.addBindValue(usageInstruction);
            metaQuery.addBindValue(usageInstructionEn);
            metaQuery.addBindValue(usageInstructionRu);
            metaQuery.addBindValue(barcode);
            metaQuery.exec();
        } else {
            metaQuery.prepare(R"(
                INSERT INTO medicine_metadata
                (barcode, name, name_en, name_ru, symptoms, symptoms_en, symptoms_ru,
                 usage_instruction, usage_instruction_en, usage_instruction_ru)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            )");
            metaQuery.addBindValue(barcode);
            metaQuery.addBindValue(name);
            metaQuery.addBindValue(nameEn);
            metaQuery.addBindValue(nameRu);
            metaQuery.addBindValue(symptoms);
            metaQuery.addBindValue(symptomsEn);
            metaQuery.addBindValue(symptomsRu);
            metaQuery.addBindValue(usageInstruction);
            metaQuery.addBindValue(usageInstructionEn);
            metaQuery.addBindValue(usageInstructionRu);
            metaQuery.exec();
        }
    }

    QSqlQuery query(database);
    query.prepare(R"(
        INSERT INTO inventory (user_id, medicine_id, expiry_date, quantity, deleted)
        VALUES (?, ?, ?, ?, 0)
    )");
    query.addBindValue(userId);
    query.addBindValue(medicineId);
    query.addBindValue(expiryDate.toString("yyyy-MM-dd"));
    query.addBindValue(quantity);
    if (!query.exec()) {
        database.rollback();
        outError = QObject::tr("插入库存失败: ") + query.lastError().text();
        return -1;
    }
    int inventoryId = query.lastInsertId().toInt();

    relinkOrphanSchedulesAfterInsert(userId, inventoryId, medicineId);

    database.commit();
    return inventoryId;
}

bool SqliteMedicineRepository::updateInventory(int userId,
                                               int inventoryId,
                                               const QString &barcode,
                                               const QString &name,
                                               const QString &symptoms,
                                               const QString &usageInstruction,
                                               const QDate &expiryDate,
                                               int quantity,
                                               const QString &nameEn,
                                               const QString &nameRu,
                                               const QString &symptomsEn,
                                               const QString &symptomsRu,
                                               const QString &usageInstructionEn,
                                               const QString &usageInstructionRu)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlDatabase database = db.database();
    database.transaction();

    QSqlQuery query(database);
    query.prepare("SELECT medicine_id FROM inventory WHERE id = ? AND user_id = ? AND deleted = 0");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (!query.exec() || !query.next()) {
        database.rollback();
        return false;
    }
    int medicineId = query.value(0).toInt();

    QSqlQuery updateMedicine(database);
    if (barcode.isEmpty()) {
        updateMedicine.prepare("UPDATE medicines SET name = ?, symptoms = ?, usage_instruction = ? WHERE id = ? AND user_id = ?");
        updateMedicine.addBindValue(name);
        updateMedicine.addBindValue(symptoms);
        updateMedicine.addBindValue(usageInstruction);
        updateMedicine.addBindValue(medicineId);
        updateMedicine.addBindValue(userId);
    } else {
        updateMedicine.prepare("UPDATE medicines SET barcode = ?, name = ?, symptoms = ?, usage_instruction = ? WHERE id = ? AND user_id = ?");
        updateMedicine.addBindValue(barcode);
        updateMedicine.addBindValue(name);
        updateMedicine.addBindValue(symptoms);
        updateMedicine.addBindValue(usageInstruction);
        updateMedicine.addBindValue(medicineId);
        updateMedicine.addBindValue(userId);
    }
    if (!updateMedicine.exec()) {
        database.rollback();
        return false;
    }

    if (!barcode.isEmpty() && (!nameEn.isEmpty() || !nameRu.isEmpty())) {
        QSqlQuery metaQuery(database);
        metaQuery.prepare("SELECT id FROM medicine_metadata WHERE barcode = ?");
        metaQuery.addBindValue(barcode);
        if (metaQuery.exec() && metaQuery.next()) {
            metaQuery.prepare(R"(
                UPDATE medicine_metadata
                SET name = ?, name_en = ?, name_ru = ?,
                    symptoms = ?, symptoms_en = ?, symptoms_ru = ?,
                    usage_instruction = ?, usage_instruction_en = ?, usage_instruction_ru = ?
                WHERE barcode = ?
            )");
            metaQuery.addBindValue(name);
            metaQuery.addBindValue(nameEn);
            metaQuery.addBindValue(nameRu);
            metaQuery.addBindValue(symptoms);
            metaQuery.addBindValue(symptomsEn);
            metaQuery.addBindValue(symptomsRu);
            metaQuery.addBindValue(usageInstruction);
            metaQuery.addBindValue(usageInstructionEn);
            metaQuery.addBindValue(usageInstructionRu);
            metaQuery.addBindValue(barcode);
            metaQuery.exec();
        }
    }

    QSqlQuery updateInventory(database);
    updateInventory.prepare("UPDATE inventory SET expiry_date = ?, quantity = ? WHERE id = ? AND user_id = ? AND deleted = 0");
    updateInventory.addBindValue(expiryDate.toString("yyyy-MM-dd"));
    updateInventory.addBindValue(quantity);
    updateInventory.addBindValue(inventoryId);
    updateInventory.addBindValue(userId);
    if (!updateInventory.exec()) {
        database.rollback();
        return false;
    }

    database.commit();
    return true;
}

bool SqliteMedicineRepository::softDeleteInventory(int inventoryId, int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlDatabase database = db.database();
    database.transaction();

    QSqlQuery query(database);
    query.prepare("SELECT medicine_id FROM inventory WHERE id = ? AND user_id = ? AND deleted = 0");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (!query.exec() || !query.next()) {
        database.rollback();
        return false;
    }
    int medicineId = query.value(0).toInt();

    QSqlQuery detach(database);
    detach.prepare("UPDATE schedules SET inventory_id = NULL WHERE inventory_id = ?");
    detach.addBindValue(inventoryId);
    detach.exec();

    if (!db.softDelete("inventory", inventoryId)) {
        database.rollback();
        return false;
    }

    QSqlQuery check(database);
    check.prepare("SELECT COUNT(*) FROM inventory WHERE medicine_id = ? AND user_id = ? AND deleted = 0");
    check.addBindValue(medicineId);
    check.addBindValue(userId);
    if (check.exec() && check.next() && check.value(0).toInt() == 0) {
        if (!db.softDelete("medicines", medicineId)) {
            database.rollback();
            return false;
        }
    }

    database.commit();
    return true;
}

bool SqliteMedicineRepository::restoreInventory(int inventoryId, int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlDatabase database = db.database();
    database.transaction();

    QSqlQuery query(database);
    query.prepare("SELECT medicine_id FROM inventory WHERE id = ? AND user_id = ? AND deleted = 1");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (!query.exec() || !query.next()) {
        database.rollback();
        return false;
    }
    int medicineId = query.value(0).toInt();

    if (!db.restoreItem("inventory", inventoryId)) {
        database.rollback();
        return false;
    }

    QSqlQuery check(database);
    check.prepare("SELECT deleted FROM medicines WHERE id = ? AND user_id = ?");
    check.addBindValue(medicineId);
    check.addBindValue(userId);
    if (check.exec() && check.next() && check.value(0).toInt() == 1) {
        if (!db.restoreItem("medicines", medicineId)) {
            database.rollback();
            return false;
        }
    }

    relinkOrphanSchedulesAfterInsert(userId, inventoryId, medicineId);

    database.commit();
    return true;
}

bool SqliteMedicineRepository::permanentDeleteInventory(int inventoryId, int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlDatabase database = db.database();
    database.transaction();

    QSqlQuery query(database);
    query.prepare("SELECT medicine_id FROM inventory WHERE id = ? AND user_id = ? AND deleted = 1");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (!query.exec() || !query.next()) {
        database.rollback();
        return false;
    }
    int medicineId = query.value(0).toInt();

    if (!db.permanentDelete("inventory", inventoryId)) {
        database.rollback();
        return false;
    }

    QSqlQuery check(database);
    check.prepare("SELECT COUNT(*) FROM inventory WHERE medicine_id = ? AND user_id = ?");
    check.addBindValue(medicineId);
    check.addBindValue(userId);
    if (check.exec() && check.next() && check.value(0).toInt() == 0) {
        if (!db.permanentDelete("medicines", medicineId)) {
            database.rollback();
            return false;
        }
    }

    database.commit();
    return true;
}

QVariantList SqliteMedicineRepository::getDeletedInventories(int userId, const QString &languageCode)
{
    QVariantList result;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return result;

    QString nameField = "m.name";
    if (languageCode.startsWith("en"))
        nameField = "COALESCE(md.name_en, m.name)";
    else if (languageCode.startsWith("ru"))
        nameField = "COALESCE(md.name_ru, m.name)";

    QString symptomsField = "m.symptoms";
    if (languageCode.startsWith("en"))
        symptomsField = "COALESCE(md.symptoms_en, m.symptoms)";
    else if (languageCode.startsWith("ru"))
        symptomsField = "COALESCE(md.symptoms_ru, m.symptoms)";

    QSqlQuery query(db.database());
    QString sql = QString(R"(
        SELECT i.id as inventory_id, m.id as medicine_id,
               %1 as name,
               m.barcode,
               %2 as symptoms,
               i.expiry_date, i.quantity
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE i.user_id = ? AND i.deleted = 1
        ORDER BY i.id DESC
    )").arg(nameField, symptomsField);
    query.prepare(sql);
    query.addBindValue(userId);

    if (query.exec()) {
        while (query.next()) {
            QVariantMap item;
            item["inventoryId"] = query.value("inventory_id").toInt();
            item["medicineId"] = query.value("medicine_id").toInt();
            item["name"] = query.value("name").toString();
            item["barcode"] = query.value("barcode").toString();
            item["symptoms"] = query.value("symptoms").toString();
            item["expiryDate"] = query.value("expiry_date").toString();
            item["quantity"] = query.value("quantity").toInt();
            result.append(item);
        }
    }
    return result;
}

QVariantList SqliteMedicineRepository::searchMedicines(int userId,
                                                       const QString &keyword,
                                                       int lowStockThreshold,
                                                       const QString &languageCode)
{
    QVariantList result;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return result;

    Q_UNUSED(languageCode)

    QSqlDatabase database = db.database();
    QSqlQuery query(database);

    if (keyword.isEmpty()) {
        query.prepare(R"(
            SELECT
                i.id as inventory_id,
                m.barcode,
                m.name,
                m.symptoms,
                i.expiry_date,
                i.quantity
            FROM inventory i
            JOIN medicines m ON i.medicine_id = m.id
            WHERE i.user_id = ? AND i.deleted = 0 AND m.deleted = 0
            ORDER BY i.expiry_date ASC
        )");
        query.addBindValue(userId);
    } else {
        QString pattern = "%" + keyword + "%";
        query.prepare(R"(
            SELECT
                i.id as inventory_id,
                m.barcode,
                m.name,
                m.symptoms,
                i.expiry_date,
                i.quantity
            FROM inventory i
            JOIN medicines m ON i.medicine_id = m.id
            LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
            WHERE i.user_id = ? AND i.deleted = 0 AND m.deleted = 0 AND (
                m.name LIKE ? OR
                m.barcode LIKE ? OR
                m.symptoms LIKE ? OR
                md.symptoms_en LIKE ? OR
                md.symptoms_ru LIKE ?
            )
            ORDER BY i.expiry_date ASC
        )");
        query.addBindValue(userId);
        query.addBindValue(pattern);
        query.addBindValue(pattern);
        query.addBindValue(pattern);
        query.addBindValue(pattern);
        query.addBindValue(pattern);
    }

    if (!query.exec()) {
        qWarning() << "searchMedicines failed:" << query.lastError().text();
        return result;
    }

    QDate today = QDate::currentDate();
    while (query.next()) {
        QVariantMap medicine;
        medicine["id"] = query.value("inventory_id").toInt();
        QString barcode = query.value("barcode").toString();
        medicine["barcode"] = barcode;
        medicine["name"] = query.value("name").toString();
        medicine["symptoms"] = query.value("symptoms").toString();

        QDate expiryDate = QDate::fromString(query.value("expiry_date").toString(), "yyyy-MM-dd");
        medicine["expiryDate"] = expiryDate.toString("yyyy-MM-dd");
        int quantity = query.value("quantity").toInt();
        medicine["quantity"] = quantity;
        medicine["daysUntilExpiry"] = today.daysTo(expiryDate);
        medicine["isLowStock"] = quantity <= lowStockThreshold;

        result.append(medicine);
    }
    return result;
}

QVariantMap SqliteMedicineRepository::getMedicineDetails(int inventoryId, int userId)
{
    QVariantMap details;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return details;

    QSqlQuery query(db.database());
    query.prepare(R"(
        SELECT m.barcode, m.name, m.symptoms, m.usage_instruction, i.expiry_date, i.quantity
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        WHERE i.id = ? AND i.user_id = ? AND i.deleted = 0 AND m.deleted = 0
    )");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (query.exec() && query.next()) {
        details["barcode"] = query.value("barcode").toString();
        details["name"] = query.value("name").toString();
        details["symptoms"] = query.value("symptoms").toString();
        details["usageInstruction"] = query.value("usage_instruction").toString();
        details["expiryDate"] = query.value("expiry_date").toString();
        details["quantity"] = query.value("quantity").toInt();
    }
    return details;
}

int SqliteMedicineRepository::checkBarcodeExists(int userId, const QString &barcode)
{
    if (barcode.isEmpty()) return -1;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return -1;

    QSqlQuery query(db.database());
    query.prepare("SELECT i.id FROM inventory i JOIN medicines m ON i.medicine_id = m.id WHERE i.user_id = ? AND i.deleted = 0 AND m.deleted = 0 AND m.barcode = ? LIMIT 1");
    query.addBindValue(userId);
    query.addBindValue(barcode);
    if (query.exec() && query.next()) return query.value(0).toInt();
    return -1;
}

bool SqliteMedicineRepository::consumeMedicine(int inventoryId, int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlQuery query(db.database());
    query.prepare("SELECT quantity, expiry_date FROM inventory WHERE id = ? AND user_id = ? AND deleted = 0");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (!query.exec() || !query.next()) return false;

    int stock = query.value(0).toInt();
    QString expiryStr = query.value(1).toString();
    QDate expiry = QDate::fromString(expiryStr, "yyyy-MM-dd");
    if (stock <= 0) return false;
    if (!expiryStr.isEmpty() && expiry < QDate::currentDate()) return false;

    QSqlQuery update(db.database());
    update.prepare("UPDATE inventory SET quantity = quantity - 1 WHERE id = ? AND user_id = ? AND deleted = 0");
    update.addBindValue(inventoryId);
    update.addBindValue(userId);
    return update.exec();
}

QVariantMap SqliteMedicineRepository::getMedicineTemplateInfo(int userId,
                                                              const QString &barcode,
                                                              const QString &languageCode)
{
    QVariantMap result;
    if (barcode.isEmpty()) return result;
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    QString langCode = languageCode.left(2);
    query.prepare(R"(
        SELECT name, name_en, name_ru, symptoms, symptoms_en, symptoms_ru,
               description, description_en, description_ru,
               usage_instruction, usage_instruction_en, usage_instruction_ru
        FROM medicine_metadata WHERE barcode = ? LIMIT 1
    )");
    query.addBindValue(barcode);
    if (query.exec() && query.next()) {
        if (langCode == "en") {
            result["name"] = query.value("name_en").toString().isEmpty() ? query.value("name").toString() : query.value("name_en").toString();
            result["symptoms"] = query.value("symptoms_en").toString().isEmpty() ? query.value("symptoms").toString() : query.value("symptoms_en").toString();
            result["description"] = query.value("description_en").toString().isEmpty() ? query.value("description").toString() : query.value("description_en").toString();
            result["usageInstruction"] = query.value("usage_instruction_en").toString().isEmpty() ? query.value("usage_instruction").toString() : query.value("usage_instruction_en").toString();
        } else if (langCode == "ru") {
            result["name"] = query.value("name_ru").toString().isEmpty() ? query.value("name").toString() : query.value("name_ru").toString();
            result["symptoms"] = query.value("symptoms_ru").toString().isEmpty() ? query.value("symptoms").toString() : query.value("symptoms_ru").toString();
            result["description"] = query.value("description_ru").toString().isEmpty() ? query.value("description").toString() : query.value("description_ru").toString();
            result["usageInstruction"] = query.value("usage_instruction_ru").toString().isEmpty() ? query.value("usage_instruction").toString() : query.value("usage_instruction_ru").toString();
        } else {
            result["name"] = query.value("name").toString();
            result["symptoms"] = query.value("symptoms").toString();
            result["description"] = query.value("description").toString();
            result["usageInstruction"] = query.value("usage_instruction").toString();
        }
        return result;
    }
    query.prepare("SELECT name, symptoms, description FROM medicines WHERE user_id = ? AND barcode = ? ORDER BY created_at DESC LIMIT 1");
    query.addBindValue(userId);
    query.addBindValue(barcode);
    if (query.exec() && query.next()) {
        result["name"] = query.value("name").toString();
        result["symptoms"] = query.value("symptoms").toString();
        result["description"] = query.value("description").toString();
    }
    return result;
}

QVariantMap SqliteMedicineRepository::getMedicineAllLanguages(const QString &barcode)
{
    QVariantMap result;
    if (barcode.isEmpty()) return result;
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    query.prepare(R"(
        SELECT name, name_en, name_ru, symptoms, symptoms_en, symptoms_ru,
               description, description_en, description_ru,
               usage_instruction, usage_instruction_en, usage_instruction_ru
        FROM medicine_metadata WHERE barcode = ? LIMIT 1
    )");
    query.addBindValue(barcode);
    if (query.exec() && query.next()) {
        result["name"] = query.value("name").toString();
        result["nameEn"] = query.value("name_en").toString();
        result["nameRu"] = query.value("name_ru").toString();
        result["symptoms"] = query.value("symptoms").toString();
        result["symptomsEn"] = query.value("symptoms_en").toString();
        result["symptomsRu"] = query.value("symptoms_ru").toString();
        result["description"] = query.value("description").toString();
        result["descriptionEn"] = query.value("description_en").toString();
        result["descriptionRu"] = query.value("description_ru").toString();
        result["usageInstruction"] = query.value("usage_instruction").toString();
        result["usageInstructionEn"] = query.value("usage_instruction_en").toString();
        result["usageInstructionRu"] = query.value("usage_instruction_ru").toString();
    }
    return result;
}

int SqliteMedicineRepository::getMedicineIdFromInventory(int inventoryId, int userId) const
{
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare("SELECT medicine_id FROM inventory WHERE id = ? AND user_id = ?");
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (query.exec() && query.next()) return query.value(0).toInt();
    return -1;
}

bool SqliteMedicineRepository::isMedicineDeleted(int medicineId, int userId) const
{
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare("SELECT deleted FROM medicines WHERE id = ? AND user_id = ?");
    query.addBindValue(medicineId);
    query.addBindValue(userId);
    if (query.exec() && query.next()) return query.value(0).toInt() == 1;
    return true;
}

void SqliteMedicineRepository::relinkOrphanSchedulesAfterInsert(int userId, int inventoryId, int medicineId)
{
    if (userId < 0 || inventoryId <= 0 || medicineId <= 0) return;

    QSqlDatabase database = DatabaseManager::instance().database();
    QSqlQuery q(database);
    q.prepare(R"(
        UPDATE schedules
        SET inventory_id = ?
        WHERE inventory_id IS NULL
        AND member_id IN (SELECT id FROM family_members WHERE user_id = ?)
        AND TRIM(COALESCE(medicine_name, '')) = (
            SELECT TRIM(COALESCE(name, '')) FROM medicines WHERE id = ? AND user_id = ?
        )
    )");
    q.addBindValue(inventoryId);
    q.addBindValue(userId);
    q.addBindValue(medicineId);
    q.addBindValue(userId);
    if (!q.exec()) {
        qWarning() << "重新关联用药计划失败:" << q.lastError().text();
    } else {
        int affected = q.numRowsAffected();
        if (affected > 0) qDebug() << "已重新关联" << affected << "条用药计划到新库存:" << inventoryId;
    }
}

// ================== SqliteReminderRepository 实现 ==================
int SqliteReminderRepository::addSchedule(int memberId, int inventoryId,
                                          const QString &medicineName,
                                          const QString &time,
                                          const QString &frequency,
                                          const QString &dosage,
                                          const QString &startDate,
                                          const QString &endDate)
{
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    query.prepare(R"(
        INSERT INTO schedules (member_id, inventory_id, medicine_name, time, frequency, dosage, start_date, end_date)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    )");
    query.addBindValue(memberId);
    query.addBindValue(inventoryId);
    query.addBindValue(medicineName);
    query.addBindValue(time);
    query.addBindValue(frequency);
    query.addBindValue(dosage);
    query.addBindValue(startDate);
    if (endDate.isEmpty()) query.addBindValue(QVariant());
    else query.addBindValue(endDate);

    if (!query.exec()) {
        qWarning() << "addSchedule failed:" << query.lastError().text();
        return -1;
    }
    return query.lastInsertId().toInt();
}

bool SqliteReminderRepository::updateSchedule(int scheduleId, int memberId, int inventoryId,
                                              const QString &medicineName,
                                              const QString &time,
                                              const QString &frequency,
                                              const QString &dosage,
                                              const QString &startDate,
                                              const QString &endDate)
{
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    query.prepare(R"(
        UPDATE schedules SET member_id = ?, inventory_id = ?, medicine_name = ?, time = ?,
        frequency = ?, dosage = ?, start_date = ?, end_date = ?
        WHERE id = ?
    )");
    query.addBindValue(memberId);
    query.addBindValue(inventoryId);
    query.addBindValue(medicineName);
    query.addBindValue(time);
    query.addBindValue(frequency);
    query.addBindValue(dosage);
    query.addBindValue(startDate);
    if (endDate.isEmpty()) query.addBindValue(QVariant());
    else query.addBindValue(endDate);
    query.addBindValue(scheduleId);

    if (!query.exec()) {
        qWarning() << "updateSchedule failed:" << query.lastError().text();
        return false;
    }
    return true;
}

bool SqliteReminderRepository::softDeleteSchedule(int scheduleId)
{
    auto &db = DatabaseManager::instance();
    return db.softDelete("schedules", scheduleId);
}

bool SqliteReminderRepository::restoreSchedule(int scheduleId)
{
    auto &db = DatabaseManager::instance();
    return db.restoreItem("schedules", scheduleId);
}

bool SqliteReminderRepository::permanentDeleteSchedule(int scheduleId)
{
    auto &db = DatabaseManager::instance();
    return db.permanentDelete("schedules", scheduleId);
}

QVariantList SqliteReminderRepository::getAllSchedules(int userId, const QString &languageCode)
{
    QVariantList list;
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);

    query.prepare(R"(
        SELECT s.id, s.member_id, s.inventory_id, s.time, s.frequency, s.dosage,
               s.start_date, s.end_date, s.medicine_name as snapshot_name,
               fm.name as member_name,
               i.id as inventory_exists,
               m.id as medicine_id, m.deleted as medicine_deleted,
               m.name as original_name,
               m.barcode
        FROM schedules s
        JOIN family_members fm ON s.member_id = fm.id
        LEFT JOIN inventory i ON s.inventory_id = i.id
        LEFT JOIN medicines m ON i.medicine_id = m.id
        WHERE fm.user_id = ? AND s.deleted = 0
        ORDER BY s.time ASC
    )");
    query.addBindValue(userId);

    if (!query.exec()) return list;

    while (query.next()) {
        QVariantMap map;
        map["id"] = query.value("id").toInt();
        map["memberId"] = query.value("member_id").toInt();
        map["inventoryId"] = query.value("inventory_id").toInt();
        map["time"] = query.value("time").toString();
        map["frequency"] = query.value("frequency").toString();
        map["dosage"] = query.value("dosage").toString();
        map["startDate"] = query.value("start_date").toString();
        map["endDate"] = query.value("end_date").toString();
        map["memberName"] = query.value("member_name").toString();

        bool inventoryExists = !query.value("inventory_exists").isNull();
        bool medicineExists = inventoryExists && !query.value("medicine_deleted").toBool() && !query.value("medicine_id").isNull();
        map["medicineExists"] = medicineExists;

        QString snapshot = query.value("snapshot_name").toString();
        QString original = query.value("original_name").toString();
        QString barcode = query.value("barcode").toString();

        QString displayName;
        QString langCode = languageCode.left(2);
        if (langCode == "ru") {
            QString ruName;
            if (!barcode.isEmpty()) {
                QSqlQuery ruQuery(db);
                ruQuery.prepare("SELECT name_ru FROM medicine_metadata WHERE barcode = ?");
                ruQuery.addBindValue(barcode);
                if (ruQuery.exec() && ruQuery.next())
                    ruName = ruQuery.value(0).toString().trimmed();
            }
            if (!ruName.isEmpty()) displayName = ruName;
            else if (!original.isEmpty()) displayName = original;
            else if (!snapshot.isEmpty()) displayName = snapshot;
            else displayName = QObject::tr("未知药品");
        } else if (langCode == "en") {
            QString enName;
            if (!barcode.isEmpty()) {
                QSqlQuery enQuery(db);
                enQuery.prepare("SELECT name_en FROM medicine_metadata WHERE barcode = ?");
                enQuery.addBindValue(barcode);
                if (enQuery.exec() && enQuery.next())
                    enName = enQuery.value(0).toString().trimmed();
            }
            if (!enName.isEmpty()) displayName = enName;
            else if (!original.isEmpty()) displayName = original;
            else if (!snapshot.isEmpty()) displayName = snapshot;
            else displayName = QObject::tr("未知药品");
        } else {
            if (!original.isEmpty()) displayName = original;
            else if (!snapshot.isEmpty()) displayName = snapshot;
            else displayName = QObject::tr("未知药品");
        }
        map["medicineName"] = displayName;
        list.append(map);
    }
    return list;
}

QVariantList SqliteReminderRepository::getSchedulesForMember(int userId, int memberId, const QString &languageCode)
{
    QVariantList list;
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    QString langCode = languageCode.left(2);

    query.prepare(R"(
        SELECT s.id, s.member_id, s.inventory_id, s.time, s.frequency, s.dosage,
               s.start_date, s.end_date, s.medicine_name as snapshot_name,
               i.id as inventory_exists,
               m.id as medicine_id, m.deleted as medicine_deleted,
               CASE
                   WHEN ? = 'en' THEN md.name_en
                   WHEN ? = 'ru' THEN md.name_ru
                   ELSE m.name
               END as actual_name
        FROM schedules s
        LEFT JOIN inventory i ON s.inventory_id = i.id
        LEFT JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE s.member_id = ? AND (i.user_id = ? OR i.user_id IS NULL) AND s.deleted = 0
        ORDER BY s.time ASC
    )");
    query.addBindValue(langCode);
    query.addBindValue(langCode);
    query.addBindValue(memberId);
    query.addBindValue(userId);

    if (query.exec()) {
        while (query.next()) {
            QVariantMap map;
            map["id"] = query.value("id").toInt();
            map["memberId"] = query.value("member_id").toInt();
            map["inventoryId"] = query.value("inventory_id").toInt();
            map["time"] = query.value("time").toString();
            map["frequency"] = query.value("frequency").toString();
            map["dosage"] = query.value("dosage").toString();
            map["startDate"] = query.value("start_date").toString();
            map["endDate"] = query.value("end_date").toString();

            bool inventoryExists = !query.value("inventory_exists").isNull();
            bool medicineExists = inventoryExists && !query.value("medicine_deleted").toBool() && !query.value("medicine_id").isNull();
            map["medicineExists"] = medicineExists;

            QString snapshot = query.value("snapshot_name").toString();
            QString actual = query.value("actual_name").toString();
            if (!actual.isEmpty()) map["medicineName"] = actual;
            else if (!snapshot.isEmpty()) map["medicineName"] = snapshot;
            else map["medicineName"] = QObject::tr("未知药品");

            list.append(map);
        }
    }
    return list;
}

QVariantList SqliteReminderRepository::getTodayPendingSchedules(int userId, const QString &languageCode)
{
    QVariantList list;
    auto &db = DatabaseManager::instance().database();
    QString today = QDate::currentDate().toString("yyyy-MM-dd");
    QString langCode = languageCode.left(2);

    QSqlQuery query(db);
    query.prepare(R"(
        SELECT s.id, s.time, s.dosage, s.medicine_name as snapshot_name,
               fm.name as member_name,
               i.quantity as stock,
               i.expiry_date as expire,
               i.id as inventory_exists,
               m.id as medicine_id, m.deleted as medicine_deleted,
               CASE
                   WHEN ? = 'en' THEN md.name_en
                   WHEN ? = 'ru' THEN md.name_ru
                   ELSE m.name
               END as actual_name
        FROM schedules s
        JOIN family_members fm ON s.member_id = fm.id
        LEFT JOIN inventory i ON s.inventory_id = i.id
        LEFT JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE fm.user_id = ? AND s.deleted = 0 AND s.start_date <= ? AND (s.end_date IS NULL OR s.end_date >= ?)
        AND s.id NOT IN (
            SELECT schedule_id FROM records
            WHERE date(take_time) = ?
        )
        ORDER BY s.time ASC
    )");
    query.addBindValue(langCode);
    query.addBindValue(langCode);
    query.addBindValue(userId);
    query.addBindValue(today);
    query.addBindValue(today);
    query.addBindValue(today);

    if (query.exec()) {
        while (query.next()) {
            QVariantMap map;
            map["id"] = query.value("id").toInt();
            map["time"] = query.value("time").toString();
            map["dosage"] = query.value("dosage").toString();
            map["memberName"] = query.value("member_name").toString();

            bool inventoryExists = !query.value("inventory_exists").isNull();
            bool medicineExists = inventoryExists && !query.value("medicine_deleted").toBool() && !query.value("medicine_id").isNull();
            map["medicineExists"] = medicineExists;

            QString snapshot = query.value("snapshot_name").toString();
            QString actual = query.value("actual_name").toString();
            if (!actual.isEmpty())
                map["medicineName"] = actual;
            else if (!snapshot.isEmpty())
                map["medicineName"] = snapshot;
            else
                map["medicineName"] = QObject::tr("未知药品");

            int stock = query.value("stock").toInt();
            QString expireStr = query.value("expire").toString();
            QDate expireDate = QDate::fromString(expireStr, "yyyy-MM-dd");
            map["outOfStock"] = (stock <= 0);
            map["expired"] = (!expireStr.isEmpty() && expireDate < QDate::currentDate());

            list.append(map);
        }
    }
    return list;
}

QVariantList SqliteReminderRepository::getDeletedSchedules(int userId, const QString &languageCode)
{
    QVariantList result;
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    QString langCode = languageCode.left(2);

    query.prepare(R"(
        SELECT s.id, s.member_id, s.inventory_id, s.time, s.frequency, s.dosage,
               s.start_date, s.end_date, s.medicine_name as snapshot_name,
               fm.name as member_name,
               CASE
                   WHEN ? = 'en' THEN md.name_en
                   WHEN ? = 'ru' THEN md.name_ru
                   ELSE m.name
               END as actual_name
        FROM schedules s
        JOIN family_members fm ON s.member_id = fm.id
        LEFT JOIN inventory i ON s.inventory_id = i.id
        LEFT JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE fm.user_id = ? AND s.deleted = 1
        ORDER BY s.id DESC
    )");
    query.addBindValue(langCode);
    query.addBindValue(langCode);
    query.addBindValue(userId);

    if (query.exec()) {
        while (query.next()) {
            QVariantMap map;
            map["id"] = query.value("id").toInt();
            map["memberId"] = query.value("member_id").toInt();
            map["inventoryId"] = query.value("inventory_id").toInt();
            map["time"] = query.value("time").toString();
            map["frequency"] = query.value("frequency").toString();
            map["dosage"] = query.value("dosage").toString();
            map["startDate"] = query.value("start_date").toString();
            map["endDate"] = query.value("end_date").toString();
            map["memberName"] = query.value("member_name").toString();

            QString snapshot = query.value("snapshot_name").toString();
            QString actual = query.value("actual_name").toString();
            if (!actual.isEmpty()) map["medicineName"] = actual;
            else if (!snapshot.isEmpty()) map["medicineName"] = snapshot;
            else map["medicineName"] = QObject::tr("未知药品");

            result.append(map);
        }
    }
    return result;
}

bool SqliteReminderRepository::recordTakeMedicine(int scheduleId, int userId,
                                                  const QString &status,
                                                  const QString &notes,
                                                  QString &errorMsg)
{
    auto &db = DatabaseManager::instance();
    QSqlDatabase database = db.database();

    QSqlQuery schedQuery(database);
    schedQuery.prepare(R"(
        SELECT s.inventory_id, s.dosage,
               i.quantity as stock,
               i.expiry_date as expire,
               m.id as medicine_id, m.deleted as medicine_deleted
        FROM schedules s
        LEFT JOIN inventory i ON s.inventory_id = i.id
        LEFT JOIN medicines m ON i.medicine_id = m.id
        JOIN family_members fm ON s.member_id = fm.id
        WHERE s.id = ? AND fm.user_id = ? AND s.deleted = 0
    )");
    schedQuery.addBindValue(scheduleId);
    schedQuery.addBindValue(userId);
    if (!schedQuery.exec() || !schedQuery.next()) {
        qWarning() << "recordTakeMedicine: schedule not found";
        errorMsg = QObject::tr("未找到该用药计划");
        return false;
    }

    int inventoryId = schedQuery.value("inventory_id").toInt();
    QString dosageStr = schedQuery.value("dosage").toString();
    int currentStock = schedQuery.value("stock").toInt();
    QString expireDateStr = schedQuery.value("expire").toString();
    bool medicineDeleted = schedQuery.value("medicine_deleted").toBool();
    bool medicineExists = !medicineDeleted && !schedQuery.value("medicine_id").isNull();

    if (!medicineExists) {
        errorMsg = QObject::tr("药品已不存在，请重新编辑计划");
        return false;
    }

    int reduceQty = 1;
    QRegularExpression re("^\\s*(\\d+)");
    QRegularExpressionMatch match = re.match(dosageStr);
    if (match.hasMatch()) reduceQty = match.captured(1).toInt();
    if (reduceQty <= 0) reduceQty = 1;

    if (currentStock < reduceQty) {
        errorMsg = QObject::tr("库存不足，当前仅剩 %1 单位，需要 %2 单位").arg(currentStock).arg(reduceQty);
        return false;
    }

    if (!expireDateStr.isEmpty()) {
        QDate expireDate = QDate::fromString(expireDateStr, "yyyy-MM-dd");
        if (expireDate < QDate::currentDate()) {
            errorMsg = QObject::tr("药品已过期，过期日期 %1").arg(expireDateStr);
            return false;
        }
    }

    if (status == "taken") {
        QSqlQuery updateQuery(database);
        updateQuery.prepare("UPDATE inventory SET quantity = quantity - ? WHERE id = ? AND user_id = ?");
        updateQuery.addBindValue(reduceQty);
        updateQuery.addBindValue(inventoryId);
        updateQuery.addBindValue(userId);
        if (!updateQuery.exec()) {
            qWarning() << "扣减库存失败:" << updateQuery.lastError().text();
            errorMsg = QObject::tr("扣减库存失败，请重试");
            return false;
        }
    }

    QSqlQuery query(database);
    query.prepare("INSERT INTO records (schedule_id, take_time, status, notes) VALUES (?, datetime('now', 'localtime'), ?, ?)");
    query.addBindValue(scheduleId);
    query.addBindValue(status);
    query.addBindValue(notes);
    if (!query.exec()) {
        qWarning() << "插入服用记录失败:" << query.lastError().text();
        errorMsg = QObject::tr("记录服药失败，请重试");
        return false;
    }

    return true;
}

bool SqliteReminderRepository::revokeTakeMedicine(int scheduleId, int userId)
{
    auto &db = DatabaseManager::instance();
    QSqlDatabase database = db.database();
    QString today = QDate::currentDate().toString("yyyy-MM-dd");

    QSqlQuery schedQuery(database);
    schedQuery.prepare(R"(
        SELECT s.inventory_id, s.dosage FROM schedules s
        JOIN family_members fm ON s.member_id = fm.id
        WHERE s.id = ? AND fm.user_id = ? AND s.deleted = 0
    )");
    schedQuery.addBindValue(scheduleId);
    schedQuery.addBindValue(userId);
    if (!schedQuery.exec() || !schedQuery.next()) {
        return false;
    }
    int inventoryId = schedQuery.value("inventory_id").toInt();
    QString dosageStr = schedQuery.value("dosage").toString();

    int addQty = 1;
    QRegularExpression re("^\\s*(\\d+)");
    QRegularExpressionMatch match = re.match(dosageStr);
    if (match.hasMatch()) addQty = match.captured(1).toInt();
    if (addQty <= 0) addQty = 1;

    QSqlQuery selQuery(database);
    selQuery.prepare(R"(
        SELECT id FROM records
        WHERE schedule_id = ? AND date(take_time) = ?
        ORDER BY take_time DESC LIMIT 1
    )");
    selQuery.addBindValue(scheduleId);
    selQuery.addBindValue(today);
    if (!selQuery.exec() || !selQuery.next()) {
        return false;
    }
    int recordId = selQuery.value("id").toInt();

    QSqlQuery delQuery(database);
    delQuery.prepare("DELETE FROM records WHERE id = ?");
    delQuery.addBindValue(recordId);
    if (!delQuery.exec()) {
        return false;
    }

    QSqlQuery updateQuery(database);
    updateQuery.prepare("UPDATE inventory SET quantity = quantity + ? WHERE id = ? AND user_id = ?");
    updateQuery.addBindValue(addQty);
    updateQuery.addBindValue(inventoryId);
    updateQuery.addBindValue(userId);
    updateQuery.exec();

    return true;
}

QString SqliteReminderRepository::getMedicineNameForInventory(int inventoryId, int userId, const QString &languageCode)
{
    auto &db = DatabaseManager::instance().database();
    QSqlQuery query(db);
    QString langCode = languageCode.left(2);
    query.prepare(R"(
        SELECT CASE
                   WHEN ? = 'en' THEN COALESCE(md.name_en, m.name)
                   WHEN ? = 'ru' THEN COALESCE(md.name_ru, m.name)
                   ELSE m.name
               END as name
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE i.id = ? AND i.user_id = ?
    )");
    query.addBindValue(langCode);
    query.addBindValue(langCode);
    query.addBindValue(inventoryId);
    query.addBindValue(userId);
    if (query.exec() && query.next()) {
        return query.value(0).toString();
    }
    return QString();
}

// ================== SqliteSettingsRepository 实现 ==================
QString SqliteSettingsRepository::getSetting(const QString &key, const QString &defaultValue) const
{
    QSqlQuery query(DatabaseManager::instance().database());
    query.prepare("SELECT value FROM settings WHERE key = ?");
    query.addBindValue(key);
    if (query.exec() && query.next()) {
        return query.value(0).toString();
    }
    return defaultValue;
}

bool SqliteSettingsRepository::setSetting(const QString &key, const QString &value)
{
    QSqlQuery query(DatabaseManager::instance().database());
    query.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)");
    query.addBindValue(key);
    query.addBindValue(value);
    return query.exec();
}

// ================== SqliteUserRepository 实现 ==================
bool SqliteUserRepository::userExists(const QString &username)
{
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare("SELECT id FROM users WHERE username = ?");
    query.addBindValue(username);
    if (query.exec() && query.next()) {
        return true;
    }
    return false;
}

QVariantMap SqliteUserRepository::getUser(const QString &username, const QString &password)
{
    QVariantMap result;
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare("SELECT id, username FROM users WHERE username = ? AND password = ?");
    query.addBindValue(username);
    query.addBindValue(password);
    if (query.exec() && query.next()) {
        result["id"] = query.value(0).toInt();
        result["username"] = query.value(1).toString();
    }
    return result;
}

int SqliteUserRepository::createUser(const QString &username, const QString &password)
{
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare("INSERT INTO users (username, password) VALUES (?, ?)");
    query.addBindValue(username);
    query.addBindValue(password);
    if (!query.exec()) {
        qWarning() << "createUser failed:" << query.lastError().text();
        return -1;
    }
    return query.lastInsertId().toInt();
}

void SqliteUserRepository::initDefaultData(int userId)
{
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare(R"(
        INSERT INTO family_members (user_id, name, relationship)
        VALUES (?, ?, ?)
    )");
    query.addBindValue(userId);
    query.addBindValue(QStringLiteral("我"));
    query.addBindValue(QStringLiteral("本人"));
    if (!query.exec()) {
        qWarning() << "initDefaultData failed:" << query.lastError().text();
    }
}

bool SqliteUserRepository::isFamilyMembersExist(int userId)
{
    auto &db = DatabaseManager::instance();
    QSqlQuery query(db.database());
    query.prepare("SELECT COUNT(*) FROM family_members WHERE user_id = ?");
    query.addBindValue(userId);
    if (query.exec() && query.next()) {
        return query.value(0).toInt() > 0;
    }
    return false;
}

// ================== SqliteDashboardRepository 实现 ==================
int SqliteDashboardRepository::getTotalMedicines(int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return 0;
    QSqlQuery query(db.database());
    query.prepare("SELECT COUNT(*) FROM medicines WHERE user_id = ? AND deleted = 0");
    query.addBindValue(userId);
    if (query.exec() && query.next()) return query.value(0).toInt();
    return 0;
}

int SqliteDashboardRepository::getExpiringSoonCount(int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return 0;
    QDate today = QDate::currentDate();
    QDate warningDate = today.addDays(30);
    QSqlQuery query(db.database());
    query.prepare("SELECT COUNT(*) FROM inventory WHERE user_id = ? AND expiry_date >= ? AND expiry_date <= ? AND quantity > 0 AND deleted = 0");
    query.addBindValue(userId);
    query.addBindValue(today.toString("yyyy-MM-dd"));
    query.addBindValue(warningDate.toString("yyyy-MM-dd"));
    if (query.exec() && query.next()) return query.value(0).toInt();
    return 0;
}

int SqliteDashboardRepository::getExpiredCount(int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return 0;
    QDate today = QDate::currentDate();
    QSqlQuery query(db.database());
    query.prepare("SELECT COUNT(*) FROM inventory WHERE user_id = ? AND expiry_date < ? AND quantity > 0 AND deleted = 0");
    query.addBindValue(userId);
    query.addBindValue(today.toString("yyyy-MM-dd"));
    if (query.exec() && query.next()) return query.value(0).toInt();
    return 0;
}

int SqliteDashboardRepository::getLowStockCount(int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return 0;
    QSqlQuery query(db.database());
    query.prepare("SELECT COUNT(*) FROM inventory WHERE user_id = ? AND quantity <= 2 AND deleted = 0");
    query.addBindValue(userId);
    if (query.exec() && query.next()) return query.value(0).toInt();
    return 0;
}

int SqliteDashboardRepository::getTodayRemindersCount(int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return 0;
    QDate today = QDate::currentDate();
    QString todayStr = today.toString("yyyy-MM-dd");
    QSqlQuery query(db.database());
    query.prepare(
        "SELECT COUNT(DISTINCT s.id) FROM schedules s "
        "JOIN family_members fm ON s.member_id = fm.id "
        "WHERE fm.user_id = ? AND s.start_date <= ? "
        "AND (s.end_date IS NULL OR s.end_date >= ?) AND s.deleted = 0"
        );
    query.addBindValue(userId);
    query.addBindValue(todayStr);
    query.addBindValue(todayStr);
    if (query.exec() && query.next()) return query.value(0).toInt();
    return 0;
}

int SqliteDashboardRepository::getFamilyMembersCount(int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return 0;
    QSqlQuery query(db.database());
    query.prepare("SELECT COUNT(*) FROM family_members WHERE user_id = ?");
    query.addBindValue(userId);
    if (query.exec() && query.next()) return query.value(0).toInt();
    return 0;
}

bool SqliteDashboardRepository::getExpirySummary(int userId, int &expiredCount, int &expiringSoonCount)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QDate today = QDate::currentDate();
    QString todayStr = today.toString(Qt::ISODate);
    QString warningDateStr = today.addDays(30).toString(Qt::ISODate);

    QSqlQuery query(db.database());
    query.prepare(R"(
        SELECT
            SUM(CASE WHEN i.expiry_date < ? THEN 1 ELSE 0 END),
            SUM(CASE WHEN i.expiry_date >= ? AND i.expiry_date <= ? THEN 1 ELSE 0 END)
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        WHERE i.user_id = ? AND i.quantity > 0 AND i.deleted = 0 AND m.deleted = 0
    )");
    query.addBindValue(todayStr);
    query.addBindValue(todayStr);
    query.addBindValue(warningDateStr);
    query.addBindValue(userId);

    if (!query.exec() || !query.next())
        return false;

    expiredCount = query.value(0).toInt();
    expiringSoonCount = query.value(1).toInt();
    return true;
}

QVariantList SqliteDashboardRepository::getMedicineCategories(int userId, const QString &languageCode)
{
    QVariantList categories;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return categories;

    QString nameField = "m.name";
    if (languageCode.startsWith("en"))
        nameField = "COALESCE(md.name_en, m.name)";
    else if (languageCode.startsWith("ru"))
        nameField = "COALESCE(md.name_ru, m.name)";

    QSqlQuery query(db.database());
    QString sql = QString(R"(
        SELECT %1 AS name,
               SUM(IFNULL(i.quantity, 0)) AS total_quantity
        FROM medicines m
        LEFT JOIN inventory i ON m.id = i.medicine_id AND i.deleted = 0
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE m.user_id = ? AND m.deleted = 0
        GROUP BY m.id
        ORDER BY total_quantity DESC
        LIMIT 15
    )").arg(nameField);
    query.prepare(sql);
    query.addBindValue(userId);
    if (!query.exec()) return categories;

    QStringList colors = {"#009688", "#FF6F00", "#2196F3", "#9C27B0"};
    int colorIndex = 0;
    while (query.next()) {
        QVariantMap category;
        category["name"] = query.value("name").toString();
        category["count"] = query.value("total_quantity").toInt();
        category["color"] = colors[colorIndex % colors.size()];
        categories.append(category);
        colorIndex++;
    }
    return categories;
}

QVariantList SqliteDashboardRepository::getConsumptionTrend(int userId)
{
    QVariantList trend;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return trend;

    QSqlQuery query(db.database());
    query.prepare(R"(
        SELECT strftime('%Y-%m', r.take_time) as month,
               COUNT(*) as count
        FROM records r
        JOIN schedules s ON r.schedule_id = s.id
        JOIN family_members fm ON s.member_id = fm.id
        WHERE fm.user_id = ? AND r.take_time >= date('now', 'start of month', '-2 months')
        GROUP BY month
        ORDER BY month ASC
    )");
    query.addBindValue(userId);
    if (!query.exec()) return trend;

    QMap<QString, int> monthData;
    while (query.next()) {
        monthData[query.value("month").toString()] = query.value("count").toInt();
    }
    for (int i = 2; i >= 0; i--) {
        QDate date = QDate::currentDate().addMonths(-i);
        QString monthKey = date.toString("yyyy-MM");
        QVariantMap monthDataMap;
        monthDataMap["month"] = date.toString("yyyy年MM月");
        monthDataMap["count"] = monthData.value(monthKey, 0);
        trend.append(monthDataMap);
    }
    return trend;
}

QVariantList SqliteDashboardRepository::getTodayRemindersList(int userId, const QString &languageCode)
{
    QVariantList reminders;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return reminders;

    QDate today = QDate::currentDate();
    QString todayStr = today.toString("yyyy-MM-dd");

    QString nameField = "m.name";
    if (languageCode.startsWith("en"))
        nameField = "COALESCE(md.name_en, m.name)";
    else if (languageCode.startsWith("ru"))
        nameField = "COALESCE(md.name_ru, m.name)";

    auto extractDosageNumber = [](const QString &dosageStr) -> int {
        QString digits;
        for (QChar ch : dosageStr) if (ch.isDigit()) digits.append(ch);
        return digits.isEmpty() ? 1 : digits.toInt();
    };

    QSqlQuery query(db.database());
    QString sql = QString(R"(
        SELECT s.id, s.time, s.dosage, s.medicine_name as snapshot_name,
               fm.name as member_name,
               i.quantity as stock_quantity, i.expiry_date,
               i.id as inventory_exists,
               m.id as medicine_id, m.deleted as medicine_deleted,
               %1 as actual_name,
               (SELECT COUNT(*) FROM records r WHERE r.schedule_id = s.id AND date(r.take_time) = ?) as is_taken
        FROM schedules s
        JOIN family_members fm ON s.member_id = fm.id
        LEFT JOIN inventory i ON s.inventory_id = i.id AND i.deleted = 0
        LEFT JOIN medicines m ON i.medicine_id = m.id AND m.deleted = 0
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE fm.user_id = ? AND s.start_date <= ?
        AND (s.end_date IS NULL OR s.end_date >= ?) AND s.deleted = 0
        ORDER BY s.time ASC
    )").arg(nameField);
    query.prepare(sql);
    query.addBindValue(todayStr);
    query.addBindValue(userId);
    query.addBindValue(todayStr);
    query.addBindValue(todayStr);
    if (!query.exec()) return reminders;

    while (query.next()) {
        QVariantMap reminder;
        reminder["id"] = query.value("id").toInt();
        reminder["time"] = query.value("time").toString();
        reminder["dosage"] = query.value("dosage").toString();
        reminder["memberName"] = query.value("member_name").toString();

        QString snapshot = query.value("snapshot_name").toString();
        QString actual = query.value("actual_name").toString();
        if (!actual.isEmpty())
            reminder["medicineName"] = actual;
        else if (!snapshot.isEmpty())
            reminder["medicineName"] = snapshot;
        else
            reminder["medicineName"] = QObject::tr("未知药品");

        bool inventoryExists = !query.value("inventory_exists").isNull();
        bool medicineExists = inventoryExists && !query.value("medicine_deleted").toBool() && !query.value("medicine_id").isNull();
        reminder["medicineExists"] = medicineExists;
        reminder["status"] = query.value("is_taken").toInt() > 0 ? "taken" : "pending";

        int stock = query.value("stock_quantity").toInt();
        int required = extractDosageNumber(reminder["dosage"].toString());
        bool outOfStock = medicineExists && (stock < required);
        bool expired = false;
        if (medicineExists) {
            QString expiryDateStr = query.value("expiry_date").toString();
            if (!expiryDateStr.isEmpty()) {
                QDate expiryDate = QDate::fromString(expiryDateStr, "yyyy-MM-dd");
                if (expiryDate.isValid() && expiryDate < today) expired = true;
            }
        }
        reminder["outOfStock"] = outOfStock;
        reminder["expired"] = expired;
        reminders.append(reminder);
    }
    return reminders;
}

QVariantList SqliteDashboardRepository::getExpiringSoonList(int userId, const QString &languageCode)
{
    QVariantList list;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return list;

    QString nameField = "m.name";
    if (languageCode.startsWith("en"))
        nameField = "COALESCE(md.name_en, m.name)";
    else if (languageCode.startsWith("ru"))
        nameField = "COALESCE(md.name_ru, m.name)";

    QDate today = QDate::currentDate();
    QDate warningDate = today.addDays(30);
    QSqlQuery query(db.database());
    QString sql = QString(R"(
        SELECT i.id, %1 as name, i.expiry_date, i.quantity
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE i.user_id = ? AND i.expiry_date >= ? AND i.expiry_date <= ? AND i.quantity > 0 AND i.deleted = 0
        ORDER BY i.expiry_date ASC
        LIMIT 10
    )").arg(nameField);
    query.prepare(sql);
    query.addBindValue(userId);
    query.addBindValue(today.toString("yyyy-MM-dd"));
    query.addBindValue(warningDate.toString("yyyy-MM-dd"));
    if (!query.exec()) return list;

    while (query.next()) {
        QVariantMap item;
        item["id"] = query.value("id").toInt();
        item["name"] = query.value("name").toString();
        item["expiryDate"] = query.value("expiry_date").toString();
        QDate expiryDate = QDate::fromString(item["expiryDate"].toString(), "yyyy-MM-dd");
        item["daysLeft"] = today.daysTo(expiryDate);
        item["quantity"] = query.value("quantity").toInt();
        list.append(item);
    }
    return list;
}

QVariantList SqliteDashboardRepository::getExpiredList(int userId, const QString &languageCode)
{
    QVariantList list;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return list;

    QString nameField = "m.name";
    if (languageCode.startsWith("en"))
        nameField = "COALESCE(md.name_en, m.name)";
    else if (languageCode.startsWith("ru"))
        nameField = "COALESCE(md.name_ru, m.name)";

    QDate today = QDate::currentDate();
    QSqlQuery query(db.database());
    QString sql = QString(R"(
        SELECT i.id, %1 as name, i.expiry_date, i.quantity
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE i.user_id = ? AND i.expiry_date < ? AND i.quantity > 0 AND i.deleted = 0
        ORDER BY i.expiry_date ASC
        LIMIT 10
    )").arg(nameField);
    query.prepare(sql);
    query.addBindValue(userId);
    query.addBindValue(today.toString("yyyy-MM-dd"));
    if (!query.exec()) return list;

    while (query.next()) {
        QVariantMap item;
        item["id"] = query.value("id").toInt();
        item["name"] = query.value("name").toString();
        item["expiryDate"] = query.value("expiry_date").toString();
        QDate expiryDate = QDate::fromString(item["expiryDate"].toString(), "yyyy-MM-dd");
        item["daysExpired"] = expiryDate.daysTo(today);
        item["quantity"] = query.value("quantity").toInt();
        list.append(item);
    }
    return list;
}

QVariantList SqliteDashboardRepository::getLowStockList(int userId, const QString &languageCode)
{
    QVariantList list;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return list;

    QString nameField = "m.name";
    if (languageCode.startsWith("en"))
        nameField = "COALESCE(md.name_en, m.name)";
    else if (languageCode.startsWith("ru"))
        nameField = "COALESCE(md.name_ru, m.name)";

    QSqlQuery query(db.database());
    QString sql = QString(R"(
        SELECT i.id, %1 as name, i.quantity
        FROM inventory i
        JOIN medicines m ON i.medicine_id = m.id
        LEFT JOIN medicine_metadata md ON m.barcode = md.barcode
        WHERE i.user_id = ? AND i.quantity <= 2 AND i.deleted = 0
        ORDER BY i.quantity ASC
        LIMIT 10
    )").arg(nameField);
    query.prepare(sql);
    query.addBindValue(userId);
    if (!query.exec()) return list;

    while (query.next()) {
        QVariantMap item;
        item["id"] = query.value("id").toInt();
        item["name"] = query.value("name").toString();
        item["quantity"] = query.value("quantity").toInt();
        list.append(item);
    }
    return list;
}

// ================== SqliteFamilyMemberRepository 实现 ==================
int SqliteFamilyMemberRepository::addMember(int userId,
                                            const QString &name,
                                            const QString &gender,
                                            int age,
                                            const QString &allergies,
                                            const QString &medicalHistory,
                                            const QString &relationship)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return -1;

    QSqlDatabase database = db.database();
    QSqlQuery query(database);
    query.prepare(R"(
        INSERT INTO family_members (user_id, name, gender, age, allergies, medical_history, relationship)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    )");
    query.addBindValue(userId);
    query.addBindValue(name);
    query.addBindValue(gender);
    query.addBindValue(age);
    query.addBindValue(allergies);
    query.addBindValue(medicalHistory);
    query.addBindValue(relationship);

    if (!query.exec()) {
        qWarning() << "addMember failed:" << query.lastError().text();
        return -1;
    }
    return query.lastInsertId().toInt();
}

bool SqliteFamilyMemberRepository::updateMember(int userId,
                                                int memberId,
                                                const QString &name,
                                                const QString &gender,
                                                int age,
                                                const QString &allergies,
                                                const QString &medicalHistory,
                                                const QString &relationship)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlDatabase database = db.database();
    QSqlQuery query(database);
    query.prepare(R"(
        UPDATE family_members
        SET name = ?, gender = ?, age = ?, allergies = ?, medical_history = ?, relationship = ?
        WHERE id = ? AND user_id = ?
    )");
    query.addBindValue(name);
    query.addBindValue(gender);
    query.addBindValue(age);
    query.addBindValue(allergies);
    query.addBindValue(medicalHistory);
    query.addBindValue(relationship);
    query.addBindValue(memberId);
    query.addBindValue(userId);

    if (!query.exec()) {
        qWarning() << "updateMember failed:" << query.lastError().text();
        return false;
    }
    return true;
}

bool SqliteFamilyMemberRepository::deleteMember(int memberId, int userId)
{
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return false;

    QSqlDatabase database = db.database();
    QSqlQuery query(database);
    query.prepare("DELETE FROM family_members WHERE id = ? AND user_id = ?");
    query.addBindValue(memberId);
    query.addBindValue(userId);
    if (!query.exec()) {
        qWarning() << "deleteMember failed:" << query.lastError().text();
        return false;
    }
    return true;
}

QVariantList SqliteFamilyMemberRepository::getAllMembers(int userId)
{
    QVariantList result;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return result;

    QSqlDatabase database = db.database();
    QSqlQuery query(database);
    query.prepare(R"(
        SELECT id, name, gender, age, allergies, medical_history, relationship
        FROM family_members
        WHERE user_id = ?
        ORDER BY created_at DESC
    )");
    query.addBindValue(userId);
    if (!query.exec()) {
        qWarning() << "getAllMembers failed:" << query.lastError().text();
        return result;
    }

    while (query.next()) {
        QVariantMap member;
        member["id"] = query.value("id").toInt();
        member["name"] = query.value("name").toString();
        member["gender"] = query.value("gender").toString();
        member["age"] = query.value("age").toInt();
        member["allergies"] = query.value("allergies").toString();
        member["medicalHistory"] = query.value("medical_history").toString();
        member["relationship"] = query.value("relationship").toString();
        result.append(member);
    }
    return result;
}

QVariantMap SqliteFamilyMemberRepository::getMemberDetails(int memberId, int userId)
{
    QVariantMap details;
    auto &db = DatabaseManager::instance();
    if (!db.isOpen()) return details;

    QSqlDatabase database = db.database();
    QSqlQuery query(database);
    query.prepare(R"(
        SELECT name, gender, age, allergies, medical_history, relationship
        FROM family_members
        WHERE id = ? AND user_id = ?
    )");
    query.addBindValue(memberId);
    query.addBindValue(userId);
    if (!query.exec() || !query.next()) {
        qWarning() << "getMemberDetails failed:" << query.lastError().text();
        return details;
    }

    details["name"] = query.value("name").toString();
    details["gender"] = query.value("gender").toString();
    details["age"] = query.value("age").toInt();
    details["allergies"] = query.value("allergies").toString();
    details["medicalHistory"] = query.value("medical_history").toString();
    details["relationship"] = query.value("relationship").toString();
    return details;
}
