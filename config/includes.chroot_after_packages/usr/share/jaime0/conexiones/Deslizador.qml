import QtQuick

// Deslizador de volumen (0..1, hasta 1.5 con "maximo"). Avisa en cada movimiento: el volumen
// se cambia en directo. Rueda del raton: de 5 en 5 %. Flechas con el foco: de 5 en 5 %.
Item {
    id: deslizador

    property real valor: 0
    property real maximo: 1
    property real mostrado: valor
    property bool apagado: false
    property string nombre: ""
    readonly property bool arrastrando: zona.pressed

    signal movido(real nuevo)

    implicitWidth: 200
    implicitHeight: 22

    onValorChanged: if (!zona.pressed) mostrado = valor

    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: nombre
    Keys.onLeftPressed: evento => { paso(-0.05); evento.accepted = true; }
    Keys.onRightPressed: evento => { paso(0.05); evento.accepted = true; }

    function paso(d) {
        const v = Math.max(0, Math.min(maximo, Math.round((valor + d) * 20) / 20));
        mostrado = v;
        movido(v);
    }

    readonly property real fraccion: Math.max(0, Math.min(1, mostrado / maximo))

    Rectangle {
        id: carril
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        color: Tema.borde
    }

    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: asa.x + asa.width / 2
        height: 6
        radius: 3
        color: deslizador.apagado ? Tema.apagado : Tema.acento
    }

    Rectangle {
        id: asa
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: deslizador.fraccion * (deslizador.width - width)
        color: zona.pressed || zona.containsMouse || deslizador.activeFocus ? Tema.texto
               : (deslizador.apagado ? Tema.apagado : Tema.acento)
        border.width: deslizador.activeFocus ? 2 : 0
        border.color: Tema.acento
    }

    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        function fijar(x) {
            const ancho = deslizador.width - asa.width;
            const f = ancho > 0 ? Math.max(0, Math.min(1, (x - asa.width / 2) / ancho)) : 0;
            deslizador.mostrado = Math.round(f * deslizador.maximo * 100) / 100;
            deslizador.movido(deslizador.mostrado);
        }

        onPressed: evento => fijar(evento.x)
        onPositionChanged: evento => {
            if (pressed)
                fijar(evento.x);
        }
        onCanceled: deslizador.mostrado = deslizador.valor
        onWheel: evento => deslizador.paso(evento.angleDelta.y > 0 ? 0.05 : -0.05)
    }
}
