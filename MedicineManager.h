#ifndef MEDICINEMANAGER_H
#define MEDICINEMANAGER_H

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <QDate>
#include "src/AllRepositories.h"

class MedicineManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int lowStockThreshold READ lowStockThreshold WRITE setLowStockThreshold NOTIFY lowStockThresholdChanged)
    Q_PROPERTY(int currentUserId READ currentUserId WRITE setCurrentUserId NOTIFY currentUserIdChanged)
    Q_PROPERTY(QString currentLanguage READ currentLanguage WRITE setCurrentLanguage NOTIFY currentLanguageChanged)

public:
    explicit MedicineManager(IMedicineRepository *repo, QObject *parent = nullptr);
    ~MedicineManager();

    int currentUserId() const { return m_currentUserId; }
    void setCurrentUserId(int userId);
    QString currentLanguage() const { return m_currentLanguage; }
    void setCurrentLanguage(const QString &language);
    int lowStockThreshold() const { return m_lowStockThreshold; }
    void setLowStockThreshold(int threshold);

    Q_INVOKABLE int addMedicine(const QString &barcode,
                                const QString &name,
                                const QString &symptoms,
                                const QString &usageInstruction,
                                const QString &expiryDateStr,
                                int quantity,
                                const QString &nameEn = QString(),
                                const QString &nameRu = QString(),
                                const QString &symptomsEn = QString(),
                                const QString &symptomsRu = QString(),
                                const QString &usageInstructionEn = QString(),
                                const QString &usageInstructionRu = QString());

    Q_INVOKABLE bool updateMedicine(int inventoryId,
                                    const QString &barcode,
                                    const QString &name,
                                    const QString &symptoms,
                                    const QString &usageInstruction,
                                    const QString &expiryDateStr,
                                    int quantity,
                                    const QString &nameEn = QString(),
                                    const QString &nameRu = QString(),
                                    const QString &symptomsEn = QString(),
                                    const QString &symptomsRu = QString(),
                                    const QString &usageInstructionEn = QString(),
                                    const QString &usageInstructionRu = QString());

    Q_INVOKABLE bool deleteMedicine(int inventoryId);
    Q_INVOKABLE bool restoreMedicine(int inventoryId);
    Q_INVOKABLE QVariantList getDeletedMedicines();
    Q_INVOKABLE bool permanentDeleteMedicine(int inventoryId);

    Q_INVOKABLE QVariantList searchMedicines(const QString &keyword = QString());
    Q_INVOKABLE int checkBarcodeExists(const QString &barcode);
    Q_INVOKABLE QVariantMap getMedicineDetails(int inventoryId);
    Q_INVOKABLE QVariantList getAllMedicines();
    Q_INVOKABLE QVariantMap getMedicineTemplateInfo(const QString &barcode);
    Q_INVOKABLE QVariantMap getMedicineAllLanguages(const QString &barcode);
    Q_INVOKABLE bool consumeMedicine(int inventoryId);

signals:
    void lowStockThresholdChanged(int threshold);
    void medicineAdded(int inventoryId);
    void medicineUpdated(int inventoryId);
    void medicineDeleted(int inventoryId);
    void medicineRestored(int inventoryId);
    void medicineConsumed(int inventoryId);
    void errorOccurred(const QString &message);
    void currentUserIdChanged(int userId);
    void currentLanguageChanged(const QString &language);

private:
    IMedicineRepository *m_repo;
    int m_currentUserId = -1;
    int m_lowStockThreshold = 1;
    QString m_currentLanguage = "ru_RU";
};

#endif // MEDICINEMANAGER_H
