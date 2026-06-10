import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DrugManage
import "../components"


Item {
    id: root
    objectName: "familyMemberPage"

    property var familyMemberManager: null
    property var stackView: StackView.view
    property var memberList: []

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    SwipeBackHandler {
        enabled: true
        onSwipeBack: function() {
            if (stackView) {
                stackView.pop()
            }
        }
    }

    ScrollView {
        id: scrollView
        anchors.fill: parent
        anchors.bottomMargin: Theme.spacingMd
        clip: true

        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        Column {
            width: root.width
            spacing: 0

            Rectangle {
                width: parent.width
                height: 60
                color: Theme.primary

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingMd
                    anchors.rightMargin: Theme.spacingMd
                    spacing: Theme.spacingSm

                    Button {
                        id: backButton
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: Theme.buttonWidthSmall
                        implicitHeight: Theme.buttonHeightSmall

                        background: Rectangle {
                            color: parent.pressed ? Theme.primaryLight : Theme.transparent
                            radius: Theme.primary
                        }

                        icon.source: "qrc:/qt/qml/DrugManage/rsc/back.svg"
                        icon.width: Theme.iconSizeLarge
                        icon.height: Theme.iconSizeLarge

                        onClicked: {
                            if (stackView) {
                                stackView.pop()
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("家庭成员管理")
                        font.pixelSize: Theme.fontTitle
                        color: Theme.textOnPrimary
                        font.bold: true
                    }

                    Item { width: 40; height: 1 } // 占位
                }
            }

            // 成员列表
            Column {
                width: parent.width
                spacing: Theme.spacingSm
                topPadding: Theme.spacingSm

                Loader {
                    id: memberListLoader
                    width: parent.width
                    sourceComponent: memberListComponent
                }
            }
        }
    }

    Label {
        anchors.centerIn: parent
        visible: memberList.length === 0
        text: qsTr("暂无家庭成员点击右下角按钮添加")
        font.pixelSize: Theme.fontBody
        color: Theme.textSecondary
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Rectangle {
        id: fab
        z: 10000
        anchors.right: root.right
        anchors.bottom: root.bottom
        anchors.bottomMargin: Theme.spacingLg
        anchors.rightMargin: Theme.spacingLg
        width: Theme.fabSize
        height: Theme.fabSize
        radius: width / 2
        color: Theme.primary

        Text {
            anchors.centerIn: parent
            text: "+"
            font.pixelSize: Theme.fontDisplay
            color: Theme.textOnPrimary
            font.bold: true
        }

        MouseArea {
            id: fabMouseArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: openAddDialog()
        }

        Behavior on color {
            ColorAnimation { duration: 150 }
        }

        states: [
            State {
                name: "hovered"
                when: fabMouseArea.containsMouse
                PropertyChanges {
                    target: fab
                    color: Qt.darker(Theme.primary, 1.2)
                }
            },
            State {
                name: "pressed"
                when: fabMouseArea.pressed
                PropertyChanges {
                    target: fab
                    color: Qt.darker(Theme.primary, 1.4)
                }
            }
        ]
    }

    Component {
        id: memberListComponent

        Column {
            width: parent.width
            spacing: Theme.spacingSm

            Repeater {
                model: memberList.length

                delegate: Rectangle {
                    width: parent.width - Theme.pagePadding * 2
                    height: memberColumn.implicitHeight + Theme.spacingMd * 2
                    anchors.horizontalCenter: parent.horizontalCenter

                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: Theme.divider
                    border.width: 1

                    ColumnLayout {
                        id: memberColumn
                        anchors.fill: parent
                        anchors.margins: Theme.spacingMd
                        spacing: Theme.spacingSm

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingSm
                            Layout.alignment: Qt.AlignTop

                            Image {
                                source: root.normalizeGenderKey(memberList[index].gender) === "女" ? "qrc:/qt/qml/DrugManage/rsc/woman.png" : "qrc:/qt/qml/DrugManage/rsc/man.png"
                                Layout.preferredWidth: Theme.iconSizeMedium
                                Layout.preferredHeight: Theme.iconSizeMedium
                                fillMode: Image.PreserveAspectFit
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: root.memberDisplayName(memberList[index].name) || qsTr("未知")
                                    font.pixelSize: Theme.fontSubheading
                                    font.bold: true
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                }

                                RowLayout {
                                    spacing: Theme.spacingSm
                                    Layout.fillWidth: true

                                    Text {
                                        text: root.genderDisplayText(memberList[index].gender) + " · " + (memberList[index].age || 0) + qsTr("岁")
                                        font.pixelSize: Theme.fontCaption
                                        color: Theme.textSecondary
                                    }

                                    Text {
                                        visible: memberList[index].relationship && memberList[index].relationship !== ""
                                        text: " · " + root.relationshipDisplayText(memberList[index].relationship)
                                        font.pixelSize: Theme.fontCaption
                                        color: Theme.primary
                                    }

                                    Item { Layout.fillWidth: true }
                                }
                            }

                            Button {
                                implicitWidth: Theme.buttonWidthSmall
                                implicitHeight: Theme.buttonWidthSmall
                                flat: true
                                icon.source: "qrc:/qt/qml/DrugManage/rsc/modify.svg"
                                icon.width: Theme.iconSizeMedium
                                icon.height: Theme.iconSizeMedium
                                icon.color: Theme.primary

                                background: Rectangle {
                                    color: parent.pressed ? Theme.primaryLight : "transparent"
                                    radius: Theme.radiusSm
                                }

                                onClicked: openEditDialog(memberList[index].id)
                            }

                            Button {
                                implicitWidth: Theme.buttonWidthSmall
                                implicitHeight: Theme.buttonWidthSmall
                                flat: true
                                icon.source: "qrc:/qt/qml/DrugManage/rsc/delete.svg"
                                icon.width: Theme.iconSizeSmall
                                icon.height: Theme.iconSizeSmall

                                background: Rectangle {
                                    color: parent.pressed ? Theme.error : "transparent"
                                    radius: Theme.radiusSm
                                }

                                onClicked: confirmDeleteMember(memberList[index].id, memberList[index].name)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: memberList[index].allergies && memberList[index].allergies !== ""
                            text: qsTr("过敏史: ") + memberList[index].allergies
                            font.pixelSize: Theme.fontCaption
                            color: Theme.warning
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: memberList[index].medicalHistory && memberList[index].medicalHistory !== ""
                            text: qsTr("既往病史: ") + memberList[index].medicalHistory
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }

    FamilyMemberDialog {
        id: memberDialog
        familyMemberManager: root.familyMemberManager
    }

    Dialog {
        id: deleteConfirmDialog

        property int deleteId: -1
        property string deleteName: ""

        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        title: qsTr("确认删除")
        modal: true

        contentItem: Label {
            width: parent.width
            text: qsTr("确定要删除成员 \"") + deleteConfirmDialog.deleteName + qsTr("\" 吗？\n\n此操作无法撤销。")
            font.pixelSize: Theme.fontBody
            wrapMode: Text.WordWrap
        }

        footer: Rectangle {
            color: Theme.surface
            width: parent.width
            height: undefined
            implicitHeight: rowDel.implicitHeight + 10

            Row {
                id: rowDel
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                // 确认按钮
                Rectangle {
                    width: Theme.buttonWidthStandard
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
                        onClicked: {
                            if (deleteConfirmDialog.deleteId !== -1) {
                                familyMemberManager.deleteMember(deleteConfirmDialog.deleteId)
                            }
                            deleteConfirmDialog.close()
                        }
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
                        onClicked: deleteConfirmDialog.close()
                    }
                }
            }
        }
    }
    Connections {
        target: familyMemberManager
        function onMemberAdded() {
            loadMembers()
        }
        function onMemberUpdated() {
            loadMembers()
        }
        function onMemberDeleted() {
            loadMembers()
        }
        function onErrorOccurred(message) {
            console.error("家庭成员操作错误:", message)
        }
    }

    function loadMembers() {
        if (!familyMemberManager) {
            console.log("familyMemberManager 不存在")
            return
        }

        memberList = familyMemberManager.getAllMembers()
        console.log("加载到", memberList.length, "个成员")

        memberListLoader.sourceComponent = null
        memberListLoader.sourceComponent = memberListComponent
    }

    function openAddDialog() {
        memberDialog.mode = FamilyMemberDialog.Mode.Add
        memberDialog.memberId = -1
        memberDialog.clearForm()
        memberDialog.open()
    }

    function openEditDialog(memberId) {
        if (!familyMemberManager) {
            return
        }

        var details = familyMemberManager.getMemberDetails(memberId)
        if (!details || details.name === undefined) {
            console.error("获取成员详情失败:", memberId)
            return
        }

        memberDialog.mode = FamilyMemberDialog.Mode.Edit
        memberDialog.memberId = memberId
        memberDialog.loadEditData(details)
        memberDialog.open()
    }

    function confirmDeleteMember(memberId, name) {
        deleteConfirmDialog.deleteId = memberId
        deleteConfirmDialog.deleteName = name
        deleteConfirmDialog.open()
    }

    function normalizeGenderKey(g) {
        if (g === "女" || g === "Ж")
            return "女"
        return "男"
    }

    function genderDisplayText(g) {
        return normalizeGenderKey(g) === "女" ? qsTr("女") : qsTr("男")
    }

    function memberDisplayName(name) {
        return name === "我" ? qsTr("我") : name
    }

    function normalizeRelationshipKey(r) {
        if (!r)
            return "其他"
        var keys = ["本人", "父母", "亲戚", "朋友", "其他"]
        for (var i = 0; i < keys.length; ++i) {
            var k = keys[i]
            if (r === k)
                return k
            if (r === qsTr(k))
                return k
        }
        return "其他"
    }

    function relationshipDisplayText(r) {
        var k = normalizeRelationshipKey(r)
        switch (k) {
        case "本人":
            return qsTr("本人")
        case "父母":
            return qsTr("父母")
        case "亲戚":
            return qsTr("亲戚")
        case "朋友":
            return qsTr("朋友")
        case "其他":
            return qsTr("其他")
        default:
            return k
        }
    }

    Component.onCompleted: {
        console.log("familyMemberManager:", familyMemberManager)
        loadMembers()
    }
}
