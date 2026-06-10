#include "MedicineManager.h"
#include <QDebug>
#include <QDate>

MedicineManager::MedicineManager(IMedicineRepository *repo, QObject *parent)
    : QObject(parent)
    , m_repo(repo)
{
}

MedicineManager::~MedicineManager()
{
}

void MedicineManager::setCurrentUserId(int userId)
{
    if (m_currentUserId != userId) {
        m_currentUserId = userId;
        emit currentUserIdChanged(userId);
    }
}

void MedicineManager::setCurrentLanguage(const QString &language)
{
    if (m_currentLanguage != language) {
        m_currentLanguage = language;
        emit currentLanguageChanged(language);
        qDebug() << "MedicineManager 语言已更新为:" << language;
    }
}

void MedicineManager::setLowStockThreshold(int threshold)
{
    if (m_lowStockThreshold != threshold) {
        m_lowStockThreshold = threshold;
        emit lowStockThresholdChanged(threshold);
        qDebug() << "库存预警阈值已更新为:" << threshold;
    }
}

int MedicineManager::addMedicine(const QString &barcode,
                                 const QString &name,
                                 const QString &symptoms,
                                 const QString &usageInstruction,
                                 const QString &expiryDateStr,
                                 int quantity,
                                 const QString &nameEn,
                                 const QString &nameRu,
                                 const QString &symptomsEn,
                                 const QString &symptomsRu,
                                 const QString &usageInstructionEn,
                                 const QString &usageInstructionRu)
{
    QDate expiryDate = QDate::fromString(expiryDateStr, "yyyy-MM-dd");
    if (!expiryDate.isValid()) {
        emit errorOccurred(tr("无效的过期日期格式"));
        return -1;
    }

    QString outError;
    int invId = m_repo->addInventory(m_currentUserId,
                                     barcode, name, symptoms, usageInstruction,
                                     expiryDate, quantity,
                                     nameEn, nameRu, symptomsEn, symptomsRu,
                                     usageInstructionEn, usageInstructionRu,
                                     outError);
    if (invId == -1) {
        emit errorOccurred(outError);
        return -1;
    }
    emit medicineAdded(invId);
    return invId;
}

bool MedicineManager::updateMedicine(int inventoryId,
                                     const QString &barcode,
                                     const QString &name,
                                     const QString &symptoms,
                                     const QString &usageInstruction,
                                     const QString &expiryDateStr,
                                     int quantity,
                                     const QString &nameEn,
                                     const QString &nameRu,
                                     const QString &symptomsEn,
                                     const QString &symptomsRu,
                                     const QString &usageInstructionEn,
                                     const QString &usageInstructionRu)
{
    QDate expiryDate = QDate::fromString(expiryDateStr, "yyyy-MM-dd");
    if (!expiryDate.isValid()) {
        emit errorOccurred(tr("无效的过期日期格式"));
        return false;
    }

    bool ok = m_repo->updateInventory(m_currentUserId,
                                      inventoryId,
                                      barcode, name, symptoms, usageInstruction,
                                      expiryDate, quantity,
                                      nameEn, nameRu, symptomsEn, symptomsRu,
                                      usageInstructionEn, usageInstructionRu);
    if (ok) {
        emit medicineUpdated(inventoryId);
    } else {
        emit errorOccurred(tr("更新药品失败"));
    }
    return ok;
}

bool MedicineManager::deleteMedicine(int inventoryId)
{
    bool ok = m_repo->softDeleteInventory(inventoryId, m_currentUserId);
    if (ok) {
        emit medicineDeleted(inventoryId);
    } else {
        emit errorOccurred(tr("删除药品失败"));
    }
    return ok;
}

bool MedicineManager::restoreMedicine(int inventoryId)
{
    bool ok = m_repo->restoreInventory(inventoryId, m_currentUserId);
    if (ok) {
        emit medicineRestored(inventoryId);
    } else {
        emit errorOccurred(tr("恢复药品失败"));
    }
    return ok;
}

QVariantList MedicineManager::getDeletedMedicines()
{
    return m_repo->getDeletedInventories(m_currentUserId, m_currentLanguage.left(2));
}

bool MedicineManager::permanentDeleteMedicine(int inventoryId)
{
    bool ok = m_repo->permanentDeleteInventory(inventoryId, m_currentUserId);
    if (!ok) {
        emit errorOccurred(tr("永久删除药品失败"));
    }
    return ok;
}

QVariantList MedicineManager::searchMedicines(const QString &keyword)
{
    return m_repo->searchMedicines(m_currentUserId, keyword, m_lowStockThreshold, m_currentLanguage.left(2));
}

int MedicineManager::checkBarcodeExists(const QString &barcode)
{
    return m_repo->checkBarcodeExists(m_currentUserId, barcode);
}

QVariantMap MedicineManager::getMedicineDetails(int inventoryId)
{
    return m_repo->getMedicineDetails(inventoryId, m_currentUserId);
}

QVariantList MedicineManager::getAllMedicines()
{
    return searchMedicines();
}

bool MedicineManager::consumeMedicine(int inventoryId)
{
    bool ok = m_repo->consumeMedicine(inventoryId, m_currentUserId);
    if (ok) {
        emit medicineConsumed(inventoryId);
    } else {
        emit errorOccurred(tr("扣减库存失败，可能库存不足或药品已过期"));
    }
    return ok;
}

QVariantMap MedicineManager::getMedicineTemplateInfo(const QString &barcode)
{
    return m_repo->getMedicineTemplateInfo(m_currentUserId, barcode, m_currentLanguage);
}

QVariantMap MedicineManager::getMedicineAllLanguages(const QString &barcode)
{
    return m_repo->getMedicineAllLanguages(barcode);
}
