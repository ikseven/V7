#ifndef ALLREPOSITORIES_H
#define ALLREPOSITORIES_H

#include <QDate>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

// ========================= IMedicineRepository =========================
class IMedicineRepository
{
public:
    virtual ~IMedicineRepository() = default;

    virtual int addInventory(int userId,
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
                             QString &outError) = 0;

    virtual bool updateInventory(int userId,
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
                                 const QString &usageInstructionRu) = 0;

    virtual bool softDeleteInventory(int inventoryId, int userId) = 0;
    virtual bool restoreInventory(int inventoryId, int userId) = 0;
    virtual bool permanentDeleteInventory(int inventoryId, int userId) = 0;
    virtual QVariantList getDeletedInventories(int userId, const QString &languageCode) = 0;
    virtual QVariantList searchMedicines(int userId,
                                         const QString &keyword,
                                         int lowStockThreshold,
                                         const QString &languageCode) = 0;
    virtual QVariantMap getMedicineDetails(int inventoryId, int userId) = 0;
    virtual int checkBarcodeExists(int userId, const QString &barcode) = 0;
    virtual bool consumeMedicine(int inventoryId, int userId) = 0;
    virtual QVariantMap getMedicineTemplateInfo(int userId,
                                                const QString &barcode,
                                                const QString &languageCode) = 0;
    virtual QVariantMap getMedicineAllLanguages(const QString &barcode) = 0;
    virtual int getMedicineIdFromInventory(int inventoryId, int userId) const = 0;
    virtual bool isMedicineDeleted(int medicineId, int userId) const = 0;
    virtual void relinkOrphanSchedulesAfterInsert(int userId, int inventoryId, int medicineId) = 0;
};

// ========================= IReminderRepository =========================
class IReminderRepository
{
public:
    virtual ~IReminderRepository() = default;

    virtual int addSchedule(int memberId, int inventoryId, const QString &medicineName,
                            const QString &time, const QString &frequency,
                            const QString &dosage, const QString &startDate,
                            const QString &endDate) = 0;
    virtual bool updateSchedule(int scheduleId, int memberId, int inventoryId,
                                const QString &medicineName, const QString &time,
                                const QString &frequency, const QString &dosage,
                                const QString &startDate, const QString &endDate) = 0;
    virtual bool softDeleteSchedule(int scheduleId) = 0;
    virtual bool restoreSchedule(int scheduleId) = 0;
    virtual bool permanentDeleteSchedule(int scheduleId) = 0;
    virtual QVariantList getAllSchedules(int userId, const QString &languageCode) = 0;
    virtual QVariantList getSchedulesForMember(int userId, int memberId, const QString &languageCode) = 0;
    virtual QVariantList getTodayPendingSchedules(int userId, const QString &languageCode) = 0;
    virtual QVariantList getDeletedSchedules(int userId, const QString &languageCode) = 0;
    virtual bool recordTakeMedicine(int scheduleId, int userId, const QString &status,
                                    const QString &notes, QString &errorMsg) = 0;
    virtual bool revokeTakeMedicine(int scheduleId, int userId) = 0;
    virtual QString getMedicineNameForInventory(int inventoryId, int userId, const QString &languageCode) = 0;
};

// ========================= ISettingsRepository =========================
class ISettingsRepository
{
public:
    virtual ~ISettingsRepository() = default;
    virtual QString getSetting(const QString &key, const QString &defaultValue = "") const = 0;
    virtual bool setSetting(const QString &key, const QString &value) = 0;
};

// ========================= IUserRepository =========================
class IUserRepository
{
public:
    virtual ~IUserRepository() = default;
    virtual bool userExists(const QString &username) = 0;
    virtual QVariantMap getUser(const QString &username, const QString &password) = 0;
    virtual int createUser(const QString &username, const QString &password) = 0;
    virtual void initDefaultData(int userId) = 0;
    virtual bool isFamilyMembersExist(int userId) = 0;
};

// ========================= IDashboardRepository =========================
class IDashboardRepository
{
public:
    virtual ~IDashboardRepository() = default;
    virtual int getTotalMedicines(int userId) = 0;
    virtual int getExpiringSoonCount(int userId) = 0;
    virtual int getExpiredCount(int userId) = 0;
    virtual int getLowStockCount(int userId) = 0;
    virtual int getTodayRemindersCount(int userId) = 0;
    virtual int getFamilyMembersCount(int userId) = 0;
    virtual bool getExpirySummary(int userId, int &expiredCount, int &expiringSoonCount) = 0;
    virtual QVariantList getMedicineCategories(int userId, const QString &languageCode) = 0;
    virtual QVariantList getConsumptionTrend(int userId) = 0;
    virtual QVariantList getTodayRemindersList(int userId, const QString &languageCode) = 0;
    virtual QVariantList getExpiringSoonList(int userId, const QString &languageCode) = 0;
    virtual QVariantList getExpiredList(int userId, const QString &languageCode) = 0;
    virtual QVariantList getLowStockList(int userId, const QString &languageCode) = 0;
};

