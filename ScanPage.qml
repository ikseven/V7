import QtQuick
import QtCore
import QtQuick.Controls
import QtMultimedia
import QtQuick.Dialogs

import DrugManage
import "../components"

Item {
    id: root

    property var stackView: StackView.view
    property var scanFinishedCallback: null

    Rectangle {
        anchors.fill: parent
        color: Theme.black
        z: -1
    }

    SwipeBackHandler {
        enabled: true
        onSwipeBack: function() {
            stopScanner()
            if (stackView) {
                stackView.pop()
            } else {
                root.visible = false
            }
        }
    }

    CameraPermission {
        id: cameraPermission

        onStatusChanged: {
            console.log("权限状态变化:", status)

            if (status === Qt.PermissionStatus.Granted) {
                console.log("相机权限")
                startScanner()
            } else if (status === Qt.PermissionStatus.Denied) {
                console.log("相机权限拒绝")
                showPermissionDenied()
            }
        }
    }

    Camera {
        id: camera
        active: false

        onActiveChanged: {
            console.log("Camera active:", active)
        }

        onErrorOccurred: function(error, errorString) {
            console.error("相机错误:", error, errorString)
        }
    }

    // 请求相机权限
    function requestCameraPermission() {
        console.log("当前权限状态:", cameraPermission.status)

        if (cameraPermission.status === Qt.PermissionStatus.Undetermined) {
            console.log("请求权限")
            cameraPermission.request()
        } else if (cameraPermission.status === Qt.PermissionStatus.Granted) {
            console.log("已有权限，启动扫描")
            startScanner()
        } else {
            console.log("权限被拒绝，显示提示")
            showPermissionDenied()
        }
    }

    CaptureSession {
        id: captureSession
        camera: camera
        videoOutput: videoOutput
    }

    VideoOutput {
        id: videoOutput
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        z: 0

        Component.onCompleted: {
            console.log("VideoOutput 已创建")
        }
    }

    Rectangle {
        id: scanFrame
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.7, 300)
        height: width
        color: Theme.transparent
        border.color: Theme.white
        border.width: 2
        z: 10

        Repeater {
            model: 4
            Rectangle {
                property int pos: index
                width: 20
                height: 20
                color: Theme.scanLine
                x: pos < 2 ? -1 : parent.width - width + 1
                y: pos % 2 === 0 ? -1 : parent.height - height + 1
            }
        }

        Rectangle {
            id: scanLine
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 2
            height: 2
            color: Theme.scanLine
            y: 0

            SequentialAnimation on y {
                loops: Animation.Infinite
                running: root.visible
                NumberAnimation {
                    from: 0
                    to: scanFrame.height
                    duration: 2000
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 80
        color: Theme.overlay
        z: 10

        Column {
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("将二维码/条形码放入框内")
                font.pixelSize: Theme.fontSubheading
                color: Theme.white
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("即可自动扫描")
                font.pixelSize: Theme.fontBody
                color: Theme.textHint
            }
        }
    }

    Rectangle {
        id: backButton
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 20
        width: 44
        height: 44
        radius: 22
        color: Theme.overlay
        z: 10

        Text {
            anchors.centerIn: parent
            text: "✕"
            font.pixelSize: Theme.fontHeading
            color: Theme.white
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                console.log("用户点击返回按钮，关闭扫描页面")
                stopScanner()
                if (stackView) {
                    stackView.pop()
                } else {
                    root.visible = false
                }
            }
        }
    }

    // 上传图片按钮
    Rectangle {
        id: uploadButton
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 20
        width: 44
        height: 44
        radius: 22
        color: Theme.overlay
        z: 10

        Text {
            anchors.centerIn: parent
            text: "📁"
            font.pixelSize: Theme.fontHeading
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                console.log("用户点击上传图片按钮")
                fileDialog.open()
            }
        }
    }

    function showPermissionDenied() {
        deniedDialog.visible = true
    }

    // 文件选择对话框
    FileDialog {
        id: fileDialog
        title: qsTr("选择二维码图片")
        nameFilters: [qsTr("图片文件 (*.png *.jpg *.jpeg *.bmp *.gif)"), qsTr("所有文件 (*)")]
        onAccepted: {
            console.log("选择的图片文件:", selectedFile)
            // 停止相机扫描
            stopScanner()
            // 创建临时扫描器处理图片
            imageScannerLoader.active = true
            if (imageScannerLoader.item) {
                imageScannerLoader.item.scanImage(selectedFile)
            }
        }
        onRejected: {
            console.log("用户取消选择图片")
        }
    }

    // 图片扫描器
    Loader {
        id: imageScannerLoader
        active: false

        sourceComponent: Component {
            QRCodeScanner {
                id: imageScanner

                onScanSuccess: function(code) {
                    console.log("图片扫描成功，条形码:", code)
                    imageScannerLoader.active = false

                    if (root.scanFinishedCallback && typeof root.scanFinishedCallback === "function") {
                        root.scanFinishedCallback(code)
                    }
                }

                onScanFailed: function(error) {
                    console.error("图片扫描失败:", error)
                    imageScannerLoader.active = false
                    scanErrorDialog.errorMessage = error
                    scanErrorDialog.visible = true
                    // 重新启动相机扫描
                    requestCameraPermission()
                }
            }
        }
    }

    // 扫描失败提示对话框
    Rectangle {
        id: scanErrorDialog
        anchors.fill: parent
        color: Theme.overlayDark
        visible: false
        z: 100

        property string errorMessage: ""

        Column {
            anchors.centerIn: parent
            spacing: 20

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 48
                height: 48
                source: "qrc:/qt/qml/DrugManage/rsc/warning.svg"
                fillMode: Image.PreserveAspectFit
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("扫描失败")
                font.pixelSize: Theme.fontTitle
                color: Theme.white
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: scanErrorDialog.errorMessage
                font.pixelSize: Theme.fontBody
                color: Theme.textHint
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("确定")
                onClicked: {
                    scanErrorDialog.visible = false
                }
            }
        }
    }

    Rectangle {
        id: deniedDialog
        anchors.fill: parent
        color: Theme.overlayDark
        visible: false
        z: 100

        Column {
            anchors.centerIn: parent
            spacing: 20

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 48
                height: 48
                source: "qrc:/qt/qml/DrugManage/rsc/warning.svg"
                fillMode: Image.PreserveAspectFit
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("无法访问相机")
                font.pixelSize: Theme.fontTitle
                color: Theme.white
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("请在系统设置中授予相机权限")
                font.pixelSize: Theme.fontBody
                color: Theme.textHint
            }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("关闭")
                onClicked: {
                    if (stackView) {
                        stackView.pop()
                    } else {
                        root.visible = false
                    }
                }
            }
        }
    }

    Loader {
        id: scannerLoader
        active: false

        sourceComponent: Component {
            QRCodeScanner {
                id: scanner

                Component.onCompleted: {
                    console.log("QRCodeScanner 已创建")
                    // 获取 VideoOutput 的 videoSink
                    if (videoOutput && videoOutput.videoSink) {
                        scanner.videoSink = videoOutput.videoSink
                        scanner.start()
                        console.log("扫描器已启动")
                    } else {
                        console.error("无法获取 videoSink")
                    }
                }

                onScanSuccess: function(code) {
                    console.log("扫描成功，条形码:", code)
                    scanner.stop()

                    if (root.scanFinishedCallback && typeof root.scanFinishedCallback === "function") {
                        root.scanFinishedCallback(code)
                    }
                }

                onScanFailed: function(error) {
                    console.error("扫描失败:", error)
                }
            }
        }
    }

    function startScanner() {
        console.log("startScanner 被调用")
        console.log("当前 camera.active:", camera.active)

        if (!camera.active) {
            console.log("激活相机")
            camera.active = true
        }

        delayStartScanner.start()
    }

    Timer {
        id: delayStartScanner
        interval: 500
        onTriggered: {
            console.log("延迟启动扫描器")
            scannerLoader.active = true
        }
    }

    function stopScanner() {
        if (scannerLoader.item) {
            scannerLoader.item.stop()
        }
        scannerLoader.active = false
        camera.active = false
    }

    // 监听可见性变化
    onVisibleChanged: {
        if (visible) {
            console.log("扫描页面变为可见，请求权限并启动")
            requestCameraPermission()
        } else {
            console.log("扫描页面变为不可见，停止扫描")
            stopScanner()
        }
    }

    Component.onCompleted: {
        console.log("扫描页面加载完成")

        if (visible) {
            console.log("页面已可见，立即请求权限并启动")
            requestCameraPermission()
        }
    }

    Component.onDestruction: {
        stopScanner()
    }
}
