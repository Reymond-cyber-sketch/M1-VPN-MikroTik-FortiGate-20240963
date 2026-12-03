# Laboratorio M1: VPN sitio a sitio entre MikroTik y FortiGate

**Reymond Daniel Guerrero Cruz**  
**Matrícula:** 20240963  
**Correo:** 20240963@itla.edu.do

**Link del video demostrativo:** https://www.youtube.com/watch?v=wP9M4gridek

## Propósito

Conectar una sucursal con una sede central mediante IPsec. La sucursal dispone de dos VLAN con DHCP y salida a Internet. Solo la VLAN 30 puede acceder al servidor HTTPS y SSH de la sede central; la VLAN 40 conserva Internet y tiene bloqueado el acceso a la red del servidor.

El laboratorio se ejecutó en GNS3 con dos MikroTik CHR, FortiGate y contenedores Alpine Linux. Se reutilizó la infraestructura del proyecto base y se realizaron las verificaciones de esta práctica sobre la topología adaptada. Los Cisco se sustituyeron por MikroTik; las versiones utilizadas fueron RouterOS 7.23.7 y FortiOS 7.4.12. La configuración del FortiGate se realizó por CLI.

## Topología

![Topología de M1 con nombre, matrícula, enlaces, VLAN y redes](imagenes/01-topologia.png)

El enlace azul discontinuo representa el túnel lógico IPsec. Sus paquetes atraviesan el router ISP. Las conexiones grises corresponden a la administración del laboratorio mediante la VLAN 99.

`USER-PC` es el cliente de la VLAN 30. El contenedor que conserva el nombre `CLIENT-VLAN10` funciona como cliente de la **VLAN 40** en esta práctica.

La configuración del switch está documentada en [SW-LAB.txt](configuraciones/SW-LAB.txt). Se conserva la tabla de puertos de la captura recibida durante M1:

![Tabla de VLAN y tipos de puerto del switch GNS3](imagenes/10-switch-vlan.png)

## Direccionamiento

| Equipo | Interfaz o función | Dirección | Gateway |
|---|---|---|---|
| R-SUC-20240963 | ether1, WAN | 203.0.113.98/30 | 203.0.113.97 |
| R-SUC-20240963 | VLAN30-USERS sobre ether2 | 10.24.96.1/25 | — |
| R-SUC-20240963 | VLAN40-USERS sobre ether2 | 10.24.97.1/25 | — |
| ISP-20240963 | ether7 hacia FortiGate | 198.51.100.97/30 | — |
| ISP-20240963 | ether8 hacia sucursal | 203.0.113.97/30 | — |
| ISP-20240963 | ether10 hacia NAT1 | DHCP, red 192.168.42.0/24 | 192.168.42.1 |
| FGT-20240963 | port1, WAN | 198.51.100.98/30 | 198.51.100.97 |
| FGT-20240963 | port2, IP secundaria de gestión | 192.168.178.2/24 | — |
| FGT-20240963 | port3, red del servidor | 10.24.96.129/28 | — |
| USER-PC | DHCP, VLAN 30 | 10.24.96.120/25 durante las pruebas | 10.24.96.1 |
| CLIENT-VLAN10 | DHCP, VLAN 40 | 10.24.97.120/25 durante las pruebas | 10.24.97.1 |
| WEB-CAJA | eth0, estática | 10.24.96.130/28 | 10.24.96.129 |

El puerto de gestión del FortiGate conserva también la dirección primaria 10.10.10.1/30 del proyecto base. La sucursal utiliza su enlace WAN al ISP para comunicarse con el FortiGate.

[Tabla de direccionamiento en CSV](datos/direccionamiento.csv).

## VLAN, DHCP y salida a Internet

Las interfaces VLAN 30 y 40 se crean sobre `ether2` de la sucursal. El switch transporta ambas VLAN por el enlace 802.1Q al router. Cada VLAN dispone de un servidor DHCP independiente con concesiones de una hora, gateway propio y DNS 8.8.8.8 y 1.1.1.1.

| VLAN | Subred | Pool DHCP |
|---|---|---|
| 30 | 10.24.96.0/25 | 10.24.96.10–10.24.96.120 |
| 40 | 10.24.97.0/25 | 10.24.97.10–10.24.97.120 |

