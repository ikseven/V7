pragma Singleton
import QtQuick

QtObject {
    // 颜色定义（保持不变）
    readonly property color primary: "#009688"
    readonly property color primaryLight: "#4DB6AC"
    readonly property color primaryDark: "#00695C"
    readonly property color accent: "#FF6F00"
    readonly property color accentLight: "#FFA726"
    readonly property color background: "#F5F5F5"
    readonly property color surface: "#FFFFFF"
    readonly property color divider: "#E0E0E0"
    readonly property color textPrimary: "#212121"
    readonly property color textSecondary: "#757575"
    readonly property color textHint: "#9E9E9E"
    readonly property color textOnPrimary: "#FFFFFF"
    readonly property color success: "#4CAF50"
    readonly property color warning: "#FF9800"
    readonly property color error: "#F44336"
    readonly property color errorDark: "#D32F2F"
    readonly property color info: "#2196F3"
    readonly property color infoLight: "#E3F2FD"
    readonly property color loginGradientStart: "#E0F2F1"
    readonly property color loginGradientEnd: "#80CBC4"
    readonly property color borderLight: "#CCCCCC"
    readonly property color inputBackground: "#FAFAFA"
    readonly property color selection: "#B2DFDB"
    readonly property color scanLine: "#00FF00"
    readonly property color overlay: "#AA000000"
    readonly property color overlayDark: "#E0000000"
    readonly property color borderShadow: "#40000000"
    readonly property color transparent: "transparent"
    readonly property color white: "#FFFFFF"
    readonly property color black: "#000000"

    // 列表颜色
    readonly property var chartColors: ["#009688", "#4DB6AC", "#FF6F00", "#FFA726", "#2196F3", "#9C27B0", "#9E9E9E"]
    readonly property var chartBgColors: ["#E0F2F1", "#B2DFDB", "#FFF3E0", "#FFE0B2", "#E3F2FD", "#F3E5F5", "#F5F5F5"]

    // 适老化缩放因子
    property real scaleFactor: 1.0

    // 间距（动态）
    property int spacingXxs: 4 * scaleFactor
    property int spacingXs: 8 * scaleFactor
    property int spacingSm: 12 * scaleFactor
    property int spacingMd: 16 * scaleFactor
    property int spacingLg: 24 * scaleFactor
    property int spacingXl: 32 * scaleFactor   // 注意这里是 Xl（大写L小写l）

    // 圆角
    property int radiusSm: 4 * scaleFactor
    property int radiusMd: 8 * scaleFactor
    property int radiusLg: 12 * scaleFactor
    property int radiusXl: 16 * scaleFactor

    // 字体大小（全部小写开头）
    property int fontCaption: 12 * scaleFactor
    property int fontBody: 14 * scaleFactor
    property int fontSubheading: 16 * scaleFactor
    property int fontTitle: 20 * scaleFactor
    property int fontHeading: 24 * scaleFactor
    property int fontDisplay: 32 * scaleFactor

    // 导航栏高度
    property int navBarHeight: 56 * scaleFactor

    // 页面内边距（只定义一次）
    property int pagePadding: 16 * scaleFactor

    // 阴影（保持不变）
    readonly property string shadowSm: "0 1px 3px rgba(0,0,0,0.12)"
    readonly property string shadowMd: "0 4px 6px rgba(0,0,0,0.16)"
    readonly property string shadowLg: "0 10px 20px rgba(0,0,0,0.19)"

    // 按钮尺寸（自动随 scaleFactor 缩放）
    property int buttonWidthStandard: 100 * scaleFactor      // 大按钮（确定/取消）
    property int buttonHeightStandard: 40 * scaleFactor
    property int buttonWidthSmall: 48 * scaleFactor          // 图标按钮
    property int buttonHeightSmall: 48 * scaleFactor
    property int fabSize: 56 * scaleFactor                   // 浮动按钮
    property int fabSize2: 80 * scaleFactor

    // Theme.qml 中补充（如果已有就忽略）
    property int avatarSize: 80 * scaleFactor          // 头像大小
    property int listItemHeight: 56 * scaleFactor      // 列表项高度
    property int iconSizeSmall: 20 * scaleFactor
    property int iconSizeMedium: 24 * scaleFactor
    property int iconSizeLarge: 32 * scaleFactor
}
