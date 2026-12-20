pragma Singleton

import QtQuick
import Quickshell

// Colores y medidas del panel de conexiones: la identidad de ZYRON, la misma que Ajustes.
// "acento" y "nivel" los pone shell.qml desde ~/.config/jaime0/generado/widgets.json.
Singleton {
    readonly property color fondo: "#080b0d"
    readonly property color superficie: "#101519"
    readonly property color superficie2: "#151c21"
    readonly property color borde: "#26343a"
    readonly property color texto: "#d8e2e8"
    readonly property color secundario: "#8796a1"
    readonly property color apagado: "#74848e"
    readonly property color ambar: "#d9a54a"
    readonly property color error: "#e0705f"
    property color acento: "#54e58a"
    readonly property string fuente: "JetBrainsMono Nerd Font"

    // Nivel de animacion (ajuste "animaciones": no, sutil, suave).
    property string nivel: "sutil"
    readonly property int rapido: nivel === "no" ? 0 : nivel === "suave" ? 200 : 120
}
