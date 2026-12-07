import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import RinUI
import ClassWidgets.Plugins

SettingsLayout {
    SettingCard {
        Layout.fillWidth: true

        icon.name: "ic_fluent_text_font_size_20_regular"
        title: "\u5907\u5fd8\u5f55\u5b57\u4f53\u5927\u5c0f"
        description: "\u8c03\u6574\u5907\u5fd8\u5f55\u5185\u5bb9\u548c\u5b66\u79d1\u5fbd\u6807\u7684\u5b57\u53f7\u3002"

        SpinBox {
            id: fontSizeControl
            from: 14
            to: 36
            value: 20

            Component.onCompleted: value = Number(settings.font_size) || 20
            onValueModified: settings.font_size = value
        }
    }

    SettingCard {
        Layout.fillWidth: true

        icon.name: "ic_fluent_timer_20_regular"
        title: "\u5907\u5fd8\u5f55\u5207\u6362\u65f6\u95f4"
        description: "\u6bcf\u6761\u4e0d\u6eda\u52a8\u7684\u5907\u5fd8\u5f55\u663e\u793a\u591a\u4e45\uff1b\u957f\u6587\u6eda\u52a8\u5b8c\u4e00\u6b21\u540e\u4f1a\u7acb\u5373\u5207\u6362\u3002"

        SpinBox {
            id: intervalControl
            from: 1
            to: 30
            value: 5

            Component.onCompleted: value = Number(settings.switch_interval) || 5
            onValueModified: settings.switch_interval = value
        }
    }
}
