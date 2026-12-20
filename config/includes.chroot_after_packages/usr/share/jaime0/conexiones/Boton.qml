import QtQuick

// Boton con un glifo de Nerd Font y, si hace falta, un texto. "destacado" lo rellena con el
// color de acento (la accion principal); "peligro" pone el texto en rojo (olvidar).
Rectangle {
    id: boton

    property string glifo: ""
    property string texto: ""
    property bool activo: true
    property bool destacado: false
    property bool peligro: false
    property string nombre: texto

    signal pulsado()

    implicitWidth: texto !== "" ? fila.implicitWidth + 20 : 28
    implicitHeight: 28
    radius: 6
    color: destacado ? (activo ? (zona.containsMouse ? Qt.lighter(Tema.acento, 1.12) : Tema.acento) : Tema.superficie2)
                     : (activo && zona.containsMouse ? Tema.superficie2 : "transparent")
    border.width: destacado ? 0 : 1
    border.color: texto !== "" ? (activo && zona.containsMouse ? Tema.secundario : Tema.borde)
                               : (activo && zona.containsMouse ? Tema.borde : "transparent")
    opacity: activo ? 1 : 0.55

    activeFocusOnTab: activo
    Accessible.role: Accessible.Button
    Accessible.name: nombre
    Accessible.onPressAction: if (activo) pulsado()
    Keys.onReturnPressed: evento => { if (activo) pulsado(); evento.accepted = true; }
    Keys.onEnterPressed: evento => { if (activo) pulsado(); evento.accepted = true; }
    Keys.onSpacePressed: evento => { if (activo) pulsado(); evento.accepted = true; }

    readonly property color tinta: destacado ? Tema.fondo
                                   : peligro ? Tema.error
                                   : (zona.containsMouse && activo ? Tema.texto : Tema.secundario)

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible: boton.glifo !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: boton.glifo
            color: boton.destacado || boton.peligro ? boton.tinta
                   : (zona.containsMouse && boton.activo ? Tema.acento : Tema.secundario)
            font.family: Tema.fuente
            font.pixelSize: 14
        }
        Text {
            visible: boton.texto !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: boton.texto
            color: boton.tinta
            font.family: Tema.fuente
            font.pixelSize: 12
            font.weight: boton.destacado ? Font.DemiBold : Font.Normal
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: boton.radius + 3
        color: "transparent"
        border.color: Tema.texto
        border.width: 2
        visible: boton.activeFocus
    }

    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        enabled: boton.activo
        cursorShape: Qt.PointingHandCursor
        onClicked: boton.pulsado()
    }
}
