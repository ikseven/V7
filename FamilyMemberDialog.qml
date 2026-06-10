import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DrugManage

Dialog {
    id: root

    enum Mode {
        Add,
        Edit
    }

    property int mode: FamilyMemberDialog.Mode.Add
    property int memberId: -1
    property var familyMemberManager: null

    property string name: ""
    property string gender: "男"
    property int age: 0
    property string allergies: ""
    property string medicalHistory: ""
    property string relationship: "其他"

    // 与数据库一致，始终使用中文键；界面文案用 qsTr
    readonly property var genderKeys: ["男", "女"]
    readonly property var relationshipKeys: ["本人", "父母", "亲戚", "朋友", "其他"]

    title: mode === FamilyMemberDialog.Mode.Add ? qsTr("添加家庭成员") : qsTr("编辑家庭成员")
    modal: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(parent.width * 0.9, 500)
    height: Math.min(parent.height * 0.9, contentColumn.implicitHeight + 150)

    // 自定义绿色标题栏（顶部圆角）
    header: Rectangle {
        height: 56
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
            }

            // 关闭按钮（如果不需要可删除）
            Button {
                implicitWidth: 40
                implicitHeight: 40
                background: Rectangle {
                    color: parent.pressed ? Theme.primaryLight : "transparent"
                    radius: 20
                }
                icon.source: "qrc:/qt/qml/DrugManage/rsc/close.svg"
                icon.width: 24
                icon.height: 24
                icon.color: Theme.textOnPrimary
                onClicked: root.close()
            }
        }
    }

    // 背景：只顶部圆角，底部直角
    background: Rectangle {
        color: Theme.surface
        radius: 0
        topLeftRadius: Theme.radiusLg
        topRightRadius: Theme.radiusLg
        border.color: Theme.divider
        border.width: 1
    }

    contentItem: ScrollView {
        id: scrollView
        clip: true
        contentWidth: availableWidth
        contentHeight: contentColumn.implicitHeight

        ColumnLayout {
            id: contentColumn
            width: scrollView.availableWidth
            spacing: Theme.spacingMd

            // 姓名（必填）
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Text {
                    text: qsTr("姓名 *")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textPrimary
                    Layout.preferredWidth: 80
                }

                TextField {
                    id: nameField
                    Layout.fillWidth: true
                    placeholderText: qsTr("请输入姓名")
                    font.pixelSize: Theme.fontBody
                    text: root.name
                    onTextChanged: {
                        root.name = text
                        errorText.visible = false
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Text {
                    text: qsTr("性别")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textPrimary
                    Layout.preferredWidth: 80
                }

                ComboBox {
                    id: genderCombo
                    Layout.fillWidth: true
                    model: [qsTr("男"), qsTr("女")]
                    currentIndex: root.normalizeGenderKey(root.gender) === "女" ? 1 : 0
                    onActivated: function (index) {
                        root.gender = root.genderKeys[index]
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Text {
                    text: qsTr("年龄")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textPrimary
                    Layout.preferredWidth: 80
                }

                SpinBox {
                    id: ageSpinBox
                    Layout.fillWidth: true
                    from: 0
                    to: 150
                    value: root.age
                    onValueChanged: root.age = value
                }
            }

            // 过敏史
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Text {
                    text: qsTr("过敏史")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textPrimary
                    Layout.preferredWidth: 80
                }

                TextField {
                    id: allergiesField
                    Layout.fillWidth: true
                    placeholderText: qsTr("如：青霉素、花粉等（选填）")
                    font.pixelSize: Theme.fontBody
                    text: root.allergies
                    onTextChanged: root.allergies = text
                }
            }

            // 既往病史
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Text {
                    text: qsTr("既往病史")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textPrimary
                    Layout.preferredWidth: 80
                }

                TextField {
                    id: medicalHistoryField
                    Layout.fillWidth: true
                    placeholderText: qsTr("如：高血压、糖尿病等（选填）")
                    font.pixelSize: Theme.fontBody
                    text: root.medicalHistory
                    onTextChanged: root.medicalHistory = text
                }
            }

            // 与我的关系
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMd

                Text {
                    text: qsTr("与我的关系")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textPrimary
                    Layout.preferredWidth: 80
                }

                ComboBox {
                    id: relationshipCombo
                    Layout.fillWidth: true
                    model: [qsTr("本人"), qsTr("父母"), qsTr("亲戚"), qsTr("朋友"), qsTr("其他")]
                    currentIndex: root.findRelationshipIndex(root.relationship)
                    onActivated: function (index) {
                        root.relationship = root.relationshipKeys[index]
                    }
                }
            }

            // 错误提示
            Text {
                id: errorText
                Layout.fillWidth: true
                text: ""
                font.pixelSize: Theme.fontCaption
                color: Theme.error
                visible: false
                wrapMode: Text.WordWrap
                Layout.topMargin: Theme.spacingSm
            }
        }
    }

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

            // 确定按钮
            Rectangle {
                width: 100
                height: 40
                radius: Theme.radiusSm
                color: okMouse.containsMouse ? Theme.primary : Theme.info

                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: qsTr("保存")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textOnPrimary
                    font.bold: true
                }

                MouseArea {
                    id: okMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (validateForm()) {
                            saveMember()
                        }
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
                    onClicked: root.close()
                }
            }
        }
    }

    function validateForm() {
        if (nameField.text.trim() === "") {
            errorText.text = qsTr("请输入姓名")
            errorText.visible = true
            nameField.focus = true
            return false
        }

        if (ageSpinBox.value < 0 || ageSpinBox.value > 150) {
            errorText.text = qsTr("请输入有效的年龄")
            errorText.visible = true
            ageSpinBox.focus = true
            return false
        }

        errorText.visible = false
        return true
    }

    function saveMember() {
        if (mode === FamilyMemberDialog.Mode.Add) {
            familyMemberManager.addMember(name, gender, age, allergies, medicalHistory, relationship)
        } else {
            familyMemberManager.updateMember(memberId, name, gender, age, allergies, medicalHistory, relationship)
        }
        root.close()
    }

    function clearForm() {
        name = ""
        gender = "男"
        age = 0
        allergies = ""
        medicalHistory = ""
        relationship = "其他"

        nameField.text = ""
        ageSpinBox.value = 0
        allergiesField.text = ""
        medicalHistoryField.text = ""
        relationshipCombo.currentIndex = root.findRelationshipIndex("其他")
        errorText.visible = false
    }

    function normalizeGenderKey(g) {
        if (g === "女" || g === "Ж")
            return "女"
        return "男"
    }

    function normalizeRelationshipKey(r) {
        if (!r)
            return "其他"
        for (var i = 0; i < root.relationshipKeys.length; ++i) {
            var k = root.relationshipKeys[i]
            if (r === k)
                return k
            if (r === qsTr(k))
                return k
        }
        return "其他"
    }

    function findRelationshipIndex(rel) {
        var n = normalizeRelationshipKey(rel)
        var idx = root.relationshipKeys.indexOf(n)
        return idx >= 0 ? idx : 0
    }

    function loadEditData(memberData) {
        name = memberData.name || ""
        gender = normalizeGenderKey(memberData.gender || "男")
        age = memberData.age || 0
        allergies = memberData.allergies || ""
        medicalHistory = memberData.medicalHistory || ""
        relationship = normalizeRelationshipKey(memberData.relationship || "其他")

        nameField.text = name
        ageSpinBox.value = age
        allergiesField.text = allergies
        medicalHistoryField.text = medicalHistory
        errorText.visible = false
    }

    onOpened: {
        if (mode === FamilyMemberDialog.Mode.Add) {
            nameField.focus = true
        }
    }
}
