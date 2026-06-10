import QtQuick
import QtQuick.Controls

import DrugManage

PageContainer {
    id: root
    objectName: "profilePage"

    property var familyMemberManager: null
    property var medicineManager: null
    property var medicineListModel: null
    property var userManager: null

    property var stackView: StackView.view

    Rectangle {
        id: userInfo
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 150
        color: Theme.primary

        // 头像占位符
        Rectangle {
            id: avatar
            anchors.left: parent.left
            anchors.leftMargin: Theme.pagePadding
            anchors.verticalCenter: parent.verticalCenter
            width: 80
            height: 80
            radius: width / 2
            color: Theme.primaryLight
            border.color: Theme.textOnPrimary
            border.width: 2

            Image {
                anchors.centerIn: parent
                width: 40
                height: 40
                source: "qrc:/qt/qml/DrugManage/rsc/my.svg"
                fillMode: Image.PreserveAspectFit
            }
        }

        Column {
            anchors.left: avatar.right
            anchors.leftMargin: Theme.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingXs

            Text {
                text: userManager ? userManager.currentUsername : qsTr("用户名")
                font.pixelSize: Theme.fontTitle
                color: Theme.textOnPrimary
                font.bold: true
            }

            Text {
                text: qsTr("家庭成员管理")
                font.pixelSize: Theme.fontBody
                color: Theme.primaryLight
            }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: userInfo.bottom
        anchors.margins: Theme.pagePadding
        spacing: Theme.spacingSm

        Repeater {
            model: [
                { title: qsTr("家庭成员管理"), icon: "qrc:/qt/qml/DrugManage/rsc/family.svg", action: "familyMembers" },
                { title: qsTr("用药计划管理"), icon: "qrc:/qt/qml/DrugManage/rsc/time.svg", action: "reminders" },
                { title: qsTr("药品详情查看"), icon: "qrc:/qt/qml/DrugManage/rsc/medicine.svg", action: "medicineDetails" },
                { title: qsTr("系统设置"), icon: "qrc:/qt/qml/DrugManage/rsc/setting.svg", action: "settings" }
            ]

            Rectangle {
                width: parent.width
                height: 56
                color: Theme.surface
                radius: Theme.radiusMd

                MouseArea {
                    anchors.fill: parent
                    onClicked: handleMenuAction(modelData.action)
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.divider
                    opacity: 0.3
                    border.color: Theme.divider
                    border.width: 1
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingMd

                    Image {
                        width: 24
                        height: 24
                        source: modelData.icon
                        fillMode: Image.PreserveAspectFit
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.title
                        font.pixelSize: Theme.fontBody
                        color: Theme.textPrimary
                    }
                }

                // 箭头指示器
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    text: "›"
                    font.pixelSize: Theme.fontHeading
                    color: Theme.textHint
                }
            }
        }
    }

    function handleMenuAction(action) {
        console.log("菜单操作:", action)

        switch (action) {
        case "familyMembers":
            openFamilyMemberPage()
            break
        case "reminders":
            openReminderPage()
            break
        case "medicineDetails":
            openMedicineDetailPage()
            break
        case "settings":
            openSettingsPage()
            break
        default:
            console.log("未知操作:", action)
        }
    }

    function openFamilyMemberPage() {
        console.log("打开家庭成员管理页面")
        console.log("root.familyMemberManager:", root.familyMemberManager)
        console.log("stackView:", stackView)

        if (stackView) {
            stackView.push("qrc:/qt/qml/DrugManage/qml/pages/FamilyMemberPage.qml", {
                               familyMemberManager: root.familyMemberManager,
                               stackView: stackView
                           })
        }
    }

    function openReminderPage() {
        console.log("打开用药计划管理页面")
        if (stackView) {
            stackView.push("qrc:/qt/qml/DrugManage/qml/pages/ReminderPage.qml", {
                               stackView: stackView
                           })
        }
    }

    function openMedicineDetailPage() {
        console.log("打开药品详情查看页面")
        console.log("root.medicineManager:", root.medicineManager)

        if (stackView) {
            stackView.push("qrc:/qt/qml/DrugManage/qml/pages/MedicineDetailPage.qml", {
                               medicineManager: root.medicineManager,
                               medicineListModel: root.medicineListModel,
                               stackView: stackView
                           })
        }
    }

    function openSettingsPage() {
        console.log("打开系统设置页面")
        if (stackView) {
            stackView.push("qrc:/qt/qml/DrugManage/qml/pages/SettingsPage.qml", {
                               settingsManager: settingsManager,
                               stackView: stackView
                           })
        }
    }
}