El router de sucursal aplica masquerade al tráfico de Internet de cada VLAN. El ISP aplica masquerade al salir por `ether10` hacia NAT1. Se comprobó DHCP, gateway y respuesta de 8.8.8.8 desde ambos clientes.

![VLAN 30: concesión DHCP, gateway y salida a Internet](imagenes/02-dhcp-internet-vlan30.png)

![VLAN 40: concesión DHCP, gateway y salida a Internet](imagenes/03-dhcp-internet-vlan40.png)

## Túnel IPsec y exención de NAT

| Parámetro | Configuración |
|---|---|
| Negociación | IKEv2 con PSK |
| Extremo sucursal | 203.0.113.98 |
| Extremo sede central | 198.51.100.98 |
| Fase 1 | DES/SHA-256, DH grupo 14, 28 800 segundos |
| Fase 2 | ESP DES/SHA-256, PFS desactivado, 3 600 segundos |
| Red de sucursal autorizada | 10.24.96.0/25, VLAN 30 |
| Red remota | 10.24.96.128/28 |
| FortiGate | VPN-TO-WEB / VPN-TO-WEB-P2 |

DES corresponde a las opciones disponibles en la VM de evaluación utilizada; esta selección pertenece al entorno de laboratorio.

En MikroTik, la regla `M1 EXENCION NAT VPN` acepta en `srcnat` el tráfico entre 10.24.96.0/25 y 10.24.96.128/28 antes de las reglas de masquerade. En FortiGate, las políticas 1 y 2 tienen NAT deshabilitado. Los selectores solo incluyen la VLAN 30.

En las verificaciones se observó el peer MikroTik en estado `established`, dos SA ESP en estado `mature` con tráfico y un selector activo en FortiGate. Los [registros del FortiGate](evidencias/logs-vpn.log) también contienen los eventos de instalación de SA y activación de fase 2.

La siguiente tabla gráfica transcribe los resultados de consola compartidos durante M1. El extracto textual se conserva en [asociaciones-ipsec.txt](evidencias/asociaciones-ipsec.txt).

![Transcripción de resultados: peer establecido, dos SA maduras y selector activo en FortiGate](imagenes/09-asociaciones-ipsec.png)

## Acceso selectivo al servidor

Las políticas del FortiGate autorizan PING, HTTPS y SSH entre la interfaz VPN y WEB-CAJA. El acceso web utiliza HTTPS en el puerto 443; SSH escucha en el puerto 22 con el usuario `labuser` y el acceso de root deshabilitado.

Desde la VLAN 30 se obtuvo `HTTP/1.1 200 OK` y se inició sesión SSH en WEB-CAJA.

![Respuesta HTTPS correcta desde VLAN 30](imagenes/04-https-vlan30.png)

![Sesión SSH desde VLAN 30 con hostname y usuario del servidor](imagenes/05-ssh-vlan30.png)

En la sucursal, `M1 BLOQUEO VLAN40 A SERVIDORES` descarta el tráfico que entra por VLAN40-USERS hacia 10.24.96.128/28 y registra el bloqueo con el prefijo `M1-V40-DENY`. Las pruebas HTTPS y SSH desde la VLAN 40 expiraron mientras el servidor estaba disponible desde la VLAN 30.

![VLAN 40: conexiones HTTPS y SSH bloqueadas](imagenes/06-vlan40-bloqueada.png)

La captura anterior incluye también un intento de traceroute ICMP desde la VLAN 30 que solo mostró el primer salto. La verificación posterior utilizó TCP/443 y alcanzó el servidor, como se describe a continuación.

## Traceroute y dependencia del túnel

Se ejecutó traceroute TCP hacia el puerto 443 desde USER-PC. El resultado original está en [traceroute-tcp.txt](evidencias/traceroute-tcp.txt):

```text
1  10.24.96.1    0.889 ms
2  *
3  10.24.96.130  4.517 ms
```

El destino respondió en el tercer salto. El asterisco indica que el salto intermedio no respondió a esa sonda. La ruta se verificó junto con las SA y las pruebas de caída y recuperación del túnel.

Al deshabilitar la interfaz VPN-TO-WEB, la solicitud HTTPS expiró y el mismo cliente mantuvo respuesta de 8.8.8.8. Al habilitarla de nuevo se recuperó `HTTP/1.1 200 OK`.

