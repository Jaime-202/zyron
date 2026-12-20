import QtQuick

// Interruptor de encendido. Mientras "esperando" (el cambio aun no se ha aplicado) se ve a
// medio camino y no admite otra pulsacion.
Rectangle {
    id: interruptor

    property bool activo: false
    property bool esperando: false
    property bool habilitado: true
    property string nombre: ""

    signal cambiado(bool nuevo)

    implicitWidth: 40
    implicitHeight: 22
    radius: 11
    color: activo ? Tema.acento : Tema.superficie2
    border.width: 1
    border.color: activo ? Tema.acento : (zona.containsMouse ? Tema.secundario : Tema.borde)
    opacity: habilitado ? (esperando ? 0.6 : 1) : 0.4

    activeFocusOnTab: habilitado
    Accessible.role: Accessible.CheckBox
    Accessible.name: nombre
    Accessible.checkable: true
    Accessible.checked: activo
    Keys.onSpacePressed: evento => { pulsar(); evento.accepted = true; }
    Keys.onReturnPressed: evento => { pulsar(); evento.accepted = true; }

    function pulsar() {
        if (habilitado && !esperando)
            cambiado(!activo);
    }

    Behavior on color { ColorAnimation { duration: Tema.rapido } }

    Rectangle {
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: interruptor.activo ? parent.width - width - 4 : 4
        color: interruptor.activo ? Tema.fondo : Tema.secundario
        Behavior on x { NumberAnimation { duration: Tema.rapido; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 14
        color: "transparent"
        border.color: Tema.texto
        border.width: 2
        visible: interruptor.activeFocus
    }

    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: interruptor.habilitado ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: interruptor.pulsar()
    }
}
