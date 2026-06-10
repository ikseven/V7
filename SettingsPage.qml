import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs

import DrugManage
import "../components"

PageContainer {
    id: root

    property var settingsManager: null
    property var stackView: null

    SwipeBackHandler {
        enabled: true
        onSwipeBack: function() {
            if (stackView) {
                stackView.pop()
            }
        }
    }

    Column {
        width: parent.width
        spacing: 0

        Rectangle {
            width: parent.width
            height: 60
            color: Theme.primary
            z: 10

            Row {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingMd
                anchors.rightMargin: Theme.spacingMd
                spacing: Theme.spacingSm

                Item {
                    width: 60
                    height: 60
                    anchors.verticalCenter: parent.verticalCenter

                    Image {
                        anchors.centerIn: parent
                        source: "qrc:/qt/qml/DrugManage/rsc/back.svg"
                        width: 60
                        height: 60
                        fillMode: Image.PreserveAspectFit
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (stackView) stackView.pop()
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("系统设置")
                    font.pixelSize: Theme.fontTitle
                    color: Theme.textOnPrimary
                    font.bold: true
                }
            }
        }

        Column {
            width: parent.width
            padding: Theme.pagePadding
            spacing: Theme.spacingLg

            Column {
                width: parent.width
                spacing: Theme.spacingSm

                Text {
                    text: qsTr("语言设置")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: 50
                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: Theme.divider

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingMd
                        anchors.rightMargin: Theme.spacingMd
                        spacing: Theme.spacingMd

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 80
                            height: parent.height
                            text: qsTr("当前语言")
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                            horizontalAlignment: Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter
                            fontSizeMode: Text.Fit
                            minimumPixelSize: 8
                        }

                        Item { width: 1; height: 1 } // Spacer

                        ComboBox {
                            id: languageCombo
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 120
                            model: [
                                { text: "简体中文", value: "zh_CN" },
                                { text: "English", value: "en_US" },
                                { text: "Русский", value: "ru_RU" }
                            ]
                            textRole: "text"
                            currentIndex: findLanguageIndex(settingsManager ? settingsManager.language : "ru_RU")

                            onActivated: function(index) {
                                if (settingsManager) {
                                    settingsManager.language = model[index].value
                                }
                            }

                            function findLanguageIndex(lang) {
                                for (var i = 0; i < model.length; i++) {
                                    if (model[i].value === lang) return i
                                }
                                return 0
                            }
                        }
                    }
                }
            }
            Column {
                width: parent.width
                spacing: Theme.spacingSm

                Text {
                    text: qsTr("适老模式")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: 50
                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: Theme.divider

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingMd
                        anchors.rightMargin: Theme.spacingMd

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - elderSwitch.width
                            text: qsTr("放大字体和按钮")
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                        }

                        Switch {
                            id: elderSwitch
                                checked: settingsManager ? settingsManager.elderMode : false
                                onClicked: {
                                    if (settingsManager) {
                                        settingsManager.elderMode = checked
                                    }
                                }
                        }
                    }
                }
            }
            Column {
                width: parent.width
                spacing: Theme.spacingSm

                Text {
                    text: qsTr("通知设置")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: 50
                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: Theme.divider

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingMd
                        anchors.rightMargin: Theme.spacingMd

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - notificationSwitch.width
                            text: qsTr("推送通知")
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                        }

                        Switch {
                            id: notificationSwitch
                            anchors.verticalCenter: parent.verticalCenter
                            checked: settingsManager ? settingsManager.notificationsEnabled : true
                            onClicked: {
                                if (settingsManager) {
                                    settingsManager.notificationsEnabled = checked
                                }
                            }
                        }
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingSm

                Text {
                    text: qsTr("数据备份与恢复")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: backupColumn.height + Theme.spacingMd * 2
                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: Theme.divider

                    Column {
                        id: backupColumn
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: Theme.spacingMd
                        spacing: Theme.spacingMd

                        Button {
                            width: parent.width
                            text: qsTr("备份数据库")
                            onClicked: backupDialog.open()
                        }

                        Button {
                            width: parent.width
                            text: qsTr("恢复数据库")
                            onClicked: restoreDialog.open()
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 50
                radius: Theme.radiusMd
                color: Theme.surface
                border.color: Theme.divider

                Text {
                    anchors.centerIn: parent
                    text: qsTr("退出登录")
                    font.pixelSize: Theme.fontBody
                    font.bold: true
                    color: Theme.error
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: logoutDialog.open()
                }
            }
        }

    }

    FileDialog {
        id: backupDialog
        title: qsTr("选择备份保存路径")
        fileMode: FileDialog.SaveFile
        nameFilters: [qsTr("SQLite 数据库文件 (*.db)"), qsTr("所有文件 (*)")]
        defaultSuffix: "db"
        onAccepted: {
            if (settingsManager) {
                settingsManager.backupDatabase(selectedFile)
            }
        }
    }

    FileDialog {
        id: restoreDialog
        title: qsTr("选择备份文件")
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("SQLite 数据库文件 (*.db)"), qsTr("所有文件 (*)")]
        onAccepted: {
            if (settingsManager) {
                settingsManager.restoreDatabase(selectedFile)
            }
        }
    }

    Connections {
        target: settingsManager
        function onMessageReceived(message, isError) {
            console.log((isError ? "错误: " : "提示: ") + message)
            messageDialog.text = message
            messageDialog.open()
        }
    }

    Dialog {
        id: logoutDialog
        title: qsTr("退出登录")
        width: Math.min(400, root.width * 0.9)
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        modal: true

        contentItem: Text {
            text: qsTr("确定要退出登录吗？")
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            padding: 20
            font.pixelSize: Theme.fontBody
            wrapMode: Text.WordWrap
            color: Theme.textPrimary
            width: logoutDialog.width - 40
        }

        footer: Rectangle {
            color: Theme.surface
            width: logoutDialog.width
            implicitHeight: rowLogoutBtns.implicitHeight + 10

            Row {
                id: rowLogoutBtns
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                Rectangle {
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: cancelLogoutMouse.containsMouse ? Theme.background : Theme.surface
                    border.color: Theme.borderLight
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("No")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textPrimary
                    }
                    MouseArea {
                        id: cancelLogoutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: logoutDialog.close()
                    }
                }

                Rectangle {
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: okLogoutMouse.containsMouse ? Theme.primary : Theme.info
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("Yes")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textOnPrimary
                        font.bold: true
                    }
                    MouseArea {
                        id: okLogoutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (userManager) {
                                userManager.logout()
                            }
                            logoutDialog.close()
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: messageDialog
        property alias text: messageText.text
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        standardButtons: Dialog.Ok
        modal: true
        
        contentItem: Text {
            id: messageText
            width: Math.min(300, root.width * 0.8)
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            padding: 20
            font.pixelSize: Theme.fontBody
        }
    }
}