![VPN deshabilitada: HTTPS expira e Internet permanece disponible](imagenes/07-vpn-desactivada.png)

![VPN habilitada de nuevo: se recupera la respuesta HTTPS](imagenes/08-vpn-restablecida.png)

Los logs del FortiGate registran:

| Hora original del FortiGate, UTC−08:00 | Evento |
|---|---|
| 2026-12-02 17:05:35 | tunnel-down y phase2-down |
| 2026-12-02 17:07:05 | tunnel-up y phase2-up |

Se conservaron las horas y zonas originales de los registros. La interfaz puede dejar de transportar tráfico antes de que el resumen elimine las SA anteriores; la comprobación utiliza el estado administrativo, el tráfico y los eventos registrados.

## Archivos de configuración

| Archivo | Contenido |
|---|---|
| [R-SUC-20240963.rsc](configuraciones/R-SUC-20240963.rsc) | Export de la sucursal: VLAN, DHCP, NAT, filtros e IPsec |
| [ISP-20240963.rsc](configuraciones/ISP-20240963.rsc) | Export del ISP: enlaces, cliente DHCP y NAT |
| [FGT-20240963.conf](configuraciones/FGT-20240963.conf) | Extracto funcional de M1: interfaces, direcciones, VPN, rutas, políticas, DNS y logging |
| [SW-LAB.txt](configuraciones/SW-LAB.txt) | Tabla de puertos, VLAN y conexiones del switch integrado de GNS3 |
| [USER-PC/interfaces](configuraciones/USER-PC/interfaces) | Red del cliente de VLAN 30 |
| [CLIENT-VLAN10/interfaces](configuraciones/CLIENT-VLAN10/interfaces) | Red del cliente de VLAN 40 |
| [WEB-CAJA/interfaces](configuraciones/WEB-CAJA/interfaces) | Dirección estática del servidor |
| [WEB-CAJA/sshd_m1.conf](configuraciones/WEB-CAJA/sshd_m1.conf) | Servicio SSH del servidor |

El extracto del FortiGate conserva los elementos utilizados por M1 y las dependencias de la política de actualización del servidor. El túnel REMOTE-SSH inactivo y los objetos predeterminados ajenos a M1 no se incluyen. En el FortiGate se reutilizaron los IDs 1, 2 y 3 de rutas y políticas.

Los archivos públicos omiten la PSK, las contraseñas y las claves privadas. Para preparar las copias de la sucursal y el FortiGate con una PSK compartida, ejecutar desde la carpeta del repositorio:

```bash
python3 scripts/generar-configs-privadas.py
```

El programa solicita la PSK sin mostrarla y guarda ambos archivos en `privado/`, excluida mediante `.gitignore`. Los archivos públicos se proporcionan para documentación; las copias generadas localmente incorporan la PSK necesaria para restaurar la VPN. Los exports MikroTik deben aplicarse sobre una instancia preparada para la restauración, ya que contienen comandos `add`.

## Arranque del servidor

WEB-CAJA utiliza `/bin/sh /etc/network/m1-start-web.sh` como Start command de GNS3. El [script de arranque](scripts/m1-start-web.sh) restaura SSH desde la caché local cuando es necesario, recupera las claves y el usuario desde los datos privados del proyecto e inicia Nginx en primer plano.

La caché del servidor incluye OpenSSL y libssl3 compatibles con libcrypto3. Tras el reinicio se verificaron los puertos 22 y 443, la respuesta HTTPS y la autenticación SSH. Los datos privados de autenticación permanecen en el proyecto local y se excluyen de este repositorio.

El [script de preparación de la caché web](scripts/preparar-cache-web.sh) conserva el procedimiento utilizado para resolver las dependencias del servidor. El proyecto utiliza las imágenes locales `lab-web:1.0` y `lab-client:1.0`; este repositorio documenta la configuración y no contiene las imágenes de las máquinas virtuales o de Docker.

## Organización

- `configuraciones/`: configuraciones de equipos y archivos de red de los contenedores.
- `imagenes/`: capturas reales de M1 y topología en PNG/SVG.
- `diagramas/`: fuente DOT del diagrama.
- `datos/`: tabla de direccionamiento CSV.
- `evidencias/`: registros originales del FortiGate y traceroute TCP.
- `scripts/`: scripts de arranque, preparación y generación local de configuraciones.
