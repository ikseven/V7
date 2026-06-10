#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlEngine>
#include <QQmlContext>
#include <QCoreApplication>
#include <QDebug>
#include <QQuickStyle>
#include <QSettings>
#include <QTranslator>

#include "src/DatabaseManager.h"
#include "src/UserManager.h"
#include "src/MedicineManager.h"
#include "src/MedicineListModel.h"
#include "src/QRCodeScanner.h"
#include "src/FamilyMemberManager.h"
#include "src/DashboardManager.h"
#include "src/ReminderManager.h"
#include "src/SettingsManager.h"
#include "src/NotificationService.h"
#include "src/AllRepositories.h"  // Repository 实现类

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    // 初始化数据库
    if (!DatabaseManager::instance().initDatabase()) {
        qWarning() << "Failed to initialize database";
        return -1;
    }

    // 创建所有 Repository
    SqliteUserRepository userRepo;
    SqliteMedicineRepository medicineRepo;
    SqliteFamilyMemberRepository familyRepo;
    SqliteDashboardRepository dashboardRepo;
    SqliteReminderRepository reminderRepo;
    SqliteSettingsRepository settingsRepo;

    // 创建 Manager 并注入 Repository
    UserManager *userManager = new UserManager(&userRepo, &app);
    MedicineManager *medicineManager = new MedicineManager(&medicineRepo, &app);
    FamilyMemberManager *familyMemberManager = new FamilyMemberManager(&familyRepo, &app);
    DashboardManager *dashboardManager = new DashboardManager(&dashboardRepo, &app);
    ReminderManager *reminderManager = new ReminderManager(&reminderRepo, &app);
    SettingsManager *settingsManager = new SettingsManager(&settingsRepo, &app);

    // 这些类不需要 Repository
    MedicineListModel *medicineListModel = new MedicineListModel(&app);
    NotificationService *notificationService = new NotificationService(&app);

    // 确保 admin 用户初始化
    userManager->ensureAdminInitialized();
    userManager->restoreLoginState();

    // 设置通知
    notificationService->setNotificationsEnabled(settingsManager->notificationsEnabled());
    QObject::connect(settingsManager, &SettingsManager::notificationsEnabledChanged,
                     notificationService, [settingsManager, notificationService]() {
                         notificationService->setNotificationsEnabled(settingsManager->notificationsEnabled());
                     });

    QObject::connect(reminderManager, &ReminderManager::reminderTriggered,
                     notificationService, &NotificationService::notifyMedicineReminder);

    QObject::connect(userManager, &UserManager::userIdChanged,
                     notificationService, [userManager, notificationService]() {
                         notificationService->setCurrentUserId(userManager->currentUserId());
                     });


    // 同步用户 ID 到所有需要 userId 的 Manager
    auto syncUserId = [=]() {
        if (userManager->isLoggedIn()) {
            int userId = userManager->currentUserId();
            medicineManager->setCurrentUserId(userId);
            familyMemberManager->setCurrentUserId(userId);
            dashboardManager->setCurrentUserId(userId);
            reminderManager->setCurrentUserId(userId);
            notificationService->setCurrentUserId(userId);
        }
    };
    QObject::connect(userManager, &UserManager::userIdChanged, syncUserId);
    syncUserId();

    // 语言同步
    medicineManager->setCurrentLanguage(settingsManager->language());
    QObject::connect(settingsManager, &SettingsManager::languageChanged,
                     [medicineManager, settingsManager]() {
                         medicineManager->setCurrentLanguage(settingsManager->language());
                     });

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("userManager", userManager);
    engine.rootContext()->setContextProperty("medicineManager", medicineManager);
    engine.rootContext()->setContextProperty("medicineListModel", medicineListModel);
    engine.rootContext()->setContextProperty("familyMemberManager", familyMemberManager);
    engine.rootContext()->setContextProperty("dashboardManager", dashboardManager);
    engine.rootContext()->setContextProperty("reminderManager", reminderManager);
    engine.rootContext()->setContextProperty("settingsManager", settingsManager);

    qmlRegisterType<QRCodeScanner>("DrugManage", 1, 0, "QRCodeScanner");

    QObject::connect(settingsManager, &SettingsManager::languageChanged,
                     &engine, &QQmlEngine::retranslate);

    engine.loadFromModule("DrugManage", "Main");

    // 安装翻译器（如果 loadFromModule 之前安装更好，但这里保持原有顺序）
    QTranslator translator;
    if (translator.load(":/i18n/MedMind_ru_RU.qm")) {
        app.installTranslator(&translator);
    }

    return app.exec();
}
