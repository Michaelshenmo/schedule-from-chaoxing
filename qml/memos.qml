import QtQuick
import QtQuick.Controls
import ClassWidgets.Theme as ThemeComponents

ThemeComponents.Widget {
    id: root

    property bool compactMode: miniMode
    property bool expanded: false
    property var memoItems: []
    property var memoRows: []
    property int currentRowIndex: 0
    property int memoFontSize: settings && settings.font_size ? Number(settings.font_size) : 17
    property int switchInterval: settings && settings.switch_interval ? Number(settings.switch_interval) : 5
    property string lastClassToken: ""

    text: "\u73ed\u7ea7\u5907\u5fd8\u5f55"
    height: expanded
        ? Math.max(miniMode ? 56 : 100, expandedColumn.implicitHeight + (miniMode ? 34 : 52))
        : (miniMode ? 56 : 100)

    onBackendChanged: reloadMemos()
    onSettingsChanged: {
        memoFontSize = settings && settings.font_size ? Number(settings.font_size) : 17
        switchInterval = settings && settings.switch_interval ? Number(settings.switch_interval) : 5
    }
    onExpandedChanged: {
        marqueeAnimation.stop()
        memoFlickable.contentX = 0
        if (expanded)
            switchTimer.stop()
        else
            prepareCurrentMemo()
    }
    onCanExpandChanged: {
        if (!canExpand)
            expanded = false
    }

    readonly property bool hasClass: root.backend ? Boolean(root.backend.timelineClassId) : false
    readonly property bool hasMemos: hasClass && memoRows.length > 0
    readonly property bool canExpand: hasClass && hasMemos
    readonly property var currentMemo: hasMemos
        ? memoRows[currentRowIndex % memoRows.length]
        : null
    readonly property var subjects: AppCentral.scheduleRuntime.subjects || []

    function colorForSubject(name) {
        var normalizedName = String(name || "").trim()
        for (var i = 0; i < subjects.length; i++) {
            var subject = subjects[i]
            if (subject && String(subject.name || "").trim() === normalizedName && subject.color)
                return subject.color
        }
        return root.backgroundColor
    }

    function contrastingTextColor(color) {
        var red = color.r <= 0.04045 ? color.r / 12.92 : Math.pow((color.r + 0.055) / 1.055, 2.4)
        var green = color.g <= 0.04045 ? color.g / 12.92 : Math.pow((color.g + 0.055) / 1.055, 2.4)
        var blue = color.b <= 0.04045 ? color.b / 12.92 : Math.pow((color.b + 0.055) / 1.055, 2.4)
        return (0.2126 * red + 0.7152 * green + 0.0722 * blue) > 0.42 ? "#000000" : "#ffffff"
    }

    function reloadMemos() {
        var items = []
        var rows = []
        try {
            var parsed = JSON.parse(root.backend ? root.backend.memoDataJson : "[]")
            if (Array.isArray(parsed)) {
                for (var i = 0; i < parsed.length; i++) {
                    var memo = parsed[i]
                    if (!memo || typeof memo !== "object")
                        continue
                    var subject = String(memo.subject || "\u5907\u5fd8\u5f55").trim()
                    var content = String(memo.content || "")
                    var memoHasLines = false
                    var lines = content.split(/\r\n|\n|\r/)
                    for (var j = 0; j < lines.length; j++) {
                        var line = lines[j].trim()
                        if (line.length > 0) {
                            rows.push({ subject: subject, content: line })
                            memoHasLines = true
                        }
                    }
                    if (memoHasLines)
                        items.push({ subject: subject, content: content.trim() })
                }
            }
        } catch (error) {
            items = []
            rows = []
        }
        root.memoItems = items
        root.memoRows = rows
        root.currentRowIndex = 0
        marqueeAnimation.stop()
        memoFlickable.contentX = 0
        switchTimer.restart()
    }

    function advanceMemo() {
        if (memoRows.length < 2) {
            currentRowIndex = 0
            memoFlickable.contentX = 0
            switchTimer.restart()
            return
        }
        currentRowIndex = (currentRowIndex + 1) % memoRows.length
    }

    function prepareCurrentMemo() {
        marqueeAnimation.stop()
        memoFlickable.contentX = 0
        switchTimer.interval = Math.max(1, switchInterval) * 1000
        if (!expanded)
            switchTimer.restart()
    }

    function isCoursewareOrActivity(entry, subjectName) {
        var label = String(subjectName || "") + " " + String(entry.title || "")
        return label.indexOf("\u6d3b\u52a8") >= 0 || label.indexOf("\u8bfe\u4ef6") >= 0
    }

    function updateCourseFoldState() {
        var runtime = AppCentral.scheduleRuntime
        var entry = runtime.currentEntry || {}
        var subjectName = ""
        for (var i = 0; i < subjects.length; i++) {
            if (String(subjects[i].id) === String(entry.subjectId || "")) {
                subjectName = subjects[i].name || ""
                break
            }
        }

        var token = ""
        if (runtime.currentStatus === "class" && !isCoursewareOrActivity(entry, subjectName))
            token = String(entry.id || (entry.startTime + ":" + entry.subjectId + ":" + entry.title))

        if (token && token !== lastClassToken)
            expanded = false
        lastClassToken = token
    }

    Component.onCompleted: {
        reloadMemos()
        updateCourseFoldState()
    }
    onCurrentRowIndexChanged: prepareCurrentMemo()

    Connections {
        target: root.backend
        function onMemoDataChanged() { root.reloadMemos() }
    }

    Connections {
        target: AppCentral.scheduleRuntime
        function onUpdated() { root.updateCourseFoldState() }
    }

    Item {
        id: content
        width: Math.max(memoRow.implicitWidth, 300) + 36
        height: parent.height
        anchors.verticalCenter: parent.verticalCenter

        ToolButton {
            id: expandButton
            anchors.top: parent.top
            anchors.right: parent.right
            z: 2
            flat: true
            width: 30
            height: 30
            visible: root.canExpand
            Accessible.name: root.expanded ? "\u6298\u53e0\u5907\u5fd8\u5f55" : "\u5c55\u5f00\u5907\u5fd8\u5f55"
            background: Rectangle {
                radius: width / 2
                color: root.backgroundColor
                border.color: root.borderColor
                border.width: 1
                opacity: expandButton.hovered ? 1 : 0.88
            }
            contentItem: Canvas {
                id: expandChevron
                anchors.fill: parent
                onPaint: {
                    var context = getContext("2d")
                    context.clearRect(0, 0, width, height)
                    context.strokeStyle = root.contrastingTextColor(root.backgroundColor)
                    context.lineWidth = 2.2
                    context.lineCap = "round"
                    context.lineJoin = "round"
                    context.beginPath()
                    if (root.expanded) {
                        context.moveTo(width * 0.34, height * 0.58)
                        context.lineTo(width * 0.50, height * 0.42)
                        context.lineTo(width * 0.66, height * 0.58)
                    } else {
                        context.moveTo(width * 0.34, height * 0.42)
                        context.lineTo(width * 0.50, height * 0.58)
                        context.lineTo(width * 0.66, height * 0.42)
                    }
                    context.stroke()
                }
                Connections {
                    target: root
                    function onExpandedChanged() { expandChevron.requestPaint() }
                    function onBackgroundColorChanged() { expandChevron.requestPaint() }
                }
                Component.onCompleted: requestPaint()
            }
            onClicked: root.expanded = !root.expanded
        }

        Row {
            id: memoRow
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            height: root.compactMode ? 24 : 28
            visible: !root.expanded

            Rectangle {
                id: subjectBadge
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(120, Math.max(52, badgeLabel.implicitWidth + 16))
                height: root.compactMode ? 24 : 28
                radius: 6
                color: root.currentMemo ? root.colorForSubject(root.currentMemo.subject) : root.backgroundColor
                visible: root.currentMemo !== null

                ThemeComponents.Text {
                    id: badgeLabel
                    anchors.centerIn: parent
                    width: parent.width - 10
                    text: root.currentMemo ? root.currentMemo.subject : ""
                    font.pixelSize: Math.max(12, root.memoFontSize - 2)
                    color: root.contrastingTextColor(subjectBadge.color)
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
            }

            Flickable {
                id: memoFlickable
                anchors.verticalCenter: parent.verticalCenter
                width: 260
                height: parent.height
                clip: true
                interactive: false
                contentWidth: Math.max(width, memoText.implicitWidth)
                contentHeight: height
                boundsBehavior: Flickable.StopAtBounds

                ThemeComponents.Text {
                    id: memoText
                    width: implicitWidth
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: root.memoFontSize
                    text: root.currentMemo
                        ? root.currentMemo.content
                        : (root.hasClass
                            ? "\u6682\u65e0\u5907\u5fd8\u5f55 (｡･ω･｡)"
                            : "\u8bf7\u5148\u8bbe\u7f6e\u65f6\u95f4\u7ebf\u670d\u52a1\u5668\u548c\u73ed\u7ea7")
                    wrapMode: Text.NoWrap
                }
            }
        }

        Column {
            id: expandedColumn
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.right: expandButton.left
            anchors.rightMargin: 8
            spacing: 8
            visible: root.expanded && root.canExpand

            Repeater {
                model: root.memoItems

                delegate: Row {
                    required property var modelData
                    width: expandedColumn.width
                    spacing: 9
                    height: Math.max(expandedBadge.height, expandedText.implicitHeight)

                    Rectangle {
                        id: expandedBadge
                        width: Math.min(120, Math.max(52, expandedBadgeText.implicitWidth + 16))
                        height: root.compactMode ? 24 : 28
                        radius: 6
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.colorForSubject(modelData.subject)

                        ThemeComponents.Text {
                            id: expandedBadgeText
                            anchors.centerIn: parent
                            width: parent.width - 10
                            text: modelData.subject
                            font.pixelSize: Math.max(12, root.memoFontSize - 2)
                            color: root.contrastingTextColor(expandedBadge.color)
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    ThemeComponents.Text {
                        id: expandedText
                        width: Math.max(80, parent.width - expandedBadge.width - parent.spacing)
                        text: modelData.content
                        font.pixelSize: root.memoFontSize
                        wrapMode: Text.Wrap
                    }
                }
            }

            ThemeComponents.Text {
                visible: root.memoItems.length === 0
                text: root.hasClass
                    ? "\u6682\u65e0\u5907\u5fd8\u5f55 (｡･ω･｡)"
                    : "\u8bf7\u5148\u8bbe\u7f6e\u65f6\u95f4\u7ebf\u670d\u52a1\u5668\u548c\u73ed\u7ea7"
                font.pixelSize: root.memoFontSize
            }
        }
    }

    Timer {
        id: switchTimer
        interval: Math.max(1, root.switchInterval) * 1000
        repeat: false
        running: root.currentMemo !== null && !root.expanded
        onTriggered: {
            if (memoFlickable.contentWidth > memoFlickable.width + 1) {
                marqueeAnimation.duration = Math.max(
                    2500,
                    (memoFlickable.contentWidth - memoFlickable.width) / 35 * 1000
                )
                marqueeAnimation.start()
            } else {
                root.advanceMemo()
            }
        }
    }

    NumberAnimation {
        id: marqueeAnimation
        target: memoFlickable
        property: "contentX"
        from: 0
        to: Math.max(0, memoFlickable.contentWidth - memoFlickable.width)
        easing.type: Easing.Linear
        onFinished: root.advanceMemo()
    }
}
