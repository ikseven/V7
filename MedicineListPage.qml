import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import DrugManage
import "../components"

/**
 * 药品列表页面（可复用）
 * 通过属性控制不同显示模式
 */

Item {
    id: root
    objectName: "medicineListPage"

    property string mode: "manage"


    property var medicineManager: null
    property var medicineListModel: null
    property var deletedMedicines: []

    property string searchKeyword: ""
    property var stackView: StackView.view
    readonly property bool needsBackButton: mode === "view"

    // 错误提示对话框
    Dialog {
        id: errorDialog
        property string errorMessage: ""
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        title: qsTr("提示")
        modal: true

        contentItem: Label {
            text: errorDialog.errorMessage
            font.pixelSize: Theme.fontBody
            wrapMode: Text.WordWrap
            padding: 20
        }

        footer: Rectangle {
            color: Theme.surface
            width: parent.width
            height: undefined
            implicitHeight: rowError.implicitHeight + 10

            Row {
                id: rowError
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                Rectangle {
                    width: Theme.buttonWidthStandard
                    height: 40
                    radius: Theme.radiusSm
                    color: okErrorMouse.containsMouse ? Theme.primary : Theme.info
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("确定")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textOnPrimary
                        font.bold: true
                    }
                    MouseArea {
                        id: okErrorMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: errorDialog.close()
                    }
                }
            }
        }
    }

    // 服用确认对话框（自定义按钮：确认 / 取消）
      Dialog {
          id: consumeConfirmDialog
          property int inventoryId: -1
          property string medicineName: ""

          anchors.centerIn: parent
          width: Math.min(parent.width * 0.9, 400)
          title: qsTr("确认服用")
          modal: true

          contentItem: Label {
              text: qsTr("确认服用此药品吗？服用后将减少1单位库存。")
              font.pixelSize: Theme.fontBody
              wrapMode: Text.WordWrap
              padding: 20
          }

          footer: Rectangle {
              color: Theme.surface
              width: parent.width
              height: undefined
              implicitHeight: rowConsume.implicitHeight + 10

              Row {
                  id: rowConsume
                  spacing: Theme.spacingMd
                  anchors.centerIn: parent

                  Rectangle {
                      width: Theme.buttonWidthStandard
                      height: Theme.buttonHeightStandard
                      radius: Theme.radiusSm
                      color: okConsumeMouse.containsMouse ? Theme.primary : Theme.info
                      Behavior on color { ColorAnimation { duration: 150 } }
                      Text {
                          anchors.centerIn: parent
                          text: qsTr("确定")
                          font.pixelSize: Theme.fontBody
                          color: Theme.textOnPrimary
                          font.bold: true
                      }
                      MouseArea {
                          id: okConsumeMouse
                          anchors.fill: parent
                          hoverEnabled: true
                          onClicked: {
                              if (consumeConfirmDialog.inventoryId !== -1) {
                                  medicineManager.consumeMedicine(consumeConfirmDialog.inventoryId)
                              }
                              consumeConfirmDialog.close()
                          }
                      }
                  }

                  Rectangle {
                      width: Theme.buttonWidthStandard
                      height: Theme.buttonHeightStandard
                      radius: Theme.radiusSm
                      color: cancelConsumeMouse.containsMouse ? Theme.background : Theme.surface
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
                          id: cancelConsumeMouse
                          anchors.fill: parent
                          hoverEnabled: true
                          onClicked: consumeConfirmDialog.close()
                      }
                  }
              }
          }
      }


    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    SwipeBackHandler {
        enabled: root.needsBackButton
        onSwipeBack: function() {
            if (stackView) {
                stackView.pop()
            }
        }
    }

    ScrollView {
        id: scrollView
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.spacingMd

        clip: true

        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        Item {
            id: scrollableContent
            width: root.width
            implicitHeight: childrenRect.height

            // 顶部标题栏（包含回收站按钮）
            Rectangle {
                id: header
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 60
                color: Theme.primary

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingMd
                    anchors.rightMargin: Theme.spacingMd
                    spacing: Theme.spacingSm

                    Button {
                                           id: backButton
                                           anchors.verticalCenter: parent.verticalCenter
                                           implicitWidth: Theme.buttonWidthSmall
                                           implicitHeight: Theme.buttonHeightSmall
                                           visible: root.needsBackButton

                                           background: Rectangle {
                                               color: parent.pressed ? Theme.primaryLight : Theme.transparent
                                               radius: Theme.radiusSm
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
                        text: mode === "manage" ? qsTr("药品管理") : qsTr("药品详情查看")
                        font.pixelSize: Theme.fontTitle
                        color: Theme.textOnPrimary
                        font.bold: true
                        Layout.fillWidth: true

                    }

                    // 回收站按钮
                    Button {
                        visible: root.mode === "manage" || root.mode === "view"
                        implicitWidth: Theme.buttonWidthSmall
                        implicitHeight: Theme.buttonHeightSmall
                        background: Rectangle {
                            color: parent.pressed ? Qt.rgba(255,255,255,0.2) : Theme.transparent
                            radius: Theme.radiusSm
                        }
                        icon.source: "qrc:/qt/qml/DrugManage/rsc/delete.svg"
                        icon.width: Theme.iconSizeLarge
                        icon.height: Theme.iconSizeLarge
                        icon.color: Theme.textOnPrimary
                        onClicked: {
                            deletedMedicines = medicineManager.getDeletedMedicines()
                            recycleDialog.open()
                        }
                    }
                }
            }

            // 搜索栏
            Rectangle {
                id: searchArea
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: header.bottom
                anchors.margins: Theme.pagePadding
                height: Theme.buttonHeightSmall
                color: Theme.surface
                radius: Theme.radiusMd

                Row {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingSm
                    spacing: Theme.spacingSm

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        source: "qrc:/qt/qml/DrugManage/rsc/search.svg"
                        width: 20
                        height: 20
                        fillMode: Image.PreserveAspectFit
                    }

                    TextField {
                        id: searchField
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 40

                        placeholderText: qsTr("搜索药品名称、条形码或症状...")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textPrimary

                        onTextChanged: {
                            root.searchKeyword = text
                            loadMedicines()
                        }

                        background: Item {}
                    }
                }
            }

            // 药品列表
            ListView {
                id: medicineList
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: searchArea.bottom
                anchors.leftMargin: Theme.pagePadding
                anchors.rightMargin: Theme.pagePadding
                anchors.topMargin: Theme.spacingSm
                anchors.bottomMargin: Theme.pagePadding

                model: medicineListModel

                spacing: Theme.spacingSm
                clip: true
                height: contentHeight

                delegate: Rectangle {
                    width: medicineList.width
                    height: Math.max(column.implicitHeight + Theme.spacingMd * 2, 120)

                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: {
                        if (model.daysUntilExpiry < 0) {
                            return Theme.error
                        } else if (model.daysUntilExpiry <= 30) {
                            return Theme.warning
                        } else if (model.isLowStock) {
                            return Theme.accent
                        } else {
                            return Theme.divider
                        }
                    }
                    border.width: (model.daysUntilExpiry < 0 || model.daysUntilExpiry <= 30 || model.isLowStock) ? 2 : 1

                    // 服用按钮
                    Button {
                        width: Theme.buttonWidthSmall
                        height: Theme.buttonHeightSmall
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: 112
                        anchors.topMargin: Theme.spacingMd

                        background: Rectangle {
                            color: parent.pressed ? Theme.primaryLight : Theme.transparent
                            radius: Theme.radiusSm
                        }

                        icon.source: "qrc:/qt/qml/DrugManage/rsc/medicine.svg"
                        icon.height: Theme.iconSizeMedium
                        icon.width: Theme.iconSizeMedium
                        icon.color: Theme.success

                        onClicked: {
                            if (model.quantity <= 0) {
                                errorDialog.errorMessage = qsTr("库存不足，无法服用")
                                errorDialog.open()
                                return
                            }
                            consumeConfirmDialog.inventoryId = model.id
                            consumeConfirmDialog.medicineName = model.name
                            consumeConfirmDialog.open()
                        }
                    }
                    // 编辑按钮
                    Button {
                        width: Theme.buttonWidthSmall
                        height: Theme.buttonHeightSmall
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: 56
                        anchors.topMargin: Theme.spacingMd

                        background: Rectangle {
                            color: parent.pressed ? Theme.primaryLight : Theme.transparent
                            radius: Theme.radiusSm
                        }

                        icon.source: "qrc:/qt/qml/DrugManage/rsc/modify.svg"
                        icon.height: Theme.iconSizeLarge
                        icon.width: Theme.iconSizeLarge
                        icon.color: Theme.primary

                        onClicked: {
                            openEditDialog(model.id)
                        }
                    }

                    // 删除按钮
                    Button {
                        width: Theme.buttonWidthSmall
                        height: Theme.buttonHeightSmall
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.rightMargin: Theme.spacingXs
                        anchors.topMargin: Theme.spacingMd

                        background: Rectangle {
                            color: parent.pressed ? Theme.error : Theme.transparent
                            radius: Theme.radiusSm
                        }

                        icon.source: "qrc:/qt/qml/DrugManage/rsc/delete.svg"
                        icon.height: Theme.iconSizeMedium
                        icon.width: Theme.iconSizeMedium

                        onClicked: {
                            confirmDeleteMedicine(model.id, model.name)
                        }
                    }

                    ColumnLayout {
                        id: column
                        anchors.fill: parent
                        anchors.margins: Theme.spacingMd
                        anchors.rightMargin: 160
                        spacing: Theme.spacingSm

                        RowLayout {
                                   Layout.fillWidth: true
                                   spacing: Theme.spacingSm

                                   Text {
                                       Layout.fillWidth: true
                                       text: model.name || qsTr("未知药品")
                                       font.pixelSize: Theme.fontSubheading
                                       font.bold: true
                                       color: Theme.textPrimary
                                       elide: Text.ElideRight
                                   }
                               }

                        // 条形码
                        Text {
                            Layout.fillWidth: true
                            visible: model.barcode && model.barcode !== ""
                            text: qsTr("条形码: ") + model.barcode
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                        }

                        // 适用症状
                        Text {
                            Layout.fillWidth: true
                            visible: model.symptoms && model.symptoms !== "" && model.symptoms !== undefined
                            text: qsTr("适用症状: ") + (model.symptoms || "")
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                        }

                        // 过期日期和数量
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingSm

                            Text {
                                text: qsTr("过期: ") + (model.expiryDate || qsTr("未设置"))
                                font.pixelSize: Theme.fontCaption
                                color: {
                                    if (model.daysUntilExpiry < 0) return Theme.error
                                    else if (model.daysUntilExpiry <= 30) return Theme.warning
                                    else return Theme.textSecondary
                                }
                            }

                            Text {
                                text: "|"
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textHint
                            }

                            Text {
                                text: qsTr("数量: ") + (model.quantity || 0)
                                font.pixelSize: Theme.fontCaption
                                color: model.isLowStock ? Theme.accent : Theme.textSecondary
                                font.bold: model.isLowStock
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                visible: model.isLowStock
                                text: qsTr("库存不足")
                                font.pixelSize: Theme.fontCaption
                                color: Theme.accent
                                font.bold: true
                            }

                            Text {
                                visible: model.daysUntilExpiry <= 30 && model.daysUntilExpiry >= 0
                                text: qsTr("还剩 ") + model.daysUntilExpiry + qsTr(" 天")
                                font.pixelSize: Theme.fontCaption
                                color: Theme.warning
                                font.bold: true
                            }

                            Text {
                                visible: model.daysUntilExpiry < 0
                                text: qsTr("已过期 ") + Math.abs(model.daysUntilExpiry) + qsTr(" 天")
                                font.pixelSize: Theme.fontCaption
                                color: Theme.error
                                font.bold: true
                            }
                        }
                    }
                }
            }
        }
    }

    Label {
        anchors.centerIn: parent
        visible: medicineList.count === 0
        text: root.searchKeyword ? qsTr("未找到匹配的药品") : (root.mode === "manage" ? qsTr("暂无药品点击右下角按钮添加") : qsTr("暂无药品"))
        font.pixelSize: Theme.fontBody
        color: Theme.textSecondary
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // 浮动添加按钮
    Rectangle {
        id: fab
       visible: root.mode === "manage"
        z: 1000
        anchors.right: parent.right
        anchors.bottom: parent.bottom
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

        Behavior on color { ColorAnimation { duration: 150 } }
        states: [
            State {
                name: "hovered"
                when: fabMouseArea.containsMouse
                PropertyChanges { target: fab; color: Qt.darker(Theme.primary, 1.2) }
            },
            State {
                name: "pressed"
                when: fabMouseArea.pressed
                PropertyChanges { target: fab; color: Qt.darker(Theme.primary, 1.4) }
            }
        ]
    }

    Rectangle {
        id: scanButton
        visible: root.mode === "manage"
        z: 1000
        anchors.right: fab.left
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.spacingLg
        anchors.rightMargin: Theme.spacingMd
        width: Theme.fabSize
        height: Theme.fabSize
        radius: width / 2
        color: Theme.primary

               Text {
                   anchors.centerIn: parent
                   text: "[  ]"
                   font.pixelSize: Theme.fontHeading
                   color: Theme.textOnPrimary
                   font.bold: true
               }

        MouseArea {
            id: scanMouseArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: openScanPage()
        }

        Behavior on color { ColorAnimation { duration: 150 } }
        states: [
            State {
                name: "hovered"
                when: scanMouseArea.containsMouse
                PropertyChanges { target: scanButton; color: Qt.darker(Theme.warning, 1.2) }
            }
        ]
    }

//回收站弹窗部分
    Dialog {
        id: recycleDialog
        title: qsTr("回收站 - 已删除的药品")
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.80, 500 * Theme.scaleFactor)
        height: Math.min(parent.height * 0.7, 400 * Theme.scaleFactor)
        modal: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        header: Rectangle {
            width: parent.width
            height: Theme.navBarHeight
            color: Theme.primary
            radius: Theme.radiusSm
            Text {
                anchors.centerIn: parent
                text: recycleDialog.title   // 引用 Dialog 的 title 属性
                font.pixelSize: Theme.fontTitle
                color: Theme.textOnPrimary
                elide: Text.ElideRight
            }
        }

        // 批量删除确认对话框（内嵌，用于药品回收站）
        Dialog {
            id: batchDeleteConfirmDialog
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.9, 400 * Theme.scaleFactor)
            title: qsTr("确认全部永久删除")
            modal: true

            contentItem: Label {
                text: qsTr("确定要永久删除回收站中的所有药品吗？此操作不可恢复！")
                font.pixelSize: Theme.fontBody
                wrapMode: Text.WordWrap
                padding: 20 * Theme.scaleFactor
                color: Theme.error
            }

            footer: Rectangle {
                color: Theme.surface
                width: parent.width
                height: undefined
                implicitHeight: rowBatchDel.implicitHeight + 10

                Row {
                    id: rowBatchDel
                    spacing: Theme.spacingMd
                    anchors.centerIn: parent

                    // 全部删除按钮
                    Rectangle {
                        width: Theme.buttonWidthStandard
                        height: Theme.buttonHeightStandard
                        radius: Theme.radiusSm
                        color: okBatchDelMouse.containsMouse ? Theme.errorDark : Theme.error
                        Text {
                            anchors.centerIn: parent
                            text: qsTr("全部删除")
                            font.pixelSize: Theme.fontBody
                            color: Theme.textOnPrimary
                            font.bold: true
                        }
                        MouseArea {
                            id: okBatchDelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                // 遍历回收站中的所有药品，永久删除
                                for (var i = 0; i < deletedMedicines.length; i++) {
                                    medicineManager.permanentDeleteMedicine(deletedMedicines[i].inventoryId)
                                }
                                // 刷新回收站数据
                                deletedMedicines = medicineManager.getDeletedMedicines()
                                // 刷新主列表
                                loadMedicines()
                                // 如果回收站为空，关闭回收站弹窗
                                if (deletedMedicines.length === 0) recycleDialog.close()
                                batchDeleteConfirmDialog.close()
                            }
                        }
                    }

                    // 取消按钮
                    Rectangle {
                        width: Theme.buttonWidthStandard
                        height: Theme.buttonHeightStandard
                        radius: Theme.radiusSm
                        color: cancelBatchDelMouse.containsMouse ? Theme.background : Theme.surface
                        border.color: Theme.borderLight
                        Text {
                            anchors.centerIn: parent
                            text: qsTr("取消")
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                        }
                        MouseArea {
                            id: cancelBatchDelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: batchDeleteConfirmDialog.close()
                        }
                    }
                }
            }
        }

        // 内容区域
        contentItem: ColumnLayout {
            spacing: Theme.spacingMd

            Label {
                text: qsTr("提示：已删除的药品将在3天后自动永久删除")
                font.pixelSize: Theme.fontBody   // 改为 fontBody 更明显
                color: Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.spacingSm
            }

            // 药品列表
            ListView {
                id: recycleListView
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: Math.min(contentHeight, 100)
                Layout.maximumHeight: 350
                clip: true
                model: deletedMedicines
                spacing: Theme.spacingSm

                delegate: Rectangle {
                    width: recycleListView.width
                    height: undefined
                    implicitHeight: rowLayout.implicitHeight + Theme.spacingMd * 2
                    color: Theme.surface
                    radius: Theme.radiusSm
                    border.color: Theme.divider
                    border.width: 1

                    RowLayout {
                        id: rowLayout
                        anchors.fill: parent
                        anchors.margins: Theme.spacingMd
                        spacing: Theme.spacingMd

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingXxs

                            Text {
                                text: modelData.name + (modelData.barcode ? " (" + modelData.barcode + ")" : "")
                                font.pixelSize: Theme.fontBody
                                font.bold: true
                                color: Theme.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                // [注意] 这里的 qsTr 需要确保翻译文件中包含 "数量: %1  过期: %2"
                                text: qsTr("数量: %1  过期: %2").arg(modelData.quantity || 0).arg(modelData.expiryDate || qsTr("未设置"))
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                            }

                            Text {
                                visible: modelData.symptoms && modelData.symptoms !== ""
                                text: qsTr("适用症状: ") + (modelData.symptoms || "")
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // 右侧按钮区 - 垂直上下排列
                        Column {
                            spacing: Theme.spacingSm
                            Layout.alignment: Qt.AlignVCenter

                            Button {
                                text: qsTr("恢复")
                                width: Math.min(100, Math.max(60, Screen.width * 0.15))   // 自适应宽度：60~100dp
                                implicitWidth: width
                                height: Theme.buttonHeightStandard
                                background: Rectangle {
                                    color: parent.pressed ? Theme.primaryLight : Theme.primary
                                    radius: Theme.radiusSm
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: Theme.textOnPrimary
                                    font.pixelSize: Theme.fontBody
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                onClicked: {
                                    if (medicineManager.restoreMedicine(modelData.inventoryId)) {
                                        loadMedicines()
                                        deletedMedicines = medicineManager.getDeletedMedicines()
                                        if (recycleListView.count === 0) recycleDialog.close()
                                    }
                                }
                            }

                            Button {
                                text: qsTr("永久删除")
                                width: Math.min(100, Math.max(60, Screen.width * 0.15))   // 自适应宽度：60~100dp
                                implicitWidth: width
                                height: Theme.buttonHeightStandard
                                background: Rectangle {
                                    color: parent.pressed ? Theme.errorDark : Theme.error
                                    radius: Theme.radiusSm
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: Theme.textOnPrimary
                                    font.pixelSize: Theme.fontBody
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                onClicked: {
                                    permanentDeleteConfirmDialog.inventoryId = modelData.inventoryId
                                    permanentDeleteConfirmDialog.medicineName = modelData.name
                                    permanentDeleteConfirmDialog.open()
                                }
                            }
                        }
                    }
                }

                // 空状态提示
                Label {
                    anchors.centerIn: parent
                    visible: deletedMedicines.length === 0
                    text: qsTr("回收站为空")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                }
            }
        }

        // 底部按钮栏
        footer: Rectangle {
            width: parent.width
            height: undefined
            implicitHeight: closeBtn.height + Theme.spacingMd + 10
            color: Theme.surface

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.spacingMd

                Button {
                    text: qsTr("一键全部永久删除")
                    visible: deletedMedicines.length > 0
                    background: Rectangle {
                        color: parent.pressed ? Theme.errorDark : Theme.error
                        radius: Theme.radiusSm
                    }
                    contentItem: Text {
                        text: parent.text
                        color: Theme.textOnPrimary
                        font.pixelSize: Theme.fontBody
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    onClicked: batchDeleteConfirmDialog.open()
                }

                Button {
                    id: closeBtn
                    text: qsTr("关闭")
                    implicitWidth: Theme.buttonWidthStandard
                    background: Rectangle {
                        color: parent.pressed ? "#e0e0e0" : "white"
                        border.color: Theme.borderLight
                        border.width: 1
                        radius: Theme.radiusSm
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "black"
                        font.pixelSize: Theme.fontBody
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    onClicked: recycleDialog.close()
                }
            }
        }
    }

    // 单个药品永久删除确认对话框
    Dialog {
        id: permanentDeleteConfirmDialog
        property int inventoryId: -1
        property string medicineName: ""

        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400 * Theme.scaleFactor)
        title: qsTr("确认永久删除")
        modal: true

        contentItem: Label {
            text: qsTr("确定要永久删除药品 \"%1\" 吗？此操作不可恢复！").arg(permanentDeleteConfirmDialog.medicineName)
            font.pixelSize: Theme.fontBody
            wrapMode: Text.WordWrap
            padding: 20 * Theme.scaleFactor
            color: Theme.error
        }

        footer: Rectangle {
            color: Theme.surface
            width: parent.width
            height: undefined
            implicitHeight: rowPermDel.implicitHeight + 10

            Row {
                id: rowPermDel
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                Rectangle {
                    width: Theme.buttonWidthStandard
                    height: Theme.buttonHeightStandard
                    radius: Theme.radiusSm
                    color: okPermDelMouse.containsMouse ? Theme.errorDark : Theme.error
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("永久删除")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textOnPrimary
                        font.bold: true
                    }
                    MouseArea {
                        id: okPermDelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (permanentDeleteConfirmDialog.inventoryId !== -1) {
                                medicineManager.permanentDeleteMedicine(permanentDeleteConfirmDialog.inventoryId)
                                deletedMedicines = medicineManager.getDeletedMedicines()
                                loadMedicines()
                                if (deletedMedicines.length === 0) recycleDialog.close()
                            }
                            permanentDeleteConfirmDialog.close()
                        }
                    }
                }

                Rectangle {
                    width: Theme.buttonWidthStandard
                    height: Theme.buttonHeightStandard
                    radius: Theme.radiusSm
                    color: cancelPermDelMouse.containsMouse ? Theme.background : Theme.surface
                    border.color: Theme.borderLight
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("取消")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textPrimary
                    }
                    MouseArea {
                        id: cancelPermDelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: permanentDeleteConfirmDialog.close()
                    }
                }
            }
        }
    }
    AddEditMedicineDialog {
        id: medicineDialog

        onConfirmed: function(barcode, name, symptoms, usageInstruction, expiryDate, quantity,
                              nameEn, nameRu, symptomsEn, symptomsRu, usageInstructionEn, usageInstructionRu) {
            var qty = parseInt(quantity)
            if (isNaN(qty) || qty < 1) qty = 1
            var safeStr = function(s) { return (s !== undefined && s !== null) ? String(s) : "" }
            if (mode === AddEditMedicineDialog.Mode.Add) {
                medicineManager.addMedicine(
                    safeStr(barcode), safeStr(name), safeStr(symptoms), safeStr(usageInstruction),
                    safeStr(expiryDate), qty,
                    safeStr(nameEn), safeStr(nameRu), safeStr(symptomsEn), safeStr(symptomsRu),
                    safeStr(usageInstructionEn), safeStr(usageInstructionRu))
            } else {
                medicineManager.updateMedicine(inventoryId,
                    safeStr(barcode), safeStr(name), safeStr(symptoms), safeStr(usageInstruction),
                    safeStr(expiryDate), qty,
                    safeStr(nameEn), safeStr(nameRu), safeStr(symptomsEn), safeStr(symptomsRu),
                    safeStr(usageInstructionEn), safeStr(usageInstructionRu))
            }
        }
    }

    Connections {
        target: medicineManager
        function onMedicineAdded(inventoryId) {
            loadMedicines()
        }
        function onMedicineUpdated(inventoryId) {
            loadMedicines()
        }
        function onMedicineDeleted(inventoryId) {
            loadMedicines()
        }
        function onMedicineRestored(inventoryId) {
            loadMedicines()
        }
        function onMedicineConsumed(inventoryId) {
            loadMedicines()
        }
        function onErrorOccurred(message) {
            console.error("=== Connections.onErrorOccurred:", message)
            errorDialog.errorMessage = message
            errorDialog.open()
        }
    }

    // 删除确认对话框（软删除）
    Dialog {
        id: deleteConfirmDialog
        property int deleteId: -1
        property string deleteName: ""

        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        title: qsTr("确认删除")
        modal: true

        contentItem: Label {
            text: qsTr("确定要删除药品 \"%1\" 吗？此操作将移至回收站，可在回收站中恢复。").arg(deleteConfirmDialog.deleteName)
            font.pixelSize: Theme.fontBody
            wrapMode: Text.WordWrap
            padding: 20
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

                Rectangle {
                    width: Theme.buttonWidthStandard
                    height: Theme.buttonHeightStandard
                    radius: Theme.radiusSm
                    color: okDelMouse.containsMouse ? Theme.primary : Theme.info
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("确定")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textOnPrimary
                        font.bold: true
                    }
                    MouseArea {
                        id: okDelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (deleteConfirmDialog.deleteId !== -1) {
                                medicineManager.deleteMedicine(deleteConfirmDialog.deleteId)
                            }
                            deleteConfirmDialog.close()
                        }
                    }
                }

                Rectangle {
                    width: Theme.buttonWidthStandard
                    height: Theme.buttonHeightStandard
                    radius: Theme.radiusSm
                    color: cancelDelMouse.containsMouse ? Theme.background : Theme.surface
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
                        id: cancelDelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: deleteConfirmDialog.close()
                    }
                }
            }
        }
    }

    function loadMedicines() {
        console.log("=== MedicineListPage loadMedicines, mode:", root.mode)
        if (!medicineManager || !medicineListModel) {
            console.log("medicineManager 或 medicineListModel 不存在，退出")
            return
        }
        var medicines = medicineManager.searchMedicines(root.searchKeyword)
        medicineListModel.setMedicines(medicines)
    }

    function openAddDialog(barcode) {
        if (!medicineDialog || root.mode !== "manage") return
       // medicineDialog.mode = AddEditMedicineDialog.Mode.Add
        medicineManager.currentLanguage = settingsManager ? settingsManager.language : "zh_CN"
        medicineDialog.inventoryId = -1
        medicineDialog.clearForm()
        if (barcode) {
            medicineDialog.barcode = barcode
            var template = medicineManager.getMedicineTemplateInfo(barcode)
            if (template && template.name) {
                console.log("找到预定义药品模板:", template.name)
                medicineDialog.medicineName = template.name
                if (template.suggestedQuantity) medicineDialog.quantity = template.suggestedQuantity
                if (template.symptoms) medicineDialog.symptoms = template.symptoms
                if (template.usageInstruction) medicineDialog.usageInstruction = template.usageInstruction
            }
        }
        medicineDialog.open()
    }

    function openEditDialog(inventoryId) {
        if (!medicineManager || !medicineDialog) return
        var details = medicineManager.getMedicineDetails(inventoryId)
        if (!details || details.name === undefined) {
            console.error("获取药品详情失败:", inventoryId)
            return
        }
        medicineDialog.mode = AddEditMedicineDialog.Mode.Edit
        medicineDialog.inventoryId = inventoryId
        medicineDialog.loadEditData(details)
        medicineDialog.open()
    }

    function confirmDeleteMedicine(inventoryId, name) {
        deleteConfirmDialog.deleteId = inventoryId
        deleteConfirmDialog.deleteName = name
        deleteConfirmDialog.open()
    }

    function openScanPage() {
        if (!stackView || root.mode !== "manage") return
        stackView.push("qrc:/qt/qml/DrugManage/qml/pages/ScanPage.qml", {
            scanFinishedCallback: function(code) {
                console.log("扫描完成，条形码:", code)
                stackView.pop()
                openAddDialog(code)
            }
        })
    }

    Component.onCompleted: {
        if (settingsManager) {
            medicineManager.currentLanguage = settingsManager.language
        }
        loadMedicines()
    }

    // 添加监听语言变化
    Connections {
        target: settingsManager
        function onLanguageChanged() {
            if (medicineManager) {
                medicineManager.currentLanguage = settingsManager.language
                loadMedicines()  // 刷新列表以显示新语言
            }
        }
    }
}

/*
    Component.onCompleted: {
        console.log("=== MedicineListPage Component.onCompleted, mode:", root.mode)
        loadMedicines()
    }
}
