import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import DrugManage
import "../components"

Item {
    id: root
    objectName: "reminderPage"

    property var scheduleList: []
    property var todayPendingList: []
    property var deletedSchedules: []
    property var stackView: StackView.view
    // 顶部标题栏（包含回收站按钮）
      Rectangle {
          anchors.top: parent.top
          width: parent.width
          height: 60
          color: Theme.primary
          z: 10

          RowLayout {
              anchors.fill: parent
              anchors.leftMargin: Theme.spacingMd
              anchors.rightMargin: Theme.spacingMd
              spacing: Theme.spacingSm

              Button {
                  id: reminderbotton
                  anchors.verticalCenter: parent.verticalCenter
                  implicitWidth: 60
                  implicitHeight: 60
                  background: Rectangle {
                      color: parent.pressed ? Theme.primaryLight : Theme.transparent
                      radius: Theme.primary
                  }
                  icon.source: "qrc:/qt/qml/DrugManage/rsc/back.svg"
                  icon.width: 60
                  icon.height: 60
                  onClicked: {
                      if (stackView) {
                          stackView.pop()
                      }
                  }
              }

              Text {
                  text: qsTr("用药计划管理")
                  font.pixelSize: Theme.fontTitle
                  color: Theme.textOnPrimary
                  font.bold: true
                  Layout.fillWidth: true
              }

              // 回收站按钮
              Button {
                  implicitWidth: Theme.buttonWidthSmall      // 48 * scaleFactor
                  implicitHeight: Theme.buttonHeightSmall    // 48 * scaleFactor
                  Layout.alignment: Qt.AlignVCenter
                  background: Rectangle {
                      color: parent.pressed ? Qt.rgba(255,255,255,0.2) : Theme.transparent
                      radius: Theme.radiusSm
                  }
                  icon.source: "qrc:/qt/qml/DrugManage/rsc/delete.svg"
                  icon.width: Theme.iconSizeLarge            // 32 * scaleFactor
                  icon.height: Theme.iconSizeLarge           // 32 * scaleFactor
                  icon.color: Theme.textOnPrimary
                  onClicked: {
                      deletedSchedules = reminderManager.getDeletedSchedules()
                      recycleDialog.open()
                  }
              }
          }
      }

      // 回收站主弹窗
      Dialog {
          id: recycleDialog
          title: qsTr("回收站 - 已删除的用药计划")
          anchors.centerIn: parent
          width: Math.min(parent.width * 0.95, 500 * Theme.scaleFactor)
          height: Math.min(parent.height * 0.7, 400 * Theme.scaleFactor)
          modal: true
          closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

          // 自定义 header 使标题字体可缩放
          header: Rectangle {
              width: parent.width
              height: Theme.navBarHeight
              color: Theme.primary
              radius: Theme.radiusSm
              Text {
                  anchors.centerIn: parent
                  text: recycleDialog.title
                  font.pixelSize: Theme.fontTitle
                  color: Theme.textOnPrimary
                  elide: Text.ElideRight
              }
          }

          // 批量删除确认对话框（内嵌）
          Dialog {
              id: batchDeleteConfirmDialog
              anchors.centerIn: parent
              width: Math.min(parent.width * 0.9, 400 * Theme.scaleFactor)
              title: qsTr("确认全部永久删除")
              modal: true

              contentItem: Label {
                  text: qsTr("确定要永久删除回收站中的所有用药计划吗？此操作不可恢复！")
                  font.pixelSize: Theme.fontBody
                  wrapMode: Text.WordWrap
                  padding: 20 * Theme.scaleFactor
                  color: Theme.error
              }

              footer: Rectangle {
                  color: Theme.surface
                  width: parent.width
                  height: undefined
                  implicitHeight: rowBatchDel.implicitHeight + Theme.spacingMd

                  Row {
                      id: rowBatchDel
                      spacing: Theme.spacingMd
                      anchors.centerIn: parent

                      Button {
                          text: qsTr("全部删除")
                          implicitWidth: Theme.buttonWidthStandard
                          implicitHeight: Theme.buttonHeightStandard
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
                              font.bold: true
                          }
                          onClicked: {
                              for (var i = 0; i < deletedSchedules.length; i++) {
                                  reminderManager.permanentlyDeleteSchedule(deletedSchedules[i].id)
                              }
                              deletedSchedules = reminderManager.getDeletedSchedules()
                              loadSchedules()
                              if (deletedSchedules.length === 0) recycleDialog.close()
                              batchDeleteConfirmDialog.close()
                          }
                      }

                      Button {
                          text: qsTr("取消")
                          implicitWidth: Theme.buttonWidthStandard
                          implicitHeight: Theme.buttonHeightStandard
                          background: Rectangle {
                              color: parent.pressed ? Theme.background : Theme.surface
                              border.color: Theme.borderLight
                              radius: Theme.radiusSm
                          }
                          contentItem: Text {
                              text: parent.text
                              color: Theme.textPrimary
                              font.pixelSize: Theme.fontBody
                              horizontalAlignment: Text.AlignHCenter
                              verticalAlignment: Text.AlignVCenter
                          }
                          onClicked: batchDeleteConfirmDialog.close()
                      }
                  }
              }
          }

          contentItem: ColumnLayout {
              spacing: Theme.spacingMd

              // 顶部提示（3天后自动删除）
              Label {
                  text: qsTr("提示：已删除的计划将在3天后自动永久删除")
                  font.pixelSize: Theme.fontBody   // 改用 fontBody 更明显
                  color: Theme.textSecondary
                  Layout.alignment: Qt.AlignHCenter
                  Layout.topMargin: Theme.spacingSm
              }

              // 计划列表
              ListView {
                  id: recycleListView
                  Layout.fillWidth: true
                  Layout.fillHeight: true
                  clip: true
                  model: deletedSchedules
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

                          // 左侧信息区域
                          ColumnLayout {
                              Layout.fillWidth: true
                              spacing: Theme.spacingXxs

                              Text {
                                  text: modelData.medicineName + " (" + modelData.time + ")"
                                  font.pixelSize: Theme.fontBody
                                  font.bold: true
                                  color: Theme.textPrimary
                                  elide: Text.ElideRight
                                  Layout.fillWidth: true
                              }

                              Text {
                                  text: qsTr("对象: ") + root.memberDisplayName(modelData.memberName) + qsTr(" | 剂量: ") + modelData.dosage
                                  font.pixelSize: Theme.fontCaption
                                  color: Theme.textSecondary
                              }

                              Text {
                                  text: qsTr("频率: ") + root.frequencyDisplayText(modelData.frequency)
                                  font.pixelSize: Theme.fontCaption
                                  color: Theme.primary
                              }
                          }

                          // 右侧按钮区 - 垂直上下排列
                          Column {
                              spacing: Theme.spacingSm
                              Layout.alignment: Qt.AlignVCenter

                              Button {
                                  text: qsTr("恢复")
                                  implicitWidth: Theme.buttonWidthStandard * 0.6
                                  implicitHeight: Theme.buttonHeightStandard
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
                                      if (reminderManager.restoreSchedule(modelData.id)) {
                                          loadSchedules()
                                          deletedSchedules = reminderManager.getDeletedSchedules()
                                          if (recycleListView.count === 0) recycleDialog.close()
                                      }
                                  }
                              }

                              Button {
                                  text: qsTr("永久删除")
                                  implicitWidth: Theme.buttonWidthStandard * 0.6
                                  implicitHeight: Theme.buttonHeightStandard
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
                                      permanentDeleteConfirmDialog.scheduleId = modelData.id
                                      permanentDeleteConfirmDialog.scheduleInfo = modelData.medicineName + " (" + modelData.time + ")"
                                      permanentDeleteConfirmDialog.open()
                                  }
                              }
                          }
                      }
                  }

                  // 空状态提示
                  Label {
                      anchors.centerIn: parent
                      visible: deletedSchedules.length === 0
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
              implicitHeight: closeBtn.height + Theme.spacingMd + Theme.spacingXs
              color: Theme.surface

              Row {
                  anchors.horizontalCenter: parent.horizontalCenter
                  spacing: Theme.spacingMd

                  Button {
                      text: qsTr("一键全部永久删除")
                      visible: deletedSchedules.length > 0
                      implicitWidth: Theme.buttonWidthStandard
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
                          color: parent.pressed ? Theme.background : Theme.surface
                          border.color: Theme.borderLight
                          radius: Theme.radiusSm
                      }
                      contentItem: Text {
                          text: parent.text
                          color: Theme.textPrimary
                          font.pixelSize: Theme.fontBody
                          horizontalAlignment: Text.AlignHCenter
                          verticalAlignment: Text.AlignVCenter
                      }
                      onClicked: recycleDialog.close()
                  }
              }
          }
      }

      Dialog {
          id: permanentDeleteConfirmDialog
          property int scheduleId: -1
          property string scheduleInfo: ""

          anchors.centerIn: parent
          width: Math.min(parent.width * 0.9, 400 * Theme.scaleFactor)
          title: qsTr("确认永久删除")
          modal: true


          contentItem: Label {
              text: qsTr("确定要永久删除计划 \"%1\" 吗？此操作不可恢复！").arg(permanentDeleteConfirmDialog.scheduleInfo)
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

                  // 永久删除按钮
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
                              if (permanentDeleteConfirmDialog.scheduleId !== -1) {
                                  reminderManager.permanentlyDeleteSchedule(permanentDeleteConfirmDialog.scheduleId)
                                  deletedSchedules = reminderManager.getDeletedSchedules()
                                  loadSchedules()
                                  if (deletedSchedules.length === 0) recycleDialog.close()
                              }
                              permanentDeleteConfirmDialog.close()
                          }
                      }
                  }

                  // 取消按钮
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

    // 今日待办区域
    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 60
        width: parent.width
        height: 200
        color: Theme.surface
        border.color: Theme.divider

        Column {
            width: parent.width
            spacing: Theme.spacingSm
            padding: Theme.pagePadding

            Text {
                text: qsTr("今日待办服药")
                font.pixelSize: Theme.fontSubheading
                font.bold: true
                color: Theme.primary
            }

            ListView {
                id: todayListView
                width: parent.width
                height: 150
                clip: true
                model: todayPendingList
                delegate: Item {
                    width: todayListView.width
                    height: 50
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.spacingSm
                        spacing: Theme.spacingSm

                        Text {
                            text: modelData.time
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                            Layout.preferredWidth: 50
                        }
                        Text {
                            text: modelData.memberName + " - " + modelData.medicineName
                            font.pixelSize: Theme.fontBody
                            color: modelData.medicineExists ? Theme.textPrimary : Theme.textSecondary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Text {
                            text: modelData.dosage
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            Layout.preferredWidth: 50
                        }
                        Image {
                            visible: (modelData.outOfStock || modelData.expired) && modelData.medicineExists
                            source: modelData.outOfStock ? "qrc:/qt/qml/DrugManage/rsc/warning.svg"
                                                         : "qrc:/qt/qml/DrugManage/rsc/expired.svg"
                            sourceSize.width: 20
                            sourceSize.height: 20
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            ToolTip.visible: ma.containsMouse
                            ToolTip.text: modelData.outOfStock ? qsTr("库存不足") : qsTr("药品已过期")
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                            }
                        }
                        Image {
                            visible: !modelData.medicineExists
                            source: "qrc:/qt/qml/DrugManage/rsc/warning.svg"
                            sourceSize.width: 20
                            sourceSize.height: 20
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            ToolTip.visible: ma2.containsMouse
                            ToolTip.text: qsTr("药品已不存在")
                            MouseArea {
                                id: ma2
                                anchors.fill: parent
                                hoverEnabled: true
                            }
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: todayPendingList.length === 0
                    text: qsTr("今日暂无待办服药")
                    font.pixelSize: Theme.fontBody
                    color: Theme.textSecondary
                }
            }
        }
    }

    // 所有计划列表
    ScrollView {
        anchors.top: parent.top
        anchors.topMargin: 260
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true

        Column {
            width: parent.width
            spacing: Theme.spacingSm
            padding: Theme.pagePadding

            Text {
                text: qsTr("所有用药计划")
                font.pixelSize: Theme.fontSubheading
                font.bold: true
                color: Theme.primary
                topPadding: Theme.spacingMd
            }

            Repeater {
                model: scheduleList
                delegate: Rectangle {
                    width: root.width - Theme.pagePadding * 2
                    height: 100
                    color: Theme.surface
                    radius: Theme.radiusMd
                    border.color: Theme.divider

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.spacingMd
                        spacing: Theme.spacingMd

                        Rectangle {
                            width: 50; height: 50
                            radius: 25
                            color: Theme.primaryLight
                            Image {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                source: "qrc:/qt/qml/DrugManage/rsc/time.svg"
                                fillMode: Image.PreserveAspectFit
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacingSm

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.time + " - " + modelData.medicineName + (modelData.medicineExists ? "" : qsTr("(药品已删除)"))
                                    font.pixelSize: Theme.fontSubheading
                                    font.bold: true
                                    color: modelData.medicineExists ? Theme.textPrimary : Theme.textSecondary
                                    elide: Text.ElideRight
                                }

                                Button {
                                    implicitWidth: 48
                                    implicitHeight: 48
                                    background: Rectangle {
                                        color: parent.pressed ? Theme.primaryLight : Theme.transparent
                                        radius: Theme.radiusSm
                                    }
                                    icon.source: "qrc:/qt/qml/DrugManage/rsc/modify.svg"
                                    icon.height: 32
                                    icon.width: 32
                                    icon.color: Theme.primary
                                    onClicked: scheduleDialog.openForEdit(modelData)
                                }

                                Button {
                                    implicitWidth: 48
                                    implicitHeight: 48
                                    background: Rectangle {
                                        color: parent.pressed ? Theme.error : Theme.transparent
                                        radius: Theme.radiusSm
                                    }
                                    icon.source: "qrc:/qt/qml/DrugManage/rsc/delete.svg"
                                    icon.height: 28
                                    icon.width: 28
                                    onClicked: {
                                        confirmDeleteDialog.scheduleId = modelData.id
                                        confirmDeleteDialog.scheduleInfo = modelData.medicineName + " (" + modelData.time + ")"
                                        confirmDeleteDialog.open()
                                    }
                                }
                            }

                            Text {
                                text: qsTr("对象: ") + modelData.memberName + qsTr(" | 剂量: ") + modelData.dosage
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                            }
                            Text {
                                 text: qsTr("频率: ") + root.frequencyDisplayText(modelData.frequency)
                                font.pixelSize: Theme.fontCaption
                                color: Theme.primary
                            }
                        }
                    }
                }
            }
        }
    }

    Label {
        anchors.centerIn: parent
        visible: scheduleList.length === 0
        text: qsTr("暂无用药计划点击右下角按钮添加")
        font.pixelSize: Theme.fontBody
        color: Theme.textSecondary
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // 添加按钮
    Rectangle {
        width: 56; height: 56
        radius: 28
        color: Theme.primary
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 20
        Text { anchors.centerIn: parent; text: "+"; font.pixelSize: 32; color: Theme.white }
        MouseArea {
            anchors.fill: parent
            onClicked: scheduleDialog.openForAdd()
        }
    }

    AddEditScheduleDialog {
        id: scheduleDialog
    }

    // 服药提醒对话框
    Dialog {
        id: reminderDialog
        property var reminderData: ({})
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        title: qsTr("服药提醒")
        modal: true
        closePolicy: Popup.CloseOnEscape

        contentItem: Column {
            spacing: Theme.spacingMd
            Text {
                width: parent.width
                text: {
                    if (!reminderData.medicineExists) {
                        return qsTr("提醒：该药品已被删除，无法记录服药。\n请检查药品库存或重新编辑计划。");
                    }
                    var base = reminderData.memberName + qsTr(" 该吃 ") + reminderData.medicineName + qsTr(" 了");
                    if (reminderData.outOfStock)
                        base += qsTr("\n(库存不足，请购买！)");
                    if (reminderData.expired)
                        base += qsTr("\n(药品已过期，请更换！)");
                    return base;
                }
                font.pixelSize: Theme.fontBody
                color: reminderData.medicineExists ? Theme.textPrimary : Theme.error
                wrapMode: Text.WordWrap
            }
            Text {
                text: reminderData.medicineExists ? qsTr("剂量: ") + reminderData.dosage : ""
                font.pixelSize: Theme.fontCaption
                color: Theme.textSecondary
                visible: reminderData.medicineExists
            }
        }

        footer: Rectangle {
            color: Theme.surface
            width: parent.width
            height: undefined
            implicitHeight: rowReminder.implicitHeight + 10

            Row {
                id: rowReminder
                spacing: Theme.spacingMd
                anchors.centerIn: parent

                Rectangle {
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: {
                        if (!reminderData.medicineExists)
                            return "#cccccc"
                        return okReminderMouse.containsMouse ? Theme.primary : Theme.info
                    }
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent
                        text: qsTr("确定")
                        font.pixelSize: Theme.fontBody
                        color: Theme.textOnPrimary
                        font.bold: true
                    }
                    MouseArea {
                        id: okReminderMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: reminderData.medicineExists
                        onClicked: {
                            reminderManager.recordTakeMedicine(reminderDialog.reminderData.id, "taken", "")
                            reminderDialog.close()
                        }
                    }
                }

                Rectangle {
                    width: 100
                    height: 40
                    radius: Theme.radiusSm
                    color: cancelReminderMouse.containsMouse ? Theme.background : Theme.surface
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
                        id: cancelReminderMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: reminderDialog.close()
                    }
                }
            }
        }
    }

    // 错误提示对话框
    Dialog {
        id: errorDialog
        property string errorMessage: ""
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        title: qsTr("错误")
        modal: true

        contentItem: Text {
            width: parent.width
            text: errorDialog.errorMessage
            wrapMode: Text.WordWrap
            color: Theme.error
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
                    width: 100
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

    // 删除确认对话框（软删除）
    Dialog {
        id: confirmDeleteDialog
        property int scheduleId: -1
        property string scheduleInfo: ""

        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 400)
        title: qsTr("确认删除")
        modal: true

        contentItem: Text {
            width: parent.width
            text: qsTr("确定要删除用药计划 \"%1\" 吗？此操作将移至回收站，可在回收站中恢复。").arg(confirmDeleteDialog.scheduleInfo)
            font.pixelSize: Theme.fontBody
            wrapMode: Text.WordWrap
            color: Theme.textPrimary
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
                    width: 100
                    height: 40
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
                            if (confirmDeleteDialog.scheduleId !== -1) {
                                reminderManager.deleteSchedule(confirmDeleteDialog.scheduleId)
                            }
                            confirmDeleteDialog.close()
                        }
                    }
                }

                Rectangle {
                    width: 100
                    height: 40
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
                        onClicked: confirmDeleteDialog.close()
                    }
                }
            }
        }
    }

    function loadTodayPending() {
        todayPendingList = reminderManager.getTodayPendingSchedules()
    }

    function loadSchedules() {
        scheduleList = reminderManager.getAllSchedules()
        loadTodayPending()
    }

    Connections {
        target: reminderManager
        function onScheduleAdded(scheduleId) {
            console.log("计划添加信号", scheduleId)
            loadSchedules()
        }
        function onScheduleUpdated(scheduleId) {
            console.log("计划更新信号", scheduleId)
            loadSchedules()
        }
        function onScheduleDeleted(scheduleId) {
            console.log("计划删除信号", scheduleId)
            loadSchedules()
        }
        function onScheduleRestored(scheduleId) {
            console.log("计划恢复信号", scheduleId)
            loadSchedules()
        }
        function onSchedulePermanentlyDeleted(scheduleId) {
            console.log("计划永久删除信号", scheduleId)
            loadSchedules()
        }
        function onReminderTriggered(info) {
            console.log("提醒触发", info)
            reminderDialog.reminderData = info
            reminderDialog.open()
        }
        function onErrorOccurred(message) {
           // console.error("错误:", message)
            errorDialog.errorMessage = message
            errorDialog.open()
        }
    }

    function normalizeFrequencyKey(f) {
        if (!f)
            return "每天"
        var keys = ["每天", "每周", "每两天", "仅一次"]
        for (var i = 0; i < keys.length; ++i) {
            var k = keys[i]
            if (f === k)
                return k
            if (f === qsTr(k))
                return k
        }
        return "每天"
    }

    function frequencyDisplayText(f) {
        var k = normalizeFrequencyKey(f)
        switch (k) {
        case "每天":
            return qsTr("每天")
        case "每周":
            return qsTr("每周")
        case "每两天":
            return qsTr("每两天")
        case "仅一次":
            return qsTr("仅一次")
        default:
            return k
        }
    }

    Component.onCompleted: loadSchedules()
}
