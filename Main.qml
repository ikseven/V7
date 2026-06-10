import QtQuick
import QtQuick.Controls

import "pages"
import "components"
import "theme"

ApplicationWindow {
    id: root

    width: 1280
    height: 800
    minimumWidth: 375
    minimumHeight: 667
    visible:true
    title: qsTr("智慧家庭药品管理系统")

    property bool isLoggedIn: userManager ? userManager.isLoggedIn : false

    function memberDisplayName(name) {
        return name === "我" ? qsTr("我") : name
    }

    Component.onCompleted: {
        console.log("Main.qml onCompleted, isLoggedIn:", isLoggedIn, "userId:", userManager.currentUserId)
        if (isLoggedIn && userManager.currentUserId !== -1) {
            // 确保初始加载时同步用户ID
            medicineManager.currentUserId = userManager.currentUserId
            familyMemberManager.setCurrentUserId(userManager.currentUserId)
            reminderManager.currentUserId = userManager.currentUserId
            dashboardManager.currentUserId = userManager.currentUserId

            // 触发统计数据刷新
            dashboardManager.refreshStats()
            dashboardManager.setCurrentLanguage(medicineManager.currentLanguage)
        }
        if (settingsManager) {
                Theme.scaleFactor = settingsManager.elderMode ? 1.4 : 1.0
            }

    }

    property int currentPageIndex: 0

    // 获取导航图标
    function getIcon(index) {
        switch (index) {
        case 0:
            return "qrc:/qt/qml/DrugManage/rsc/home.svg"
        case 1:
            return "qrc:/qt/qml/DrugManage/rsc/medicine.svg"
        case 2:
            return "qrc:/qt/qml/DrugManage/rsc/my.svg"
        default:
            return ""
        }
    }

    // 获取导航标题
    function getTitle(index) {
        switch (index) {
        case 0:
            return qsTr("首页")
        case 1:
            return qsTr("药品管理")
        case 2:
            return qsTr("我的")
        default:
            return ""
        }
    }

    function refreshNavTitles() {

    }

    function navigateBack() {
        if (pageStack.depth > 1) {
            pageStack.pop()
            return true
        }

        if (currentPageIndex !== 0) {
            currentPageIndex = 0
            return true
        }

        return false
    }

    Loader {
        id: loginLoader
        anchors.fill: parent
        visible: !isLoggedIn
        sourceComponent: loginPageComponent

        Component.onCompleted: {
            console.log("登录页面已加载，isLoggedIn:", isLoggedIn)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
        visible: isLoggedIn
    }

    Component {
        id: medicinePageComponent
        MedicinePage {
            Component.onCompleted: {
                console.log("药品管理页面已加载")
            }
        }
    }

    Component {
        id: profilePageComponent
        ProfilePage {
            Component.onCompleted: {
                console.log("我的页面已加载")
            }
        }
    }

    Component {
        id: homePageComponent
        HomePage {
            Component.onCompleted: {
                        console.log("首页已加载")
            }
        }
    }

    Connections {
        target: settingsManager
        function onElderModeChanged() {
            Theme.scaleFactor = settingsManager.elderMode ? 1.4 : 1.0
            console.log("Elder mode changed, scaleFactor =", Theme.scaleFactor)
        }
    }

    StackView {
        id: pageStack
        visible: isLoggedIn
        anchors.fill: parent
        anchors.bottomMargin: Theme.navBarHeight
        focus: true
        clip: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Back && root.navigateBack()) {
                event.accepted = true
            }
        }

        initialItem: homePageComponent

        popEnter: Transition {
            XAnimator {
                from: -pageStack.width
                to: 0
                duration: 200
            }
        }
        popExit: Transition {
            XAnimator {
                from: 0
                to: pageStack.width
                duration: 200
            }
        }
        pushEnter: Transition {
            XAnimator {
                from: pageStack.width
                to: 0
                duration: 200
            }
        }
        pushExit: Transition {
            XAnimator {
                from: 0
                to: -pageStack.width
                duration: 200
            }
        }
    }

    // 监听 UserManager 登录状态变化
    Connections {
        target: userManager
        function onLogoutSuccess() {
            console.log("收到登出成功信号")
            root.isLoggedIn = false
            // 清空页面栈，回到首页
            if (pageStack.depth > 1) {
                pageStack.pop(pageStack.get(0), StackView.Immediate)
            }
            root.currentPageIndex = 0
        }
        function onLoginStatusChanged() {
            console.log("登录状态改变，当前状态:", userManager.isLoggedIn)
        }
        function onUserIdChanged() {
            console.log("用户ID改变:", userManager.currentUserId)
            if (userManager.currentUserId !== -1) {
                medicineManager.currentUserId = userManager.currentUserId
                familyMemberManager.setCurrentUserId(userManager.currentUserId)
                reminderManager.currentUserId = userManager.currentUserId
                dashboardManager.currentUserId = userManager.currentUserId
            }
        }
    }

    // 监听页面索引变化，切换主页面
    Connections {
        target: root
        function onCurrentPageIndexChanged() {
            if (pageStack.depth > 1) {
                pageStack.pop(pageStack.get(0), StackView.Immediate)
            }

            var targetComponent
            switch (currentPageIndex) {
            case 0:
                targetComponent = homePageComponent
                break
            case 1:
                targetComponent = medicinePageComponent
                break
            case 2:
                targetComponent = profilePageComponent
                break
            }

            // 替换栈顶页面为目标页面
            if (pageStack.depth === 1) {
                pageStack.replace(targetComponent, getPageProperties(currentPageIndex), StackView.Immediate)
            }

        }
    }

    // 获取页面属性
    function getPageProperties(index) {
        switch (index) {
        case 0:
            return {}
        case 1:
            return {
                medicineManager: medicineManager,
                medicineListModel: medicineListModel
            }
        case 2:
            return {
                familyMemberManager: familyMemberManager,
                medicineManager: medicineManager,
                medicineListModel: medicineListModel,
                userManager: userManager
            }
        default:
            return {}
        }
    }

    // ========== 服药提醒弹窗 ==========
    Dialog {
        id: reminderDialog
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        modal: true
        title: qsTr("⏰ 用药提醒")

        property var currentReminder: null

        Column {
            width: parent.width
            spacing: 15

            Text {
                width: parent.width
                text: reminderDialog.currentReminder ? (root.memberDisplayName(reminderDialog.currentReminder.memberName) + qsTr("，该吃药了！")) : ""
                font.pixelSize: Theme.fontSubheading
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                color: Theme.primary
            }

            Rectangle {
                width: parent.width
                height: 80
                color: Theme.background
                radius: 8

                Column {
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: reminderDialog.currentReminder ? reminderDialog.currentReminder.medicineName : ""
                        font.pixelSize: Theme.fontTitle
                        font.bold: true
                    }
                    Text {
                        text: reminderDialog.currentReminder ? (qsTr("剂量: ") + reminderDialog.currentReminder.dosage) : ""
                        font.pixelSize: Theme.fontBody
                        color: Theme.textSecondary
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 8
                Button {
                    width: (parent.width - 8) / 2
                    text: qsTr("已服用")
                    onClicked: {
                        reminderManager.recordTakeMedicine(reminderDialog.currentReminder.id, "taken")
                        reminderDialog.close()
                    }
                }

                Button {
                    width: (parent.width - 10) / 2
                    text: qsTr("忽略")
                    onClicked: {
                        reminderDialog.close()
                    }
                }
            }
        }
    }

    // ========== 错误提示对话框 ==========
    Dialog {
        id: errorDialog
        property string errorMessage: ""
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        modal: true
        title: qsTr("错误")
        contentItem: Text {
            text: errorDialog.errorMessage
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontBody
            color: Theme.error
        }
        footer: Button {
            text: qsTr("确定")
            onClicked: errorDialog.close()
        }
    }

    // ========== 提醒管理器信号处理 ==========
    Connections {
        target: reminderManager
        function onReminderTriggered(info) {
            console.log("收到提醒信号:", info.memberName, info.medicineName)
            reminderDialog.currentReminder = info
            reminderDialog.open()
        }
        function onErrorOccurred(message) {
            console.log("错误发生:", message)
            errorDialog.errorMessage = message
            errorDialog.open()
        }
    }

    // 底部导航栏
    Item {
        id: bottomNav
        visible: isLoggedIn
        anchors.bottom: parent.bottom
        width: parent.width
        height: Theme.navBarHeight

        Rectangle {
            anchors.fill: parent
            color: Theme.surface
            border.color: Theme.divider
            border.width: 1
        }

        // 导航项容器
        Row {
            anchors.fill: parent
            spacing: 0

            Repeater {
                model: 3

                Item {
                    width: parent.width / 3
                    height: parent.height

                    // 点击区域
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.currentPageIndex = index
                        }
                    }

                    // 导航图标和文字
                    Column {
                        anchors.centerIn: parent
                        spacing: 4

                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: root.getIcon(index)
                            width: 24
                            height: 24
                            fillMode: Image.PreserveAspectFit
                            sourceSize.width: 24
                            sourceSize.height: 24
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.getTitle(index)
                            font.pixelSize: Theme.fontCaption
                            color: root.currentPageIndex
                                   === index ? Theme.primary : Theme.textSecondary
                        }
                    }

                    // 选中指示器
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 3
                        visible: root.currentPageIndex === index
                        color: Theme.primary
                    }
                }
            }
        }
    }

    // 登录页面组件
    Component {
        id: loginPageComponent

        Rectangle {
            anchors.fill: parent

            // 背景渐变
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Theme.loginGradientStart
                }
                GradientStop {
                    position: 1.0
                    color: Theme.loginGradientEnd
                }
            }

            // 登录卡片
            Rectangle {
                id: loginCard
                anchors.centerIn: parent
                width: Math.min(parent.width * 0.85, 400)
                height: loginColumn.height + 40
                radius: 12
                color: Theme.surface

                Column {
                    id: loginColumn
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
                            width: Theme.fabSize2
                            height: Theme.fabSize2
                            radius: width / 2
                            color: Theme.primary

                            Text {
                                anchors.centerIn: parent
                                text: "💊"
                                font.pixelSize: Theme.fabSize
                            }
                        }

                        // 应用标题
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qsTr("智慧家庭药品管理系统")
                            font.pixelSize: Theme.fontTitle
                            font.bold: true
                            color: Theme.textPrimary
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qsTr("请登录您的账号")
                            font.pixelSize: Theme.fontBody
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
                            font.pixelSize: Theme.fontCaption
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
                                font.pixelSize: Theme.fontBody
                                color: Theme.textPrimary
                                text: "admin"
                                onAccepted: passwordInput.focus = true
                            }
                        }
                    }

                    // 密码输入框
                    Column {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        spacing: 8

                        Text {
                            text: qsTr("密码")
                            font.pixelSize: Theme.fontCaption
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
                                font.pixelSize: Theme.fontBody
                                color: Theme.textPrimary
                                echoMode: TextInput.Password
                                passwordCharacter: "●"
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
                        color: mouseArea.containsMouse ? Theme.primaryDark : Theme.primary

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: qsTr("登录")
                            font.pixelSize: Theme.fontSubheading
                            font.bold: true
                            color: Theme.white
                        }

                        MouseArea {
                            id: mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: handleLogin()
                        }
                    }

                    // 注册按钮
                    Rectangle {
                        id: registerButton
                        width: parent.width
                        height: 48
                        radius: 8
                        color: Theme.transparent
                        border.color: Theme.primary
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: qsTr("注册账号")
                            font.pixelSize: Theme.fontSubheading
                            font.bold: true
                            color: Theme.primary
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: handleRegister()
                        }
                    }

                    // 错误提示
                    Text {
                        id: errorText
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ""
                        font.pixelSize: Theme.fontCaption
                        color: Theme.errorDark
                        visible: text !== ""
                    }
                }
            }

            // 登录处理函数
            function handleLogin() {
                console.log("登录按钮被点击")
                var username = usernameInput.text.trim()
                var password = passwordInput.text

                console.log("用户名:", username, "密码长度:", password.length)

                if (username === "" || password === "") {
                    errorText.text = qsTr("请输入用户名和密码")
                    console.log("登录失败: 用户名或密码为空")
                    return
                }

                if (userManager.login(username, password)) {
                    errorText.text = ""
                    console.log("登录成功!")
                    // 直接更新登录状态
                    root.isLoggedIn = true
                    console.log("跳转到主界面，当前用户:", userManager.currentUsername)
                } else {
                    errorText.text = qsTr("用户名或密码错误")
                    console.log("登录失败: 用户名或密码错误")
                }
            }

            // 注册处理函数
            function handleRegister() {
                console.log("注册按钮被点击")
                var username = usernameInput.text.trim()
                var password = passwordInput.text

                if (username.length < 3 || password.length < 3) {
                    errorText.text = qsTr("用户名和密码至少需要3个字符")
                    return
                }

                if (userManager.registerUser(username, password)) {
                    errorText.text = qsTr("注册成功，请登录")
                    errorText.color = Theme.success
                } else {
                    errorText.text = qsTr("注册失败，用户名可能已存在")
                    errorText.color = Theme.errorDark
                }
            }
        }
    }
}
