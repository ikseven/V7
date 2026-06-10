import QtQuick
import QtQuick.Controls

Page {
    id: root

    // 属性
    property var userManager: null

    // 信号
    signal loginSuccess()

    // 背景渐变
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.loginGradientStart }
            GradientStop { position: 1.0; color: Theme.loginGradientEnd }
        }
    }

    // 登录卡片
    Rectangle {
        id: loginCard
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.85, 400)
        height: column.height + 40
        radius: 12
        color: Theme.surface

        // 简单的边框代替阴影
        border.color: Theme.borderShadow
        border.width: 1

        Column {
            id: column
            anchors.centerIn: parent
            width: parent.width - 40
            spacing: 20

            // Logo和标题
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12

                // Logo图标
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 80
                    height: 80
                    radius: width / 2
                    color: Theme.primary

                    Image {
                        anchors.centerIn: parent
                        width: 40
                        height: 40
                        source: "qrc:/qt/qml/DrugManage/rsc/medicine.svg"
                        fillMode: Image.PreserveAspectFit
                    }
                }

                // 应用标题
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("智慧家庭药品管理系统")
                    font.pixelSize: 20
                    font.bold: true
                    color: Theme.textPrimary
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("请登录您的账号")
                    font.pixelSize: 14
                    color: Theme.textSecondary
                }
            }

            // 用户名输入框
            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 8

                Text {
                    text: qsTr("用户名")
                    font.pixelSize: 12
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 8
                    color: Theme.background
                    border.color: usernameInput.focus ? Theme.primary : Theme.divider
                    border.width: 1

                    TextInput {
                        id: usernameInput
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        font.pixelSize: 14
                        color: Theme.textPrimary
                        selectionColor: Theme.selection
                        selectedTextColor: Theme.primary
                        text: "admin"
                        onAccepted: passwordInput.focus = true
                    }
                }
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 8

                Text {
                    text: qsTr("密码")
                    font.pixelSize: 12
                    color: Theme.textSecondary
                }

                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 8
                    color: Theme.background
                    border.color: passwordInput.focus ? Theme.primary : Theme.divider
                    border.width: 1

                    TextInput {
                        id: passwordInput
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        font.pixelSize: 14
                        color: Theme.textPrimary
                        selectionColor: "#B2DFDB"
                        selectedTextColor: "#009688"
                        echoMode: TextInput.Password
                        passwordCharacter: "*"

                        text: "admin"

                        onAccepted: handleLogin()
                    }
                }
            }

            // 登录按钮
            Rectangle {
                id: loginButton
                width: parent.width
                height: 48
                radius: 8
                color: Theme.primary

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: mouseArea.containsMouse ? Theme.primaryDark : Theme.primary

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: mouseArea.pressed ? qsTr("登录中...") : qsTr("登录")
                    font.pixelSize: 16
                    font.bold: true
                    color: Theme.textOnPrimary
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: handleLogin()
                }
            }

            // 提示信息
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("默认账号: admin / admin")
                font.pixelSize: 12
                color: Theme.textHint
            }

            // 错误提示
            Text {
                id: errorText
                anchors.horizontalCenter: parent.horizontalCenter
                text: ""
                font.pixelSize: 12
                color: Theme.error
                visible: text !== ""
            }
        }
    }

    // 登录处理函数
    function handleLogin() {
        if (!userManager) {
            showError(qsTr("用户未初始化"))
            return
        }

        var username = usernameInput.text.trim()
        var password = passwordInput.text

        if (username === "" || password === "") {
            showError(qsTr("请输入用户名和密码"))
            return
        }

        loginButton.enabled = false
        errorText.text = ""
        loginTimer.start()
    }

    Timer {
        id: loginTimer
        interval: 100
        onTriggered: {
            var success = userManager.login(usernameInput.text.trim(), passwordInput.text)
            loginButton.enabled = true

            if (success) {
                root.loginSuccess()
            } else {
                showError(qsTr("用户名或密码错误"))
            }
        }
    }

    function showError(message) {
        errorText.text = message
    }
}
