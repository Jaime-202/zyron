import QtQuick
import Quickshell.Io
import Quickshell.Networking

// Pestana Wi-Fi: encender y apagar, redes al alcance, conectar (con contrasena si hace
// falta), desconectar y olvidar. Habla con NetworkManager a traves de Quickshell.Networking;
// lo que esto no cubre (redes ocultas, de empresa, IP fija) queda en "Avanzado" (nmtui).
Column {
    id: wifi

    spacing: 8

    signal desbloquear()


    readonly property var dispositivos: Networking.devices ? Networking.devices.values : []
    readonly property var dispositivo: dispositivos.find(d => d.type === DeviceType.Wifi) || null
    readonly property var cable: dispositivos.find(d => d.type === DeviceType.Wired && d.hasLink) || null
    readonly property bool encendido: Networking.wifiEnabled
    readonly property bool bloqueado: !Networking.wifiHardwareEnabled
    readonly property bool hayBackend: Networking.backend === NetworkBackendType.NetworkManager

    // Estado de la interfaz por nombre de red: los delegados se rehacen al reordenar.
    property string abierta: ""          // red con los botones o la contrasena a la vista
    property var errores: ({})           // nombre -> texto del ultimo fallo
    property var nuevas: ({})            // redes guardadas en esta sesion con una contrasena
    property var pendientes: ({})        // nombre -> contrasena que espera a "olvidar"
    property bool cambiando: false       // se ha pedido encender o apagar
    property var orden: []
    property bool escribiendo: false     // hay un campo de contrasena abierto: no reordenar

    function fallo(motivo) {
        switch (motivo) {
        case ConnectionFailReason.NoSecrets: return "Contraseña incorrecta o necesaria";
        case ConnectionFailReason.WifiAuthTimeout: return "La red no aceptó la contraseña";
        case ConnectionFailReason.WifiClientDisconnected: return "La red cortó la conexión";
        case ConnectionFailReason.WifiNetworkLost: return "La red ya no está al alcance";
        default: return "No se pudo conectar";
        }
    }

    function ponerError(nombre, texto) {
        const e = Object.assign({}, errores);
        if (texto === "")
            delete e[nombre];
        else
            e[nombre] = texto;
        errores = e;
    }

    function protegida(red) {
        return red.security !== WifiSecurityType.Open && red.security !== WifiSecurityType.Owe;
    }

    function empresa(red) {
        return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192,
                WifiSecurityType.Leap, WifiSecurityType.DynamicWep].indexOf(red.security) >= 0;
    }

    function glifoSenal(red) {
        const s = red.signalStrength;
        const n = s > 0.75 ? 4 : s > 0.5 ? 3 : s > 0.25 ? 2 : 1;
        const libre = ["\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"];
        const candado = ["\u{f0921}", "\u{f0924}", "\u{f0927}", "\u{f092a}"];
        return (protegida(red) ? candado : libre)[n - 1];
    }

    function reordenar() {
        if (escribiendo)
            return;
        const redes = dispositivo && dispositivo.networks ? dispositivo.networks.values : [];
        orden = redes.filter(r => r.name !== "").sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
    }

    function pulsar(red) {
        ponerError(red.name, "");
        if (abierta === red.name) {
            abierta = "";
            return;
        }
        if (red.connected || red.stateChanging) {
            abierta = red.name;
        } else if (red.known || !protegida(red)) {
            abierta = red.known ? red.name : "";    // conecta y deja a mano "Olvidar"
            red.connect();
        } else {
            abierta = red.name;     // pide la contrasena (o avisa si es de empresa)
        }
    }

    function conectarCon(red, clave) {
        ponerError(red.name, "");
        const n = Object.assign({}, nuevas);
        n[red.name] = true;
        nuevas = n;
        abierta = "";
        if (red.known) {
            // La contrasena guardada ya no vale: se olvida la red y se conecta con la nueva
            // cuando NetworkManager confirme que la ha borrado (onKnownChanged).
            const p = Object.assign({}, pendientes);
            p[red.name] = clave;
            pendientes = p;
            red.forget();
        } else {
            red.connectWithPsk(clave);
        }
    }

    // Mientras el panel esta abierto el adaptador busca redes; al cerrarlo deja de hacerlo.
    Binding {
        target: wifi.dispositivo
        when: wifi.dispositivo !== null && wifi.encendido
        property: "scannerEnabled"
        value: true
        restoreMode: Binding.RestoreBindingOrValue
    }

    Connections {
        target: wifi.dispositivo ? wifi.dispositivo.networks : null
        function onValuesChanged() { wifi.reordenar(); }
    }
    onDispositivoChanged: reordenar()
    onEscribiendoChanged: if (!escribiendo) reordenar()
    onEncendidoChanged: cambiando = false
    Component.onCompleted: reordenar()

    // La intensidad cambia sin parar: se reordena cada pocos segundos, no en cada cambio.
    Timer {
        interval: 4000
        repeat: true
        running: true
        onTriggered: wifi.reordenar()
    }
    Timer {
        // Si NetworkManager no responde, el interruptor no se queda bloqueado.
        running: wifi.cambiando
        interval: 6000
        onTriggered: wifi.cambiando = false
    }

    // Cabecera: interruptor del Wi-Fi.
    Rectangle {
        width: parent.width
        height: 52
        radius: 8
        color: Tema.superficie
        border.width: 1
        border.color: Tema.borde

        Text {
            id: iconoCabecera
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: wifi.encendido ? "\u{f05a9}" : "\u{f05aa}"
            color: wifi.encendido ? Tema.acento : Tema.secundario
            font.family: Tema.fuente
            font.pixelSize: 18
        }
        Column {
            anchors.left: iconoCabecera.right
            anchors.leftMargin: 12
            anchors.right: interruptorWifi.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            Texto {
                width: parent.width
                text: "Wi-Fi"
                font.weight: Font.DemiBold
            }
            Texto {
                width: parent.width
                mini: true
                tenue: true
                text: {
                    if (!wifi.hayBackend) return "NetworkManager no está en marcha";
                    if (wifi.bloqueado) return "Bloqueado por el modo avión o el interruptor del equipo";
                    if (!wifi.dispositivo) return "Sin adaptador Wi-Fi";
                    if (!wifi.encendido) return "Apagado";
                    const c = wifi.orden.find(r => r.connected);
                    return c ? "Conectado a " + c.name : "Sin conectar";
                }
            }
        }
        Interruptor {
            id: interruptorWifi
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            nombre: "Wi-Fi"
            activo: wifi.encendido
            esperando: wifi.cambiando
            habilitado: wifi.hayBackend && !wifi.bloqueado && wifi.dispositivo !== null
            onCambiado: nuevo => {
                wifi.cambiando = true;
                Networking.wifiEnabled = nuevo;
            }
        }
    }

    // Cable de red, si hay uno enchufado.
    Elemento {
        visible: wifi.cable !== null
        glifo: "\u{f0200}"
        titulo: "Cable de red"
        resaltado: wifi.cable !== null && wifi.cable.connected
        detalle: {
            if (!wifi.cable) return "";
            const v = wifi.cable.linkSpeed > 0 ? " · " + wifi.cable.linkSpeed + " Mb/s" : "";
            return (wifi.cable.connected ? "Conectado" : "Enchufado, sin configurar") + v;
        }
    }

    Aviso {
        id: avisoBloqueo
        visible: wifi.bloqueado
        glifo: "\u{f001d}"
        texto: fallido ? "No se ha podido desbloquear: lo bloquea el interruptor o la tecla del portátil."
                       : "El Wi-Fi está bloqueado (modo avión)."
        accion: fallido || espera.running ? "" : "Desbloquear"
        property bool fallido: false
        onPulsado: { wifi.desbloquear(); espera.start(); }
        Timer {
            id: espera
            interval: 2500
            onTriggered: avisoBloqueo.fallido = wifi.bloqueado
        }
    }

    Seccion {
        visible: wifi.encendido && wifi.dispositivo !== null
        text: "Redes disponibles"
    }

    Aviso {
        visible: wifi.encendido && wifi.dispositivo !== null && wifi.orden.length === 0
        glifo: "\u{f0349}"
        texto: "Buscando redes…"
    }

    Column {
        width: parent.width
        spacing: 2
        visible: wifi.encendido && wifi.dispositivo !== null

        Repeater {
            model: wifi.orden

            Elemento {
                id: fila
                required property var modelData
                readonly property var red: modelData
                readonly property string error: wifi.errores[red.name] || ""
                readonly property bool pideClave: wifi.abierta === red.name && !red.connected
                                                 && !red.stateChanging && wifi.protegida(red)
                                                 && (!red.known || error !== "")

                glifo: wifi.glifoSenal(red)
                titulo: red.name
                resaltado: red.connected
                ocupado: red.stateChanging || (wifi.pendientes[red.name] !== undefined)
                abierto: wifi.abierta === red.name
                colorDetalle: error !== "" ? Tema.error : (red.connected ? Tema.acento : Tema.secundario)
                detalle: {
                    if (error !== "") return error;
                    if (red.state === ConnectionState.Connecting) return "Conectando…";
                    if (red.state === ConnectionState.Disconnecting) return "Desconectando…";
                    if (red.connected) {
                        if (Networking.connectivity === NetworkConnectivity.Portal) return "Conectado · hay que iniciar sesión en la red";
                        if (Networking.connectivity === NetworkConnectivity.Limited) return "Conectado · sin acceso a internet";
                        return "Conectado";
                    }
                    if (red.known) return "Guardada";
                    return wifi.protegida(red) ? (wifi.empresa(red) ? "Red de empresa" : "Protegida") : "Abierta";
                }
                derecha: Math.round(red.signalStrength * 100) + "%"

                onPulsado: wifi.pulsar(red)

                Connections {
                    target: fila.red
                    function onConnectionFailed(motivo) {
                        wifi.ponerError(fila.red.name, wifi.fallo(motivo));
                        // Una contrasena recien escrita que no vale no se queda guardada.
                        if (wifi.nuevas[fila.red.name] && fila.red.known
                                && (motivo === ConnectionFailReason.NoSecrets || motivo === ConnectionFailReason.WifiAuthTimeout))
                            fila.red.forget();
                        if (wifi.protegida(fila.red) && !wifi.empresa(fila.red))
                            wifi.abierta = fila.red.name;
                    }
                    function onKnownChanged() {
                        const clave = wifi.pendientes[fila.red.name];
                        if (!fila.red.known && clave !== undefined) {
                            const p = Object.assign({}, wifi.pendientes);
                            delete p[fila.red.name];
                            wifi.pendientes = p;
                            fila.red.connectWithPsk(clave);
                        }
                    }
                    function onConnectedChanged() {
                        if (fila.red.connected) {
                            wifi.ponerError(fila.red.name, "");
                            const n = Object.assign({}, wifi.nuevas);
                            delete n[fila.red.name];
                            wifi.nuevas = n;
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 8

                    // Red de empresa (802.1X): necesita usuario y certificado.
                    Texto {
                        visible: fila.pideClave && wifi.empresa(fila.red)
                        width: parent.width
                        wrapMode: Text.Wrap
                        tenue: true
                        mini: true
                        text: "Esta red pide usuario y certificado. Configúrala en Avanzado."
                    }

                    // Contrasena.
                    Row {
                        visible: fila.pideClave && !wifi.empresa(fila.red)
                        width: parent.width
                        spacing: 6

                        Rectangle {
                            width: parent.width - botonVer.width - botonConectar.width - 12
                            height: 30
                            radius: 6
                            color: Tema.fondo
                            border.width: 1
                            border.color: clave.activeFocus ? Tema.acento : Tema.borde

                            TextInput {
                                id: clave
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                echoMode: botonVer.mostrar ? TextInput.Normal : TextInput.Password
                                passwordCharacter: "•"
                                color: Tema.texto
                                selectionColor: Tema.acento
                                selectedTextColor: Tema.fondo
                                font.family: Tema.fuente
                                font.pixelSize: 12
                                maximumLength: 63
                                Accessible.name: "Contraseña de " + fila.red.name
                                // WPA: de 8 a 63 caracteres.
                                readonly property bool valida: text.length >= 8
                                onAccepted: if (valida) wifi.conectarCon(fila.red, text)
                                Keys.onEscapePressed: evento => { wifi.abierta = ""; evento.accepted = true; }
                            }
                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: clave.text === ""
                                text: "Contraseña"
                                color: Tema.apagado
                                font.family: Tema.fuente
                                font.pixelSize: 12
                            }
                        }
                        Boton {
                            id: botonVer
                            property bool mostrar: false
                            glifo: mostrar ? "\u{f0209}" : "\u{f0208}"
                            nombre: mostrar ? "Ocultar la contraseña" : "Mostrar la contraseña"
                            height: 30
                            onPulsado: mostrar = !mostrar
                        }
                        Boton {
                            id: botonConectar
                            texto: "Conectar"
                            destacado: true
                            height: 30
                            activo: clave.valida
                            onPulsado: wifi.conectarCon(fila.red, clave.text)
                        }

                        // Al abrir, el cursor va al campo; mientras esta abierto no se reordena.
                        onVisibleChanged: {
                            if (visible) {
                                clave.text = "";
                                clave.forceActiveFocus();
                            }
                            wifi.escribiendo = visible;
                        }
                        Component.onDestruction: if (visible) wifi.escribiendo = false
                    }

                    // Conectada: direccion y acciones.
                    Texto {
                        id: direccion
                        visible: fila.red.connected && text !== ""
                        width: parent.width
                        mini: true
                        tenue: true
                        text: ""

                        Process {
                            running: fila.abierto && fila.red.connected && wifi.dispositivo !== null
                            command: ["nmcli", "-g", "IP4.ADDRESS", "device", "show", wifi.dispositivo ? wifi.dispositivo.name : ""]
                            stdout: StdioCollector {
                                onStreamFinished: {
                                    const ip = text.trim().split("\n")[0].split(" | ")[0];
                                    direccion.text = ip !== "" ? "Dirección IP: " + ip : "";
                                }
                            }
                        }
                    }

                    Row {
                        visible: (fila.red.connected || fila.red.known) && !fila.pideClave
                        spacing: 6
                        Boton {
                            visible: fila.red.connected
                            glifo: "\u{f0318}"
                            texto: "Desconectar"
                            onPulsado: { wifi.abierta = ""; fila.red.disconnect(); }
                        }
                        Boton {
                            visible: !fila.red.connected && fila.red.known && !fila.red.stateChanging
                            glifo: "\u{f0337}"
                            texto: "Conectar"
                            destacado: true
                            onPulsado: { wifi.abierta = ""; fila.red.connect(); }
                        }
                        Boton {
                            visible: fila.red.known
                            glifo: "\u{f0a7a}"
                            texto: "Olvidar"
                            peligro: true
                            onPulsado: { wifi.abierta = ""; fila.red.forget(); }
                        }
                    }
                }
            }
        }
    }

}
