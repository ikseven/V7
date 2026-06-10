import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DrugManage

Dialog {
    id: root

    enum Mode {
        Add,    // 添加模式
        Edit    // 编辑模式
    }

    property int mode: AddEditMedicineDialog.Mode.Add
    property int inventoryId: -1

    // 输入字段
    property string barcode: ""
    property string medicineName: ""
    property string symptoms: ""  // 适用症状
    property string usageInstruction: ""  // 服用说明
    property date selectedDate: new Date()
    property int quantity: 1

    // 多语言字段（保留，但不用于UI）
    property string medicineNameEn: ""
    property string medicineNameRu: ""
    property string symptomsEn: ""
    property string symptomsRu: ""
    property string usageInstructionEn: ""
    property string usageInstructionRu: ""

    // 信号
    signal confirmed(string barcode, string name, string symptoms, string usageInstruction,
                     string expiryDate, int quantity,
                     string nameEn, string nameRu, string symptomsEn, string symptomsRu,
                     string usageInstructionEn, string usageInstructionRu)

    title: mode === AddEditMedicineDialog.Mode.Add ? qsTr("添加药品") : qsTr("编辑药品")
    modal: true
    anchors.centerIn: parent
    // 宽度和高度随缩放因子调整
    width: Math.min(parent.width * 0.9, 500 * Theme.scaleFactor)
    height: Math.min(parent.height * 0.85,
                     (contentColumn.implicitHeight + (header ? header.height : 0) + (footer ? footer.implicitHeight : 0) + Theme.spacingLg))
    dim: true

    // 标题栏（动态高度）
    header: Rectangle {
        height: Theme.navBarHeight
        color: Theme.primary
        width: parent.width
        radius: 0
        topLeftRadius: Theme.radiusLg
        topRightRadius: Theme.radiusLg

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacingMd

            Text {
                text: root.title
                font.pixelSize: Theme.fontTitle
                font.bold: true
                color: Theme.textOnPrimary
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            // 关闭按钮（可选）
            Button {
                implicitWidth: Theme.buttonWidthSmall
                implicitHeight: Theme.buttonHeightSmall
                background: Rectangle {
                    color: parent.pressed ? Theme.primaryLight : "transparent"
                    radius: Theme.buttonWidthSmall / 2
                }
                icon.source: "qrc:/qt/qml/DrugManage/rsc/close.svg"
                icon.width: Theme.iconSizeMedium
                icon.height: Theme.iconSizeMedium
                icon.color: Theme.textOnPrimary
                onClicked: root.close()
            }
        }
    }

    // 背景圆角
    background: Rectangle {
        color: Theme.surface
        radius: 0
        topLeftRadius: Theme.radiusLg
        topRightRadius: Theme.radiusLg
        border.color: Theme.divider
        border.width: 1
    }

    // 可滚动内容区域
    contentItem: ScrollView {
        clip: true
        contentWidth: availableWidth
        contentHeight: contentColumn.implicitHeight

        ColumnLayout {
            id: contentColumn
            width: parent.width
            spacing: Theme.spacingMd

            // 条形码行
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Label {
                    text: qsTr("条形码:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    Layout.preferredWidth: 80 * Theme.scaleFactor
                }

                TextField {
                    id: barcodeField
                    Layout.fillWidth: true
                    placeholderText: {
                        if (Qt.platform.os === "android") {
                            return root.barcode !== "" ? root.barcode : qsTr("请使用扫描功能获取条形码")
                        } else {
                            return qsTr("手动输入条形码")
                        }
                    }
                    text: root.barcode
                    readOnly: Qt.platform.os === "android" && root.barcode !== ""
                    onTextChanged: root.barcode = text
                    font.pixelSize: Theme.fontBody

                    background: Rectangle {
                        color: Theme.inputBackground
                        radius: Theme.radiusSm
                        border.color: barcodeField.readOnly ? Theme.divider : (barcodeField.activeFocus ? Theme.primary : Theme.divider)
                        border.width: 1
                    }
                }
            }

            // 药品名称（必填）
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Label {
                    text: qsTr("药品名称:")
                    font.pixelSize: Theme.fontBody
                    color: barcodeField.readOnly ? Theme.error : Theme.textSecondary
                    Layout.preferredWidth: 80 * Theme.scaleFactor

                    Text {
                        text: " *"
                        color: Theme.error
                        font.pixelSize: Theme.fontBody
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                TextField {
                    id: nameField
                    Layout.fillWidth: true
                    placeholderText: qsTr("请输入药品名称")
                    text: root.medicineName
                    font.pixelSize: Theme.fontBody
                    onTextChanged: root.medicineName = text

                    background: Rectangle {
                        color: Theme.inputBackground
                        radius: Theme.radiusSm
                        border.color: nameField.activeFocus ? Theme.primary : Theme.divider
                        border.width: 1
                    }
                }
            }

            // 过期日期（必填）
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Label {
                    text: qsTr("过期日期:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    Layout.preferredWidth: 80 * Theme.scaleFactor

                    Text {
                        text: " *"
                        color: Theme.error
                        font.pixelSize: Theme.fontBody
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                TextField {
                    id: expiryDateField
                    Layout.fillWidth: true
                    placeholderText: qsTr("选择过期日期")
                    text: {
                        if (root.selectedDate && root.selectedDate.getFullYear) {
                            return root.selectedDate.getFullYear() + "-" +
                                   String(root.selectedDate.getMonth() + 1).padStart(2, '0') + "-" +
                                   String(root.selectedDate.getDate()).padStart(2, '0')
                        }
                        return qsTr("选择过期日期")
                    }
                    readOnly: true
                    font.pixelSize: Theme.fontBody

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.openDatePicker()
                    }

                    background: Rectangle {
                        color: Theme.inputBackground
                        radius: Theme.radiusSm
                        border.color: Theme.primary
                        border.width: 1
                    }
                }
            }

            // 数量（必填）
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Label {
                    text: qsTr("数量:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    Layout.preferredWidth: 80 * Theme.scaleFactor

                    Text {
                        text: " *"
                        color: Theme.error
                        font.pixelSize: Theme.fontBody
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                TextField {
                    id: quantityField
                    Layout.fillWidth: true
                    placeholderText: qsTr("请输入数量")
                    text: root.quantity.toString()
                    validator: IntValidator { bottom: 1; top: 9999 }
                    font.pixelSize: Theme.fontBody
                    onTextChanged: {
                        if (text !== "") root.quantity = parseInt(text)
                    }

                    background: Rectangle {
                        color: Theme.inputBackground
                        radius: Theme.radiusSm
                        border.color: quantityField.activeFocus ? Theme.primary : Theme.divider
                        border.width: 1
                    }
                }
            }

            // 适用症状（多行）
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd
                Layout.alignment: Qt.AlignTop

                Label {
                    text: qsTr("适用症状:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    Layout.preferredWidth: 80 * Theme.scaleFactor
                    Layout.alignment: Qt.AlignTop
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80 * Theme.scaleFactor
                    color: Theme.inputBackground
                    radius: Theme.radiusSm
                    border.color: symptomsField.activeFocus ? Theme.primary : Theme.divider
                    border.width: 1

                    ScrollView {
                        anchors.fill: parent
                        anchors.margins: 4 * Theme.scaleFactor
                        clip: true
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                        TextArea {
                            id: symptomsField
                            placeholderText: qsTr("请输入适用症状（选填）")
                            text: root.symptoms
                            wrapMode: TextArea.Wrap
                            selectByMouse: true
                            font.pixelSize: Theme.fontBody
                            onTextChanged: root.symptoms = text
                            background: Item {}
                        }
                    }
                }
            }

            // 服用说明（多行）
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd
                Layout.alignment: Qt.AlignTop

                Label {
                    text: qsTr("服用说明:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    Layout.preferredWidth: 80 * Theme.scaleFactor
                    Layout.alignment: Qt.AlignTop
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80 * Theme.scaleFactor
                    color: Theme.inputBackground
                    radius: Theme.radiusSm
                    border.color: usageInstructionField.activeFocus ? Theme.primary : Theme.divider
                    border.width: 1

                    ScrollView {
                        anchors.fill: parent
                        anchors.margins: 4 * Theme.scaleFactor
                        clip: true
                        ScrollBar.vertical.policy: ScrollBar.AsNeeded

                        TextArea {
                            id: usageInstructionField
                            placeholderText: qsTr("请输入服用说明（选填）")
                            text: root.usageInstruction
                            wrapMode: TextArea.Wrap
                            selectByMouse: true
                            font.pixelSize: Theme.fontBody
                            onTextChanged: root.usageInstruction = text
                            background: Item {}
                        }
                    }
                }
            }

            // 错误提示
            Label {
                id: errorText
                Layout.fillWidth: true
                visible: false
                color: Theme.error
                font.pixelSize: Theme.fontCaption
                wrapMode: Text.WordWrap
            }
        }
    }

    // 底部按钮栏
    footer: Rectangle {
        color: Theme.surface
        width: parent.width
        height: undefined
        implicitHeight: rowBtns.implicitHeight + Theme.spacingLg

        Row {
            id: rowBtns
            spacing: Theme.spacingMd
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter

            // 保存按钮
            Rectangle {
                width: Theme.buttonWidthStandard
                height: Theme.buttonHeightStandard
                radius: Theme.radiusSm
                color: mouseAreaSave.containsMouse ? Theme.primary : Theme.info

                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: qsTr("保存")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textOnPrimary
                    font.bold: true
                }

                MouseArea {
                    id: mouseAreaSave
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (!validateInput()) return
                        saveAll()
                    }
                }
            }

            // 取消按钮
            Rectangle {
                width: Theme.buttonWidthStandard
                height: Theme.buttonHeightStandard
                radius: Theme.radiusSm
                color: mouseAreaCancel.containsMouse ? Theme.background : Theme.surface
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
                    id: mouseAreaCancel
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.close()
                }
            }
        }
    }

    // ---------- 业务逻辑 ----------
    function validateInput() {
        if (root.medicineName.trim() === "") {
            errorText.text = qsTr("请输入药品名称")
            errorText.visible = true
            return false
        }

        if (expiryDateField.text === "" || expiryDateField.text === qsTr("选择过期日期")) {
            errorText.text = qsTr("请选择过期日期")
            errorText.visible = true
            return false
        }

        if (quantityField.text === "" || parseInt(quantityField.text) <= 0) {
            errorText.text = qsTr("请输入有效的数量")
            errorText.visible = true
            return false
        }

        errorText.visible = false
        return true
    }

    function saveAll() {
        var dateToSave = root.selectedDate
        if (typeof dateToSave === "string") {
            dateToSave = new Date(dateToSave)
        }
        var expiryDateStr = dateToSave.getFullYear() + "-" +
            String(dateToSave.getMonth() + 1).padStart(2, '0') + "-" +
            String(dateToSave.getDate()).padStart(2, '0')

        root.confirmed(
            root.barcode,
            root.medicineName,
            root.symptoms,
            root.usageInstruction,
            expiryDateStr,
            parseInt(quantityField.text),
            "", "", "", "", "", ""
        )
        root.accept()
    }

    function clearForm() {
        root.barcode = ""
        root.medicineName = ""
        root.symptoms = ""
        root.usageInstruction = ""
        root.selectedDate = new Date()
        quantityField.text = "1"
        errorText.visible = false
    }

    function loadEditData(data) {
        root.barcode = data.barcode || ""
        root.medicineName = data.name || ""
        root.symptoms = data.symptoms || ""
        root.usageInstruction = data.usageInstruction || ""
        root.selectedDate = new Date(data.expiryDate)
        quantityField.text = data.quantity ? data.quantity.toString() : "1"
        errorText.visible = false
    }

    // 日期选择对话框（适配缩放）
    Dialog {
        id: datePickerDialog
        property date selectedDate: new Date()
        property int targetYear: 0
        property int targetMonth: 0
        property int targetDay: 0

        title: qsTr("选择过期日期")
        modal: true
        standardButtons: Dialog.Cancel | Dialog.Ok
        anchors.centerIn: parent
        z: 10000
        width: Math.min(parent.width * 0.9, 400 * Theme.scaleFactor)
        padding: Theme.spacingLg
        dim: true

        contentItem: Column {
            spacing: Theme.spacingMd

            Row {
                spacing: Theme.spacingSm
                width: parent.width
                Text {
                    text: qsTr("年:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    anchors.verticalCenter: parent.verticalCenter
                }
                SpinBox {
                    id: yearSpin
                    from: 2024
                    to: 2100
                    value: new Date().getFullYear() + 1
                    implicitHeight: Theme.buttonHeightStandard
                    font.pixelSize: Theme.fontBody
                    onValueChanged: datePickerDialog.targetYear = value
                }
            }

            Row {
                spacing: Theme.spacingSm
                width: parent.width
                Text {
                    text: qsTr("月:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    anchors.verticalCenter: parent.verticalCenter
                }
                SpinBox {
                    id: monthSpin
                    from: 1
                    to: 12
                    value: new Date().getMonth() + 1
                    implicitHeight: Theme.buttonHeightStandard
                    font.pixelSize: Theme.fontBody
                    onValueChanged: datePickerDialog.targetMonth = value
                }
            }

            Row {
                spacing: Theme.spacingSm
                width: parent.width
                Text {
                    text: qsTr("日:")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                    anchors.verticalCenter: parent.verticalCenter
                }
                SpinBox {
                    id: daySpin
                    from: 1
                    to: 31
                    value: new Date().getDate()
                    implicitHeight: Theme.buttonHeightStandard
                    font.pixelSize: Theme.fontBody
                    onValueChanged: datePickerDialog.targetDay = value
                }
            }
        }

        onAccepted: {
            var newDate = new Date(targetYear, targetMonth - 1, targetDay)
            var formattedDate = newDate.getFullYear() + "-" +
                                String(newDate.getMonth() + 1).padStart(2, '0') + "-" +
                                String(newDate.getDate()).padStart(2, '0')
            expiryDateField.text = formattedDate
            root.selectedDate = newDate
        }

        Component.onCompleted: {
            targetYear = yearSpin.value
            targetMonth = monthSpin.value
            targetDay = daySpin.value
            selectedDate = new Date(targetYear, targetMonth - 1, targetDay)
        }
    }

    function openDatePicker() {
        const today = new Date()
        today.setDate(today.getDate() + 30)
        datePickerDialog.targetYear = today.getFullYear()
        datePickerDialog.targetMonth = today.getMonth() + 1
        datePickerDialog.targetDay = today.getDate()
        yearSpin.value = today.getFullYear()
        monthSpin.value = today.getMonth() + 1
        daySpin.value = today.getDate()
        datePickerDialog.open()
    }

    onOpened: {
        nameField.forceActiveFocus()
        if (mode === AddEditMedicineDialog.Mode.Add && barcode === "") {
            nameField.focus = true
        }
    }
}
