//@ pragma Env QT_QUICK_BACKEND=software
// Panel de conexiones de ZYRON: Wi-Fi, Bluetooth y sonido. Lo abre "jaime0-conexiones" al
// pulsar esos iconos de la barra y se cierra al pulsar fuera, con Escape o con el mismo
// icono:
//   JAIME0_PESTANA=wifi quickshell -p /usr/share/jaime0/conexiones/shell.qml
// Se coloca junto a la barra, a la derecha. Color de acento y animaciones salen de
// ~/.config/jaime0/generado/widgets.json y la posicion de la barra de waybar.json (los
// escribe jaime0-ajustes). Se dibuja por software, como Ajustes.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: raiz

    readonly property var pestanas: [
        { id: "wifi", glifo: "\u{f05a9}", texto: "Wi-Fi" },
        { id: "bluetooth", glifo: "\u{f00af}", texto: "Bluetooth" },
        { id: "sonido", glifo: "\u{f057e}", texto: "Sonido" }
    ]
    property string pestana: {
        const p = Quickshell.env("JAIME0_PESTANA");
        return ["wifi", "bluetooth", "sonido"].indexOf(p) >= 0 ? p : "wifi";
    }
    property bool barraAbajo: false

    readonly property string generado: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
                                       + "/jaime0/generado/"

    // La herramienta completa de cada pestana: se abre aparte y el panel se cierra.
    readonly property var avanzadas: ({
        wifi: { texto: "Más opciones de red", orden: ["kitty", "--class", "nmtui-flotante", "-e", "nmtui"] },
        bluetooth: { texto: "Más opciones de Bluetooth", orden: ["blueman-manager"] },
        sonido: { texto: "Más opciones de sonido", orden: ["pavucontrol"] }
    })
    function avanzado() {
        Quickshell.execDetached(avanzadas[pestana].orden);
        Qt.quit();
    }

    // Quita el bloqueo por software (modo avion) del Wi-Fi o del Bluetooth.
    function desbloquear(tipo) {
        Quickshell.execDetached(["jaime0-conexiones", "desbloquear", tipo]);
    }

    settings.watchFiles: false

    FileView {
        path: raiz.generado + "widgets.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (/^#[0-9a-fA-F]{6}$/.test(d.acento || ""))
                    Tema.acento = d.acento;
                if (["no", "sutil", "suave"].indexOf(d.animaciones) >= 0)
                    Tema.nivel = d.animaciones;
            } catch (e) {
            }
        }
    }

    FileView {
        path: raiz.generado + "waybar.json"
        printErrors: false
        onLoaded: {
            try {
                raiz.barraAbajo = JSON.parse(text()).position === "bottom";
            } catch (e) {
            }
        }
    }

    // jaime0-conexiones, con el panel ya abierto: el mismo icono lo cierra; otro cambia
    // de pestana.
    IpcHandler {
        target: "conexiones"

        function alternar(p: string): void {
            if (p === raiz.pestana)
                Qt.quit();
            else if (["wifi", "bluetooth", "sonido"].indexOf(p) >= 0)
                raiz.pestana = p;
        }

        function cerrar(): void {
            Qt.quit();
        }
    }

    PanelWindow {
        id: ventana

        anchors.top: !raiz.barraAbajo
        anchors.bottom: raiz.barraAbajo
        anchors.right: true
        margins.top: 6
        margins.bottom: 6
        margins.right: 8

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "jaime0-conexiones"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        color: "transparent"

        implicitWidth: 400
        // Crece con el contenido hasta el 80 % de la pantalla; despues, desplazamiento.
        readonly property int alto_maximo: screen ? Math.round(screen.height * 0.8) : 700
        implicitHeight: Math.min(alto_maximo, cabecera.height + contenido.implicitHeight + pie.height + 34)

        // Pulsar fuera del panel lo cierra.
        HyprlandFocusGrab {
            windows: [ventana]
            active: ventana.visible
            onCleared: Qt.quit()
        }

        Rectangle {
            id: caja
            anchors.fill: parent
            radius: 12
            color: Tema.fondo
            border.width: 1
            border.color: Tema.borde
            clip: true

            // Entrada: aparece y se desliza unos pixeles desde la barra.
            opacity: 0
            transform: Translate { id: desplazamiento }
            Component.onCompleted: {
                if (Tema.rapido === 0) {
                    opacity = 1;
                    return;
                }
                desplazamiento.y = raiz.barraAbajo ? 10 : -10;
                entrada.start();
            }
            ParallelAnimation {
                id: entrada
                NumberAnimation { target: caja; property: "opacity"; to: 1; duration: Tema.rapido + 60; easing.type: Easing.OutCubic }
                NumberAnimation { target: desplazamiento; property: "y"; to: 0; duration: Tema.rapido + 60; easing.type: Easing.OutCubic }
            }

            FocusScope {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Qt.quit()

                // Pestanas
                Rectangle {
                    id: cabecera
                    x: 12
                    y: 12
                    width: parent.width - 24
                    height: 38
                    radius: 8
                    color: Tema.superficie
                    border.width: 1
                    border.color: Tema.borde

                    Row {
                        anchors.fill: parent
                        anchors.margins: 3

                        Repeater {
                            model: raiz.pestanas

                            Rectangle {
                                id: boton
                                required property var modelData
                                readonly property bool elegida: raiz.pestana === modelData.id

                                width: (cabecera.width - 6) / raiz.pestanas.length
                                height: parent.height
                                radius: 6
                                color: elegida ? Tema.superficie2 : (zona.containsMouse ? Qt.rgba(1, 1, 1, 0.03) : "transparent")
                                border.width: elegida ? 1 : 0
                                border.color: Tema.borde

                                activeFocusOnTab: true
                                Accessible.role: Accessible.PageTab
                                Accessible.name: modelData.texto
                                Keys.onReturnPressed: raiz.pestana = modelData.id
                                Keys.onSpacePressed: raiz.pestana = modelData.id

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: boton.modelData.glifo
                                        color: boton.elegida ? Tema.acento : Tema.secundario
                                        font.family: Tema.fuente
                                        font.pixelSize: 14
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: boton.modelData.texto
                                        color: boton.elegida ? Tema.texto : Tema.secundario
                                        font.family: Tema.fuente
                                        font.pixelSize: 12
                                        font.weight: boton.elegida ? Font.DemiBold : Font.Normal
                                    }
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 3
                                    width: boton.elegida ? 18 : 0
                                    height: 2
                                    radius: 1
                                    color: Tema.acento
                                    Behavior on width { NumberAnimation { duration: Tema.rapido } }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: -2
                                    radius: 8
                                    color: "transparent"
                                    border.color: Tema.texto
                                    border.width: 2
                                    visible: boton.activeFocus
                                }

                                MouseArea {
                                    id: zona
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: raiz.pestana = boton.modelData.id
                                }
                            }
                        }
                    }
                }

                Flickable {
                    id: desplazable
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: cabecera.bottom
                    anchors.topMargin: 10
                    anchors.bottom: pie.top
                    clip: true
                    contentWidth: width
                    contentHeight: contenido.implicitHeight + 10
                    boundsBehavior: Flickable.StopAtBounds

                    // Solo se carga la pestana a la vista: las otras no hablan con su servicio.
                    Loader {
                        id: contenido
                        x: 12
                        width: desplazable.width - 24
                        sourceComponent: raiz.pestana === "wifi" ? wifi
                                       : raiz.pestana === "bluetooth" ? bluetooth : sonido
                        onLoaded: desplazable.contentY = 0
                    }
                }

                // Pie: la herramienta completa de la pestana.
                Item {
                    id: pie
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 46

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: 1
                        color: Tema.borde
                    }
                    Boton {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        glifo: "\u{f0493}"
                        texto: raiz.avanzadas[raiz.pestana].texto
                        onPulsado: raiz.avanzado()
                    }
                }

                // Indicador de desplazamiento
                Rectangle {
                    visible: desplazable.contentHeight > desplazable.height
                    anchors.right: parent.right
                    anchors.rightMargin: 3
                    y: desplazable.y + desplazable.visibleArea.yPosition * desplazable.height
                    width: 3
                    height: desplazable.visibleArea.heightRatio * desplazable.height
                    radius: 1
                    color: desplazable.moving ? Tema.secundario : Tema.borde
                }
            }
        }
    }

    Component {
        id: wifi
        Wifi {
            onDesbloquear: raiz.desbloquear("wifi")
        }
    }
    Component {
        id: bluetooth
        Bluetooth {
            onDesbloquear: raiz.desbloquear("bluetooth")
        }
    }
    Component {
        id: sonido
        Sonido {}
    }
}
