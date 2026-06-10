import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DrugManage

PageContainer {
    id: root

    property var selectedReminder: null

    // 服用/撤回确认对话框（自定义按钮：确认 / 取消）
    Dialog {
        id: takeMedicineDialog
        title: selectedReminder ? (selectedReminder.status === "taken" ? qsTr("撤回服用") : qsTr("确认服药")) : ""
        anchors.centerIn: Overlay.overlay
        modal: true
        parent: Overlay.overlay
        width: Math.min(parent.width * 0.9, 400)

        contentItem: Column {
            width: Math.min(parent.width, 300)
            spacing: 10
            Text {
                width: parent.width
                text: {
                    if (!selectedReminder) return ""
                    if (selectedReminder.status === "taken") return qsTr("是否撤回该服用记录？撤回后状态将改为未服用，库存数量会加回。")
                    return qsTr("是否确认已服用: ") + selectedReminder.medicineName
                }
                font.pixelSize: Theme.fontBody
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
        }

        footer: Rectangle {
            color: Theme.surface
            width: parent.width
            height: undefined
            implicitHeight: rowTake.implicitHeight + 10

            Row {
                id: rowTake
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                // 确认按钮（根据药品存在状态变化）
                Rectangle {
                    id: confirmButton
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: {
                        if (selectedReminder && !selectedReminder.medicineExists)
                            return "red"                     // 药品已删除时红色背景
                        return confirmMouse.containsMouse ? Theme.primary : Theme.info
                    }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (selectedReminder && !selectedReminder.medicineExists)
                                return qsTr("异常")
                            return qsTr("确定")
                        }
                        // 条件字体：药品已删除时斜体+下划线，否则正常加粗
                        font: {
                            if (selectedReminder && !selectedReminder.medicineExists) {
                                return Qt.font({
                                    pixelSize: Theme.fontBody,
                                    bold: true,
                                    italic: true,
                                    underline: true
                                })
                            } else {
                                return Qt.font({
                                    pixelSize: Theme.fontBody,
                                    bold: true
                                })
                            }
                        }
                        color: {
                            if (selectedReminder && !selectedReminder.medicineExists)
                                return Theme.white;
                            return Theme.textOnPrimary;
                        }
                    }

                    MouseArea {
                        id: confirmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (!selectedReminder) return
                            if (!selectedReminder.medicineExists) {
                                warningDialog.message = qsTr("请先添加药品")
                                warningDialog.open()
                                takeMedicineDialog.close()
                                return
                            }

                            if (selectedReminder.status === "pending" && (selectedReminder.outOfStock || selectedReminder.expired)) {
                                var warnMsg = selectedReminder.expired ? qsTr("药品过期") : qsTr("数量不足")
                                warningDialog.message = warnMsg
                                warningDialog.open()
                                takeMedicineDialog.close()
                                return
                            }

                            if (selectedReminder.status === "taken") {
                                reminderManager.revokeTakeMedicine(selectedReminder.id)
                            } else {
                                reminderManager.recordTakeMedicine(selectedReminder.id, "taken")
                            }
                            refreshReminders()
                            dashboardManager.refreshStats()
                            takeMedicineDialog.close()
                        }
                    }
                }

                // 取消按钮
                Rectangle {
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: cancelMouse.containsMouse ? Theme.background : Theme.surface
                    border.color: Theme.borderLight
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: qsTr("取消")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textPrimary
                    }

                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: takeMedicineDialog.close()
                    }
                }
            }
        }
    }

    // 警告提示对话框（自定义按钮：确定）
    Dialog {
        id: warningDialog
        property string message: ""
        title: qsTr("提示")
        anchors.centerIn: Overlay.overlay
        modal: true
        parent: Overlay.overlay
        width: Math.min(parent.width * 0.9, 400)

        contentItem: Column {
            width: Math.min(parent.width, 300)
            spacing: 10
            Text {
                text: warningDialog.message
                font.pixelSize: Theme.fontBody
                wrapMode: Text.WordWrap
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
            }
        }

        footer: Rectangle {
            color: Theme.surface
            width: parent.width
            height: undefined
            implicitHeight: rowWarn.implicitHeight + 10

            Row {
                id: rowWarn
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                Rectangle {
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: okWarnMouse.containsMouse ? Theme.primary : Theme.info
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("确定")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textOnPrimary
                        font.bold: true
                    }
                    MouseArea {
                        id: okWarnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: warningDialog.close()
                    }
                }
            }
        }
    }

    ListModel {
        id: categoriesModel
    }

    ListModel {
        id: trendModel
    }

    ListModel {
        id: remindersModel
    }

    Component.onCompleted: {
        dashboardManager.refreshStats()
        refreshCategories()
        refreshTrend()
        refreshReminders()
    }

    function refreshCategories() {
        const categories = dashboardManager.getMedicineCategories()
        console.log("获取到 categories 数量:", categories.length)
        categoriesModel.clear()
        for (let i = 0; i < categories.length; i++) {
            categoriesModel.append(categories[i])
            console.log("添加 category:", categories[i].name, categories[i].count)
        }
        console.log("categoriesModel.count:", categoriesModel.count)
    }

    function refreshTrend() {
        const trend = dashboardManager.getConsumptionTrend()
        trendModel.clear()
        for (let i = 0; i < trend.length; i++) {
            trendModel.append(trend[i])
        }
        console.log("trendModel.count:", trendModel.count)
    }

    function refreshReminders() {
        const reminders = dashboardManager.getTodayReminders()
        remindersModel.clear()
        for (let i = 0; i < reminders.length; i++) {
            remindersModel.append(reminders[i])
        }
        console.log("remindersModel.count:", remindersModel.count)
    }

    Rectangle {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 60
        color: Theme.primary
        z: 10

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Theme.pagePadding
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("首页")
            font.pixelSize: Theme.fontTitle
            color: Theme.textOnPrimary
            font.bold: true
        }
    }

    Column {
        id: mainColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.margins: Theme.pagePadding
        spacing: Theme.spacingLg

        Flow {
            width: parent.width
            spacing: Theme.spacingMd

            Rectangle {
                width: parent.width > 600 ? (parent.width - Theme.spacingMd * 3) / 4 : (parent.width - Theme.spacingMd) / 2
                height: 100
                color: Theme.surface
                radius: Theme.radiusMd

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Theme.spacingSm
                    spacing: Theme.spacingSm

                    Image {
                        width: 48
                        height: 48
                        source: "qrc:/qt/qml/DrugManage/rsc/medicine.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 60
                        spacing: 2

                        Text {
                            width: parent.width
                            height: 18
                            text: qsTr("药品总数")
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            fontSizeMode: Text.Fit
                            minimumPixelSize: 8
                            verticalAlignment: Text.AlignBottom
                        }

                        Text {
                            text: dashboardManager.totalMedicines
                            font.pixelSize: Theme.fontSubheading
                            font.bold: true
                            color: Theme.textPrimary
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width > 600 ? (parent.width - Theme.spacingMd * 3) / 4 : (parent.width - Theme.spacingMd) / 2
                height: 100
                color: Theme.surface
                radius: Theme.radiusMd

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Theme.spacingSm
                    spacing: Theme.spacingSm

                    Image {
                        width: 48
                        height: 48
                        source: "qrc:/qt/qml/DrugManage/rsc/warning.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 60
                        spacing: 2

                        Text {
                            width: parent.width
                            height: 18
                            text: qsTr("已过期")
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            fontSizeMode: Text.Fit
                            minimumPixelSize: 8
                            verticalAlignment: Text.AlignBottom
                        }

                        Text {
                            text: dashboardManager.expired
                            font.pixelSize: Theme.fontSubheading
                            font.bold: true
                            color: dashboardManager.expired > 0 ? Theme.error : Theme.textPrimary
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width > 600 ? (parent.width - Theme.spacingMd * 3) / 4 : (parent.width - Theme.spacingMd) / 2
                height: 100
                color: Theme.surface
                radius: Theme.radiusMd

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Theme.spacingSm
                    spacing: Theme.spacingSm

                    Image {
                        width: 48
                        height: 48
                        source: "qrc:/qt/qml/DrugManage/rsc/time.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 60
                        spacing: 2

                        Text {
                            width: parent.width
                            height: 18
                            text: qsTr("今日提醒")
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            fontSizeMode: Text.Fit
                            minimumPixelSize: 8
                            verticalAlignment: Text.AlignBottom
                        }

                        Text {
                            text: dashboardManager.todayReminders
                            font.pixelSize: Theme.fontSubheading
                            font.bold: true
                            color: Theme.textPrimary
                        }
                    }
                }
            }
            Connections {
                target: medicineManager   // 确保 medicineManager 已在上下文中注册
                onLanguageChanged: {
                    // 语言变化时，强制刷新所有依赖语言的界面数据
                    refreshCategories()
                    refreshTrend()
                    refreshReminders()
                    dashboardManager.refreshStats()  // 刷新顶部统计卡片
                }
            }
            Rectangle {
                width: parent.width > 600 ? (parent.width - Theme.spacingMd * 3) / 4 : (parent.width - Theme.spacingMd) / 2
                height: 100
                color: Theme.surface
                radius: Theme.radiusMd

                Row {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Theme.spacingSm
                    spacing: Theme.spacingSm

                    Image {
                        width: 48
                        height: 48
                        source: "qrc:/qt/qml/DrugManage/rsc/data.svg"
                        fillMode: Image.PreserveAspectFit
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 60
                        spacing: 2

                        Text {
                            width: parent.width
                            height: 18
                            text: qsTr("库存不足")
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            fontSizeMode: Text.Fit
                            minimumPixelSize: 8
                            verticalAlignment: Text.AlignBottom
                        }

                        Text {
                            text: dashboardManager.lowStock
                            font.pixelSize: Theme.fontSubheading
                            font.bold: true
                            color: Theme.textPrimary
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 220
            color: Theme.surface
            radius: Theme.radiusMd

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spacingMd
                spacing: Theme.spacingSm

                Text {
                    width: parent.width
                    height: 24
                    text: qsTr("药品数量分布")
                    font.pixelSize: Theme.fontSubheading
                    font.bold: true
                    color: Theme.textPrimary
                    fontSizeMode: Text.Fit
                    minimumPixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                }

                Row {
                    width: parent.width
                    height: 30
                    spacing: Theme.spacingSm

                    Rectangle {
                        width: 4
                        height: parent.height
                        color: Theme.primary
                        radius: 2
                    }

                    Text {
                        width: parent.width - 80
                        text: qsTr("药品名称")
                        font.pixelSize: Theme.fontBody
                        font.bold: true
                        color: Theme.textPrimary
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        width: 60
                        text: qsTr("数量")
                        font.pixelSize: Theme.fontBody
                        font.bold: true
                        color: Theme.textPrimary
                        horizontalAlignment: Text.AlignRight
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                ListView {
                    width: parent.width
                    height: 130
                    model: categoriesModel
                    spacing: 2
                    clip: true

                    delegate: Row {
                        width: ListView.view.width
                        height: 36
                        spacing: Theme.spacingSm

                        Rectangle {
                            width: 4
                            height: parent.height
                            color: Theme.chartColors[index % Theme.chartColors.length]
                            radius: 2
                        }

                        Text {
                            width: parent.width - 80
                            text: model.name
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            width: 60
                            height: 22
                            radius: Theme.radiusSm
                            color: Theme.chartBgColors[index % Theme.chartBgColors.length]
                            anchors.verticalCenter: parent.verticalCenter

                            Text {
                                anchors.centerIn: parent
                                text: model.count
                                font.pixelSize: Theme.fontCaption
                                font.bold: true
                                color: Theme.textPrimary
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 220
            color: Theme.surface
            radius: Theme.radiusMd

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spacingMd
                spacing: Theme.spacingSm

                Text {
                    width: parent.width
                    height: 24
                    text: qsTr("近3个月用药趋势")
                    font.pixelSize: Theme.fontSubheading
                    font.bold: true
                    color: Theme.textPrimary
                    fontSizeMode: Text.Fit
                    //minimumPixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                }

                ListView {
                    width: parent.width
                    height: 150
                    model: trendModel
                    spacing: Theme.spacingXs
                    clip: true

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 40
                        color: Theme.background
                        radius: Theme.radiusSm

                        Row {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: Theme.spacingSm
                            spacing: Theme.spacingMd

                            Text {
                                width: 80
                                text: model.month.substring(5, 7) + qsTr("月")
                                font.pixelSize: Theme.fontBody
                                color: Theme.textSecondary
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Rectangle {
                                width: parent.width - 140
                                height: 8
                                radius: 4
                                color: Theme.divider
                                anchors.verticalCenter: parent.verticalCenter

                                Rectangle {
                                    width: {
                                        const maxVal = Math.max(10, getMaxTrendCount())
                                        return (parent.width * model.count / maxVal)
                                    }
                                    height: parent.height
                                    radius: 4
                                    color: Theme.primary
                                }
                            }

                            Text {
                                width: 40
                                text: model.count + qsTr("次")
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textPrimary
                                horizontalAlignment: Text.AlignRight
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 280
            color: Theme.surface
            radius: Theme.radiusMd

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spacingMd
                spacing: Theme.spacingSm

                Row {
                    width: parent.width
                    spacing: Theme.spacingXs

                    Text {
                        width: Math.min(implicitWidth, parent.width - 60)
                        height: 24
                        text: qsTr("今日提醒")
                        font.pixelSize: Theme.fontSubheading
                        font.bold: true
                        color: Theme.textPrimary
                        fontSizeMode: Text.Fit
                        minimumPixelSize: 12
                        verticalAlignment: Text.AlignVCenter
                    }

                    Text {
                        text: "(" + (dashboardManager.todayReminders > 0 ? dashboardManager.todayReminders : qsTr("无")) + ")"
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textSecondary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                ListView {
                    width: parent.width
                    height: 200
                    model: remindersModel
                    spacing: Theme.spacingXs
                    clip: true

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 60
                        color: Theme.background
                        radius: Theme.radiusSm

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                // 如果药品已被删除，直接弹出警告，不允许服用
                                if (!model.medicineExists) {
                                    warningDialog.message = qsTr("请先添加药品")
                                    warningDialog.open()
                                    return
                                }
                                if (model.status === "pending" && (model.outOfStock || model.expired)) {
                                    var warnMsg = model.expired ? qsTr("药品过期") : qsTr("数量不足")
                                    warningDialog.message = warnMsg
                                    warningDialog.open()
                                } else {
                                    selectedReminder = {
                                        id: model.id,
                                        medicineName: model.medicineName,
                                        status: model.status,
                                        outOfStock: model.outOfStock,
                                        expired: model.expired,
                                        medicineExists: model.medicineExists
                                    }
                                    takeMedicineDialog.open()
                                }
                            }
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: Theme.spacingSm
                            spacing: Theme.spacingSm

                            Rectangle {
                                id: timeBlockRect
                                width: 50
                                height: 40
                                radius: Theme.radiusSm
                                color: Theme.primaryLight

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 2

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: model.time.substring(0, 5)
                                        font.pixelSize: Theme.fontCaption
                                        font.bold: true
                                        color: Theme.textOnPrimary
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: qsTr("时间")
                                        font.pixelSize: Theme.fontCaption
                                        color: Theme.textOnPrimary
                                    }
                                }
                            }

                            Column {
                                width: parent.width - timeBlockRect.width - actionButtonRect.width - 2 * parent.spacing
                                spacing: 4

                                Text {
                                    text: model.medicineName + (model.medicineExists ? "" : qsTr("(药品已删除)"))
                                    font.pixelSize: Theme.fontBody
                                    color: model.medicineExists ? Theme.textPrimary : Theme.textSecondary
                                    font.bold: true
                                    elide: Text.ElideRight
                                    width: parent.width
                                }

                                Text {
                                    text: (model.memberName === "我" ? qsTr("我") : model.memberName) + " · " + model.dosage
                                    font.pixelSize: Theme.fontCaption
                                    color: model.medicineExists ? Theme.textSecondary : Theme.textSecondary
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                            }

                            Rectangle {
                                id: actionButtonRect
                                width: Math.max(96, takeBtnText.implicitWidth + Theme.spacingMd)
                                height: 28
                                radius: Theme.radiusSm
                                color: {
                                    if (!model.medicineExists)
                                        return Theme.error
                                    if (model.status === "taken")
                                        return Theme.primary
                                    if (model.expired || model.outOfStock)
                                        return "#FFCDD2"
                                    return Theme.warning
                                }

                                Text {
                                    id: takeBtnText
                                    anchors.centerIn: parent
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    wrapMode: Text.NoWrap
                                    text: {
                                        if (!model.medicineExists)
                                            return qsTr("请先添加")
                                        if (model.status === "taken")
                                            return qsTr("已服用")
                                        if (model.expired)
                                            return qsTr("药品过期")
                                        if (model.outOfStock)
                                            return qsTr("数量不足")
                                        return qsTr("服用")
                                    }
                                    font.pixelSize: Theme.fontCaption
                                    color: {
                                        if (!model.medicineExists)
                                            return Theme.white
                                        if (model.status === "taken")
                                            return Theme.white
                                        if (model.expired || model.outOfStock)
                                            return Theme.errorDark
                                        return Theme.white
                                    }
                                }
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: Theme.spacingLg
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            dashboardManager.refreshStats()
            refreshCategories()
            refreshTrend()
            refreshReminders()
        }
    }

    function getMaxTrendCount() {
        let max = 0
        for (let i = 0; i < trendModel.count; i++) {
            const count = trendModel.get(i).count
            if (count > max) max = count
        }
        return max > 0 ? max : 10
    }
}
