#!/bin/bash

# Mostramos los comandos y detenemos el script si hay algún error
set -ex

# Guardamos la ruta del repositorio antes de cambiar de directorio
REPO_DIR="$(cd .. && pwd)"

# Cargamos las variables del archivo .env
source .env

# Descargamos WordPress en la carpeta temporal
cd /tmp
curl -fL https://wordpress.org/latest.tar.gz -o wordpress.tar.gz

# Descomprimimos WordPress
tar -xzf wordpress.tar.gz

# Creamos las carpetas necesarias
mkdir -p /var/www/html
mkdir -p /var/www/html/wordpress

# Copiamos WordPress dentro de su propia carpeta
cp -a /tmp/wordpress/. /var/www/html/wordpress/

# Creamos la base de datos si todavía no existe
mysql -u root <<< "CREATE DATABASE IF NOT EXISTS $WORDPRESS_DB_NAME CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"

# Creamos el usuario de MySQL si todavía no existe
mysql -u root <<< "CREATE USER IF NOT EXISTS '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL' IDENTIFIED BY '$WORDPRESS_DB_PASSWORD'"

# Damos permisos al usuario sobre la base de datos
mysql -u root <<< "GRANT ALL PRIVILEGES ON $WORDPRESS_DB_NAME.* TO '$WORDPRESS_DB_USER'@'$IP_CLIENTE_MYSQL'"

# Creamos wp-config.php solamente si todavía no existe
if [ ! -f /var/www/html/wordpress/wp-config.php ]; then

    # Copiamos el archivo de configuración de ejemplo
    cp /var/www/html/wordpress/wp-config-sample.php /var/www/html/wordpress/wp-config.php

    # Sustituimos los datos de conexión a MySQL
    sed -i "s/database_name_here/$WORDPRESS_DB_NAME/" /var/www/html/wordpress/wp-config.php
    sed -i "s/username_here/$WORDPRESS_DB_USER/" /var/www/html/wordpress/wp-config.php
    sed -i "s/password_here/$WORDPRESS_DB_PASSWORD/" /var/www/html/wordpress/wp-config.php
    sed -i "s/localhost/$WORDPRESS_DB_HOST/" /var/www/html/wordpress/wp-config.php

    # Configuramos las direcciones de WordPress
    sed -i "/DB_COLLATE/a define('WP_SITEURL', 'https://$SERVER_NAME/wordpress');" /var/www/html/wordpress/wp-config.php
    sed -i "/WP_SITEURL/a define('WP_HOME', 'https://$SERVER_NAME');" /var/www/html/wordpress/wp-config.php

    # Eliminamos las claves de seguridad de ejemplo
    sed -i "/AUTH_KEY/d" /var/www/html/wordpress/wp-config.php
    sed -i "/SECURE_AUTH_KEY/d" /var/www/html/wordpress/wp-config.php
    sed -i "/LOGGED_IN_KEY/d" /var/www/html/wordpress/wp-config.php
    sed -i "/NONCE_KEY/d" /var/www/html/wordpress/wp-config.php
    sed -i "/AUTH_SALT/d" /var/www/html/wordpress/wp-config.ph
    sed -i "/SECURE_AUTH_SALT/d" /var/www/html/wordpress/wp-config.php
    sed -i "/LOGGED_IN_SALT/d" /var/www/html/wordpress/wp-config.php
    sed -i "/NONCE_SALT/d" /var/www/html/wordpress/wp-config.php

    # Descargamos nuevas claves de seguridad de WordPress
    SECURITY_KEYS=$(curl -fsSL https://api.wordpress.org/secret-key/1.1/salt/)

    # Comprobamos que se han descargado las claves
    if [ -z "$SECURITY_KEYS" ]; then
        echo "Error: no se han podido descargar las claves de seguridad."
        exit 1
    fi

    # Quitamos los saltos de línea y sustituimos las barras
    SECURITY_KEYS=$(echo "$SECURITY_KEYS" | tr '\n' ' ' | tr / _)

    # Insertamos las nuevas claves en wp-config.php
    sed -i "/@-/a $SECURITY_KEYS" /var/www/html/wordpress/wp-config.php

else

    echo "wp-config.php ya existe. Se conserva la configuración actual."

fi

# Copiamos el index.php de WordPress a la raíz del servidor
cp /var/www/html/wordpress/index.php /var/www/html/index.php

# Modificamos index.php para que cargue WordPress desde su carpeta
sed -i "s#wp-blog-header.php#wordpress/wp-blog-header.php#" /var/www/html/index.php

# Copiamos el .htaccess principal a la raíz del servidor
cp "$REPO_DIR/htaccess/.htaccess" /var/www/html/.htaccess

# Copiamos el .htaccess específico al panel de administración
cp "$REPO_DIR/htaccess/wp-admin.htaccess" /var/www/html/wordpress/wp-admin/.htaccess

# Asignamos los archivos al usuario y grupo de Apache
chown -R www-data:www-data /var/www/html

# Damos permisos 755 a los directorios
find /var/www/html -type d -exec chmod 755 {} \;

# Damos permisos 644 a los archivos
find /var/www/html -type f -exec chmod 644 {} \;

# Protegemos especialmente el archivo de configuración
chmod 640 /var/www/html/wordpress/wp-config.php

# Reiniciamos Apache para aplicar los cambios
systemctl restart apache2

echo "Instalación de WordPress en su propio directorio completada correctamente."
