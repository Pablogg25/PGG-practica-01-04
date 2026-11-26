#!/bin/bash
# Detiene el script inmediatamente si algún comando falla
set -e

# Evita que apt pregunte cosas por pantalla durante la instalación (modo no interactivo)
export DEBIAN_FRONTEND=noninteractive

# 1. Comprobar si Apache ya está instalado para no repetir el proceso
if dpkg -s apache2 >/dev/null 2>&1; then
    echo "[INFO] Apache ya está instalado en el sistema."
    # Nos aseguramos de que el servicio esté arrancado por si estaba parado
    sudo systemctl enable --now apache2
    exit 0
fi

# 2. Esperar si otro proceso automático de Ubuntu está usando apt (muy común al arrancar EC2)
echo "[INFO] Comprobando disponibilidad del gestor de paquetes..."
while sudo fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
    echo "[ESPERA] Otro proceso está usando apt. Reintentando en 5 segundos..."
    sleep 5
done

# 3. Reparar posibles instalaciones anteriores que se quedaran a medias
sudo dpkg --configure -a

# 4. Actualizar lista de paquetes e instalar Apache
echo "[INFO] Actualizando repositorios..."
sudo apt-get update -y

echo "[INFO] Instalando el servidor web Apache..."
sudo apt-get install -y apache2

# 5. Comprobar que la configuración por defecto es válida antes de arrancar
echo "[INFO] Verificando sintaxis de Apache..."
sudo apache2ctl configtest

# 6. Habilitar Apache en el arranque del sistema e iniciarlo ahora mismo
echo "[INFO] Habilitando e iniciando el servicio..."
sudo systemctl enable apache2
sudo systemctl start apache2

# 7. Verificación final de que el servicio está realmente corriendo
if systemctl is-active --quiet apache2; then
    echo "[OK] Apache instalado, verificado y funcionando correctamente."
else
    echo "[ERROR] Apache se instaló pero el servicio no logró arrancar." >&2
    exit 1
fi