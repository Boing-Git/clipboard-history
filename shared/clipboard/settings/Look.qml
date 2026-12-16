pragma Singleton
import QtQuick
import "curves.js" as C

// How Settings looks: Material 3 Expressive, to the token (quickshell/Design language/src/tokens/
// defaults, AndroidX Material 3's own values). Colours always come from Colors (the matugen roles
// every shell uses); type, shapes, state layers and motion come from here.
QtObject {
    readonly property string font: Shared.textFont   // every shell's (Shared.qml)
    readonly property string mono: "Google Sans Code"
    readonly property string icons: "Material Symbols Rounded"

    // ── type: M3's scale, [size, line height, tracking, weight, emphasized weight] (px) ──
    // use through Txt { role: "titleLarge" }
    readonly property var type: ({
        displayLarge: [57, 64, -0.25, 400, 500], displayMedium: [45, 52, 0, 400, 500], displaySmall: [36, 44, 0, 400, 500],
        headlineLarge: [32, 40, 0, 400, 500], headlineMedium: [28, 36, 0, 400, 500], headlineSmall: [24, 32, 0, 400, 500],
        titleLarge: [22, 28, 0, 400, 500], titleMedium: [16, 24, 0.15, 500, 700], titleSmall: [14, 20, 0.1, 500, 700],
        bodyLarge: [16, 24, 0.5, 400, 500], bodyMedium: [14, 20, 0.25, 400, 500], bodySmall: [12, 16, 0.4, 400, 500],
        labelLarge: [14, 20, 0.1, 500, 700], labelMedium: [12, 16, 0.5, 500, 700], labelSmall: [11, 16, 0.5, 500, 700]
    })

    // ── shape: sys.shape.corners ──
    readonly property real cornerExtraSmall: 4
    readonly property real cornerSmall: 8
    readonly property real cornerMedium: 12
    readonly property real cornerLarge: 16
    readonly property real cornerLargeIncreased: 20
    readonly property real cornerExtraLarge: 28
    readonly property real cornerExtraLargeIncreased: 32
    readonly property real cornerExtraExtraLarge: 48
    // what the pages call them: panes, cards, chips
    readonly property real panel: cornerExtraLarge
    readonly property real card: cornerMedium
    readonly property real chip: cornerSmall
    readonly property real gap: 16

    // ── state layers: the content colour over its container (sys.state) ──
    readonly property real hover: 0.08
    readonly property real focus: 0.1
    readonly property real pressed: 0.1
    readonly property real dragged: 0.16
    readonly property real disabled: 0.38

    // ── motion: M3E's standard springs (a dense tool moves calmly), as the curves QML runs.
    // Spatial (position, size, shape) on fast spatial; colour and opacity on fast effects ──
    readonly property var springs: ({
        fastSpatial: { stiffness: 1400, dampingRatio: 0.9 }, fastEffects: { stiffness: 3800, dampingRatio: 1 },
        defaultSpatial: { stiffness: 700, dampingRatio: 0.9 }, defaultEffects: { stiffness: 1600, dampingRatio: 1 },
        expressiveFastSpatial: { stiffness: 800, dampingRatio: 0.6 }
    })
    readonly property var spatial: C.springCurve(springs.fastSpatial)
    readonly property var effects: C.springCurve(springs.fastEffects)
    readonly property var defaultSpatial: C.springCurve(springs.defaultSpatial)
    // what springs out of the button that opened it (a menu): M3E's expressive fast spatial, the
    // one bounce in this calm tool
    readonly property var pop: C.springCurve(springs.expressiveFastSpatial)
    readonly property int fast: effects.duration
    readonly property int medium: spatial.duration

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    // "FlyingCards" → "Flying cards", "slipStream" → "Slipstream" (one word in lower camel)
    function pretty(name) {
        const n = String(name).replace(/Vert$/, "")
        if (/^[a-z]/.test(n)) return n.charAt(0).toUpperCase() + n.slice(1).toLowerCase()
        const words = n.replace(/([a-z])([A-Z])/g, "$1 $2").split(" ")
        return words.map((w, i) => i === 0 ? w.charAt(0).toUpperCase() + w.slice(1) : w.toLowerCase()).join(" ")
    }

    // 412 → "412 ms", 1240 → "1.24 s"
    function ms(seconds) {
        const v = Math.round(seconds * 1000)
        return v >= 1000 ? (v / 1000).toFixed(2).replace(/0$/, "") + " s" : v + " ms"
    }
}