// ========================= IFamilyMemberRepository =========================
class IFamilyMemberRepository
{
public:
    virtual ~IFamilyMemberRepository() = default;
    virtual int addMember(int userId,
                          const QString &name,
                          const QString &gender,
                          int age,
                          const QString &allergies,
                          const QString &medicalHistory,
                          const QString &relationship) = 0;
    virtual bool updateMember(int userId,
                              int memberId,
                              const QString &name,
                              const QString &gender,
                              int age,
                              const QString &allergies,
                              const QString &medicalHistory,
                              const QString &relationship) = 0;
    virtual bool deleteMember(int memberId, int userId) = 0;
    virtual QVariantList getAllMembers(int userId) = 0;
    virtual QVariantMap getMemberDetails(int memberId, int userId) = 0;
};

// ========================= SQLite 实现类声明 =========================
class SqliteMedicineRepository : public IMedicineRepository
{
public:
    int addInventory(int userId,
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
                     QString &outError) override;

    bool updateInventory(int userId,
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
                         const QString &usageInstructionRu) override;

    bool softDeleteInventory(int inventoryId, int userId) override;
    bool restoreInventory(int inventoryId, int userId) override;
    bool permanentDeleteInventory(int inventoryId, int userId) override;

    QVariantList getDeletedInventories(int userId, const QString &languageCode) override;
    QVariantList searchMedicines(int userId,
                                 const QString &keyword,
                                 int lowStockThreshold,
                                 const QString &languageCode) override;
    QVariantMap getMedicineDetails(int inventoryId, int userId) override;
    int checkBarcodeExists(int userId, const QString &barcode) override;
    bool consumeMedicine(int inventoryId, int userId) override;
    QVariantMap getMedicineTemplateInfo(int userId,
                                        const QString &barcode,
                                        const QString &languageCode) override;
    QVariantMap getMedicineAllLanguages(const QString &barcode) override;
    int getMedicineIdFromInventory(int inventoryId, int userId) const override;
    bool isMedicineDeleted(int medicineId, int userId) const override;
    void relinkOrphanSchedulesAfterInsert(int userId, int inventoryId, int medicineId) override;

private:
    int getOrCreateMedicineId(int userId,
                              const QString &barcode,
                              const QString &name,
                              const QString &symptoms,
                              const QString &usageInstruction,
                              QString &outError);
};

class SqliteReminderRepository : public IReminderRepository
{
public:
    int addSchedule(int memberId, int inventoryId, const QString &medicineName,
                    const QString &time, const QString &frequency,
                    const QString &dosage, const QString &startDate,
                    const QString &endDate) override;
    bool updateSchedule(int scheduleId, int memberId, int inventoryId,
                        const QString &medicineName, const QString &time,
                        const QString &frequency, const QString &dosage,
                        const QString &startDate, const QString &endDate) override;
    bool softDeleteSchedule(int scheduleId) override;
    bool restoreSchedule(int scheduleId) override;
    bool permanentDeleteSchedule(int scheduleId) override;
    QVariantList getAllSchedules(int userId, const QString &languageCode) override;
    QVariantList getSchedulesForMember(int userId, int memberId, const QString &languageCode) override;
    QVariantList getTodayPendingSchedules(int userId, const QString &languageCode) override;
    QVariantList getDeletedSchedules(int userId, const QString &languageCode) override;
    bool recordTakeMedicine(int scheduleId, int userId, const QString &status,
                            const QString &notes, QString &errorMsg) override;
    bool revokeTakeMedicine(int scheduleId, int userId) override;
    QString getMedicineNameForInventory(int inventoryId, int userId, const QString &languageCode) override;
};

class SqliteSettingsRepository : public ISettingsRepository
{
public:
    QString getSetting(const QString &key, const QString &defaultValue = "") const override;
    bool setSetting(const QString &key, const QString &value) override;
};

class SqliteUserRepository : public IUserRepository
{
public:
    bool userExists(const QString &username) override;
    QVariantMap getUser(const QString &username, const QString &password) override;
    int createUser(const QString &username, const QString &password) override;
    void initDefaultData(int userId) override;
    bool isFamilyMembersExist(int userId) override;
};

class SqliteDashboardRepository : public IDashboardRepository
{
public:
    int getTotalMedicines(int userId) override;
    int getExpiringSoonCount(int userId) override;
    int getExpiredCount(int userId) override;
    int getLowStockCount(int userId) override;
    int getTodayRemindersCount(int userId) override;
    int getFamilyMembersCount(int userId) override;
    bool getExpirySummary(int userId, int &expiredCount, int &expiringSoonCount) override;
    QVariantList getMedicineCategories(int userId, const QString &languageCode) override;
    QVariantList getConsumptionTrend(int userId) override;
    QVariantList getTodayRemindersList(int userId, const QString &languageCode) override;
    QVariantList getExpiringSoonList(int userId, const QString &languageCode) override;
    QVariantList getExpiredList(int userId, const QString &languageCode) override;
    QVariantList getLowStockList(int userId, const QString &languageCode) override;
};

class SqliteFamilyMemberRepository : public IFamilyMemberRepository
{
public:
    int addMember(int userId,
                  const QString &name,
                  const QString &gender,
                  int age,
                  const QString &allergies,
                  const QString &medicalHistory,
                  const QString &relationship) override;
    bool updateMember(int userId,
                      int memberId,
                      const QString &name,
                      const QString &gender,
                      int age,
                      const QString &allergies,
                      const QString &medicalHistory,
                      const QString &relationship) override;
    bool deleteMember(int memberId, int userId) override;
    QVariantList getAllMembers(int userId) override;
    QVariantMap getMemberDetails(int memberId, int userId) override;
};

#endif // ALLREPOSITORIES_H
