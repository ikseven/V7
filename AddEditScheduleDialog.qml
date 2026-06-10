import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import DrugManage

Dialog {
    id: root

    property int mode: 0 // 0: Add, 1: Edit
    property int scheduleId: -1

    property var familyMembers: []
    property var medicines: []

    // 与数据库一致，始终存中文键；界面用 qsTr
    readonly property var frequencyKeys: ["每天", "每周", "每两天", "仅一次"]

    title: mode === 0 ? qsTr("添加用药计划") : qsTr("编辑用药计划")
    modal: true
    dim: true
    anchors.centerIn: Overlay.overlay

    // 宽度随缩放因子变化
    width: Math.min(parent.width * 0.95, 640 * Theme.scaleFactor)
    padding: 0

    header: Rectangle {
        height: Theme.navBarHeight          // 动态高度
        color: Theme.primary
        width: parent.width
        radius: 0
        topLeftRadius: Theme.radiusLg
        topRightRadius: Theme.radiusLg

        Text {
            anchors.centerIn: parent
            text: root.title
            font.pixelSize: Theme.fontTitle
            color: Theme.textOnPrimary
            font.bold: true
            elide: Text.ElideRight
        }
    }

    background: Rectangle {
        color: Theme.surface
        radius: 0
        topLeftRadius: Theme.radiusLg
        topRightRadius: Theme.radiusLg
        bottomLeftRadius: Theme.radiusLg
        bottomRightRadius: Theme.radiusLg
        border.color: Theme.divider
        border.width: 1
    }

    contentItem: ScrollView {
        id: scheduleScroll
        clip: false
        ScrollBar.vertical.policy: ScrollBar.AsNeeded
        contentWidth: availableWidth
        leftPadding: Theme.spacingMd
        rightPadding: Theme.spacingMd
        topPadding: Theme.spacingMd
        bottomPadding: Theme.spacingSm
        // 最大高度随缩放因子调整
        implicitHeight: Math.min(
            formColumn.implicitHeight + topPadding + bottomPadding,
            Overlay.overlay && Overlay.overlay.height > 0 ? Overlay.overlay.height * 0.78 : 620 * Theme.scaleFactor)

        Column {
            id: formColumn
            width: Math.max(scheduleScroll.availableWidth,
                            root.width - 2 * Theme.spacingMd)
            spacing: Theme.spacingMd

            // 选择家庭成员
            Column {
                width: parent.width
                spacing: Theme.spacingXs
                Text { width: parent.width; text: qsTr("选择家庭成员"); font.pixelSize: Theme.fontBody; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                ComboBox {
                    id: memberCombo
                    width: parent.width
                    height: Theme.buttonHeightStandard          // 动态高度
                    font.pixelSize: Theme.fontBody
                    textRole: "name"
                    model: familyMembers
                    displayText: currentIndex >= 0 ? root.memberDisplayName(familyMembers[currentIndex].name) : ""
                    delegate: ItemDelegate {
                        width: memberCombo.width
                        text: root.memberDisplayName(modelData.name)
                        font.pixelSize: Theme.fontBody
                    }
                }
            }

            // 选择药品
            Column {
                width: parent.width
                spacing: Theme.spacingXs
                Text { width: parent.width; text: qsTr("选择药品"); font.pixelSize: Theme.fontBody; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                ComboBox {
                    id: medicineCombo
                    width: parent.width
                    height: Theme.buttonHeightStandard
                    font.pixelSize: Theme.fontBody
                    textRole: "name"
                    model: medicines
                    delegate: ItemDelegate {
                        width: medicineCombo.width
                        text: modelData.name
                        font.pixelSize: Theme.fontBody
                    }
                }
            }

            // 提醒时间
            Column {
                width: parent.width
                spacing: Theme.spacingXs
                Text { width: parent.width; text: qsTr("提醒时间 (HH:mm)"); font.pixelSize: Theme.fontBody; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                RowLayout {
                    width: parent.width
                    SpinBox {
                        id: hourSpin
                        Layout.fillWidth: true
                        from: 0
                        to: 23
                        value: 8
                        editable: true
                        font.pixelSize: Theme.fontBody
                        implicitHeight: Theme.buttonHeightStandard
                    }
                    Text { text: ":"; font.pixelSize: Theme.fontBody }
                    SpinBox {
                        id: minSpin
                        Layout.fillWidth: true
                        from: 0
                        to: 59
                        value: 0
                        editable: true
                        font.pixelSize: Theme.fontBody
                        implicitHeight: Theme.buttonHeightStandard
                    }
                }
            }

            // 频率
            Column {
                width: parent.width
                spacing: Theme.spacingXs
                Text { width: parent.width; text: qsTr("频率"); font.pixelSize: Theme.fontBody; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                ComboBox {
                    id: freqCombo
                    width: parent.width
                    height: Theme.buttonHeightStandard
                    font.pixelSize: Theme.fontBody
                    model: [qsTr("每天"), qsTr("每周"), qsTr("每两天"), qsTr("仅一次")]
                    delegate: ItemDelegate {
                        width: freqCombo.width
                        text: modelData
                        font.pixelSize: Theme.fontBody
                    }
                }
            }

            // 剂量
            Column {
                width: parent.width
                spacing: Theme.spacingXs
                Text { width: parent.width; text: qsTr("剂量 (如: 1片)"); font.pixelSize: Theme.fontBody; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                TextField {
                    id: dosageField
                    width: parent.width
                    placeholderText: qsTr("请输入剂量")
                    font.pixelSize: Theme.fontBody
                    background: Rectangle {
                        color: Theme.inputBackground
                        radius: Theme.radiusSm
                        border.color: Theme.divider
                        border.width: 1
                    }
                }
            }

            Text {
                width: parent.width
                visible: familyMembers.length === 0 || medicines.length === 0
                text: familyMembers.length === 0 ? qsTr("请先添加家庭成员") : qsTr("请先添加药品库存")
                color: Theme.error
                font.pixelSize: Theme.fontCaption
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }

    // 确保下拉弹出窗宽度随 ComboBox 缩放
    Binding {
        target: memberCombo.popup
        property: "width"
        value: memberCombo.width
        restoreMode: Binding.RestoreNone
    }
    Binding {
        target: medicineCombo.popup
        property: "width"
        value: medicineCombo.width
        restoreMode: Binding.RestoreNone
    }
    Binding {
        target: freqCombo.popup
        property: "width"
        value: freqCombo.width
        restoreMode: Binding.RestoreNone
    }

    footer: Rectangle {
        color: Theme.surface
        width: parent.width
        implicitHeight: row.implicitHeight + Theme.spacingLg

        Row {
            id: row
            spacing: Theme.spacingMd
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter

            // 确定按钮
            Rectangle {
               implicitWidth: Math.max(Theme.buttonWidthStandard, 80)
                height: Theme.buttonHeightStandard
                radius: Theme.radiusSm
                color: okMouse.containsMouse ? Theme.primary : Theme.info

                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: qsTr("确定")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textOnPrimary
                    font.bold: true
                }

                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.accept()
                }
            }

            // 取消按钮
            Rectangle {
                width: Theme.buttonWidthStandard
                height: Theme.buttonHeightStandard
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
                    onClicked: root.reject()
                }
            }
        }
    }

    onAccepted: {
            console.log("AddEditScheduleDialog onAccepted triggered")

            if (memberCombo.currentIndex < 0 || medicineCombo.currentIndex < 0) {
                console.error("未选择家庭成员或药品")
                return
            }

            var time = (hourSpin.value < 10 ? "0" : "") + hourSpin.value + ":" + (minSpin.value < 10 ? "0" : "") + minSpin.value

            var selectedMember = familyMembers[memberCombo.currentIndex]
            var selectedMedicine = medicines[medicineCombo.currentIndex]

            if (!selectedMember || !selectedMedicine) {
                console.error("选择的对象无效")
                return
            }

            var memberId = selectedMember.id
            var inventoryId = selectedMedicine.id
            var startDate = new Date().toISOString().split('T')[0]

            console.log("准备添加/更新计划: memberId=" + memberId + ", inventoryId=" + inventoryId + ", time=" + time)

            var freqKey = root.frequencyKeys[freqCombo.currentIndex]

            if (mode === 0) {
                var newId = reminderManager.addSchedule(memberId, inventoryId, time, freqKey, dosageField.text, startDate)
                console.log("addSchedule 返回 ID:", newId)
            } else {
                var success = reminderManager.updateSchedule(scheduleId, memberId, inventoryId, time, freqKey, dosageField.text, startDate)
                console.log("updateSchedule 返回:", success)
            }
        }

    function normalizeFrequencyKey(f) {
        if (!f)
            return "每天"
        for (var i = 0; i < root.frequencyKeys.length; ++i) {
            var k = root.frequencyKeys[i]
            if (f === k)
                return k
            if (f === qsTr(k))
                return k
        }
        return "每天"
    }

    function findFrequencyIndex(f) {
        var n = normalizeFrequencyKey(f)
        var idx = root.frequencyKeys.indexOf(n)
        return idx >= 0 ? idx : 0
    }

    function openForAdd() {
        mode = 0
        scheduleId = -1
        familyMembers = familyMemberManager.getAllMembers()
        medicines = medicineManager.getAllMedicines()
        dosageField.text = ""
        freqCombo.currentIndex = 0
        open()
    }

    function openForEdit(data) {
        mode = 1
        scheduleId = data.id
        familyMembers = familyMemberManager.getAllMembers()
        medicines = medicineManager.getAllMedicines()

        for (var i = 0; i < familyMembers.length; i++) {
            if (familyMembers[i].id === data.memberId) {
                memberCombo.currentIndex = i
                break
            }
        }
        for (var j = 0; j < medicines.length; j++) {
            if (medicines[j].id === data.inventoryId) {
                medicineCombo.currentIndex = j
                break
            }
        }

        var timeParts = data.time.split(":")
        hourSpin.value = parseInt(timeParts[0])
        minSpin.value = parseInt(timeParts[1])
        dosageField.text = data.dosage

        freqCombo.currentIndex = findFrequencyIndex(data.frequency)

        open()
    }

    function memberDisplayName(name) {
        return name === "我" ? qsTr("我") : name
    }
}
