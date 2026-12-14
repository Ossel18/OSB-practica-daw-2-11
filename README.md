# Práctica 2.4 – Despliegue automatizado de WordPress en AWS EC2 y réplica en otra instancia

**Módulo:** Despliegue de Aplicaciones Web  
**Ciclo:** Desarrollo de Aplicaciones Web (DAW 2)  
**Curso académico:** 2026/2027  

---

## 1. Introducción

En esta práctica se realiza el despliegue automatizado de WordPress en una instancia EC2 de AWS mediante scripts Bash.

En la primera parte se prepara el servidor, se instala el entorno LAMP, se configura HTTPS mediante un certificado autofirmado y se despliega WordPress con medidas básicas de seguridad.

En la segunda parte se realiza una copia de seguridad del sitio y se restaura en la instancia EC2 de otro compañero, conservando la configuración propia del servidor de destino.

## 2. Preparación en AWS

Se ha utilizado una instancia EC2 con Ubuntu Server 24.04 LTS. Se ha configurado el grupo de seguridad para permitir las conexiones necesarias:

- Puerto 22: SSH.
- Puerto 80: HTTP.
- Puerto 443: HTTPS.

También se ha asociado una IP elástica a la instancia para mantener una dirección pública fija.

![Evidencia 1: Preparación de AWS](evidencias/evidencia01.png)

## 3. Estructura del repositorio

Se ha creado un repositorio en GitHub llamado `practica-daw-2-11`, con la siguiente estructura:

```text
practica-daw-2-11/
├── README.md
├── .gitignore
├── evidencias/
├── conf/
│   ├── 000-default.conf
│   └── default-ssl.conf
├── htaccess/
│   ├── .htaccess
│   └── wp-admin.htaccess
└── scripts/
    ├── .env.example
    ├── install_lamp.sh
    ├── setup_https.sh
    ├── deploy_wordpress_root_directory.sh
    ├── deploy_wordpress_own_directory.sh
    ├── backup_wordpress.sh
    ├── restore_wordpress.sh
    └── replicate_to_remote.sh
```

## 4. Parte A. Despliegue automatizado en la instancia propia

### 4.1. Configuración del archivo .env (A1)

Se ha creado el archivo `scripts/.env` a partir de `.env.example`.

En él se configuran las variables necesarias para el despliegue:

- `WORDPRESS_DB_NAME`: nombre de la base de datos.
- `WORDPRESS_DB_USER`: usuario de MySQL.
- `WORDPRESS_DB_PASSWORD`: contraseña del usuario de MySQL.
- `WORDPRESS_DB_HOST`: servidor de la base de datos.
- `IP_CLIENTE_MYSQL`: dirección desde la que se permite conectar al usuario.
- `SERVER_NAME`: IP elástica de la instancia.
- `CERT_ORGANIZATION`: organización que aparece en el certificado.
- `IP_ADMIN`: IP pública desde la que se permite acceder a la administración.


### 4.2. Instalación del entorno LAMP (A2)

Se ha creado el script `install_lamp.sh` para automatizar la instalación de los componentes necesarios:

- Apache como servidor web.
- MySQL como sistema gestor de bases de datos.
- PHP y sus extensiones necesarias para WordPress.

También se copia la configuración del sitio de Apache, se activa el módulo `rewrite` y se elimina el archivo `index.html` que viene por defecto.

En la configuración de Apache se incluye `AllowOverride All`, que permite utilizar las reglas del archivo `.htaccess`.

![Evidencia 2: Instalación LAMP](evidencias/evidencia02-1.png)

### 4.3. Configuración HTTPS con certificado autofirmado (A3)

Se ha creado el script `setup_https.sh` para configurar una conexión HTTPS.

El certificado se genera mediante OpenSSL y contiene la IP elástica de la instancia en el campo `subjectAltName` (SAN).

El script realiza las siguientes operaciones:

1. Comprueba si ya existe un certificado válido para la IP configurada.
2. Genera el certificado y su clave privada si es necesario.
3. Copia y configura el sitio SSL de Apache.
4. Activa la redirección de HTTP a HTTPS.
5. Activa el módulo SSL y el sitio HTTPS.
6. Comprueba la configuración de Apache y recarga el servicio.

Al utilizar un certificado autofirmado, el navegador muestra un aviso de seguridad. Esto es normal porque el certificado no ha sido firmado por una autoridad certificadora reconocida.

![Evidencia 3: Configuración HTTPS](evidencias/evidencia02-2.png)

### 4.4. Despliegue de WordPress (A4 / A5)

Se ha preparado el despliegue de WordPress mediante scripts Bash.

Se puede instalar WordPress de dos maneras:

- **A4:** instalación directamente en `/var/www/html`.
- **A5:** instalación en `/var/www/html/wordpress`, manteniendo el acceso público desde la raíz del servidor.

Se utiliza uno de los dos modos de instalación. El script realiza las siguientes operaciones:

1. Descarga y descomprime WordPress en `/tmp`.
2. Copia los archivos al directorio correspondiente.
3. Crea la base de datos y el usuario de MySQL.
4. Genera `wp-config.php` a partir de `wp-config-sample.php`.
5. Configura los datos de conexión a la base de datos.
6. Sustituye las claves de seguridad de ejemplo por unas nuevas.
7. Copia los archivos `.htaccess`.
8. Configura el propietario y los permisos de los archivos.
9. Reinicia Apache.

Se utilizan `IF NOT EXISTS` y `cp -a` para permitir que el script se ejecute varias veces sin borrar la base de datos ni el contenido existente.

![Evidencia 4: Despliegue de WordPress](evidencias/evidencia03.png)

### 4.5. Seguridad mediante .htaccess (A6)

Se han creado dos archivos para añadir medidas básicas de seguridad.

El archivo `.htaccess` principal incluye:

- Bloqueo del acceso directo a `wp-config.php`.
- Restricción del acceso a `wp-login.php` para la IP de administración.
- Reglas de reescritura necesarias para los enlaces permanentes de WordPress.

El archivo `wp-admin.htaccess` restringe el acceso al directorio de administración, permitiendo el acceso a `admin-ajax.php`, que también puede utilizarse desde la parte pública del sitio.

Se sustituye `IP_ADMIN_HERE` por la IP configurada en el archivo `.env`.

![Evidencia 5: Seguridad mediante htaccess](evidencias/evidencia04.png)

### 4.6. Instalación y configuración de WordPress (A7)

Una vez desplegado WordPress, se ha accedido a través de HTTPS para completar su instalación desde el navegador.

Se ha configurado el título del sitio, el usuario administrador, la contraseña y el correo electrónico.

Después se han realizado las siguientes operaciones:

1. Activar los enlaces permanentes utilizando la opción «Nombre de la entrada».
2. Crear una entrada con una imagen destacada.
3. Crear otra entrada con un enlace interno a la primera.
4. Instalar y activar un plugin.

Estas operaciones permiten comprobar que WordPress funciona correctamente y generan contenido que posteriormente se utilizará en la réplica.

![Evidencia 6: Instalación y contenido de WordPress](evidencias/evidencia05.png)




## 6. Preguntas del apartado B4

### 1. ¿Qué diferencia hay entre replicar la receta (los scripts) y replicar los datos? ¿Qué se perdería si solo copiaras `/var/www/html` a la otra instancia?

Replicar la receta consiste en copiar los scripts y archivos de configuración necesarios para instalar WordPress desde cero. Replicar los datos consiste en trasladar la información que contiene la página, como las entradas, los usuarios, los ajustes, los temas, los plugins y las imágenes.

Si solamente se copiara `/var/www/html`, se trasladarían los archivos de WordPress y parte de su contenido, pero no la base de datos MySQL. Por tanto, se perderían las entradas, los usuarios, los ajustes y el resto de información almacenada en la base de datos.

### 2. ¿Por qué se usa `wp search-replace` y no un `sed` sobre `wordpress.sql`?

Se utiliza `wp search-replace` porque WordPress almacena algunos datos en formato serializado de PHP.

Estos datos incluyen información sobre la longitud de las cadenas. Si se cambia una dirección mediante `sed`, puede variar su longitud y provocar que los datos serializados dejen de ser válidos.

WP-CLI reconoce este formato y actualiza las direcciones correctamente, manteniendo la integridad de la información.

### 3. ¿Por qué no se puede replicar directamente de una instalación en la raíz a una en su propio directorio?

Porque los dos modos de instalación tienen estructuras y configuraciones diferentes.

En una instalación en la raíz, WordPress está directamente en `/var/www/html`. En una instalación en su propio directorio, los archivos están en `/var/www/html/wordpress`, aunque la web se muestra desde la raíz.

También cambian las rutas y las constantes `WP_SITEURL` y `WP_HOME`. Por eso, los dos servidores deben utilizar el mismo modo de instalación antes de realizar la restauración.

### 4. ¿Qué pasaría si `deploy_wordpress_root_directory.sh` usara `DROP DATABASE IF EXISTS` y lo ejecutaras en una instancia con contenido?

Se eliminaría completamente la base de datos existente antes de crearla de nuevo.

Esto provocaría la pérdida de todas las entradas, usuarios, comentarios, ajustes y demás información almacenada en ella.

Por eso se utiliza `CREATE DATABASE IF NOT EXISTS`, que permite ejecutar el script varias veces sin eliminar los datos existentes.

### 5. ¿Qué información sensible hay en el repositorio, en `.env` y en el paquete, y cómo la has protegido?

En el repositorio no deben aparecer contraseñas ni datos privados. Se utiliza `.env.example` con valores de ejemplo y `.gitignore` para excluir `.env` y los paquetes de copia de seguridad.

El archivo `.env` contiene las contraseñas de la base de datos y otros datos de configuración. Se protege evitando subirlo a GitHub y restringiendo sus permisos.

El paquete de copia de seguridad contiene la base de datos, los usuarios, sus correos electrónicos, los hashes de sus contraseñas y los archivos del sitio. Se protege mediante permisos restringidos, comprobación de integridad con SHA-256 y eliminación del paquete de las dos instancias después de completar la réplica.

### 6. ¿Por qué avisa el navegador con tu certificado si la conexión va cifrada? ¿Qué cambiaría con uno de Let's Encrypt o con uno firmado por la CA del aula?

El navegador avisa porque el certificado utilizado es autofirmado. Aunque la conexión HTTPS está cifrada, el certificado no ha sido emitido por una autoridad certificadora en la que el navegador confíe.

Con un certificado de Let's Encrypt, el navegador confiaría en el certificado porque está firmado por una autoridad certificadora reconocida, siempre que se cumplan los requisitos de validación.

Con un certificado firmado por la CA del aula, el navegador tampoco mostraría el aviso si esa CA estuviera instalada y reconocida como autoridad de confianza en el equipo.

## 7. Conclusión

Con esta práctica se ha aprendido a automatizar el despliegue de WordPress en AWS EC2 mediante scripts Bash.

Se ha instalado y configurado el entorno LAMP, se ha habilitado HTTPS mediante un certificado autofirmado y se han aplicado medidas básicas de seguridad mediante archivos `.htaccess`.

También se ha trabajado con copias de seguridad y restauración de WordPress, utilizando MySQL, `mysqldump`, SSH, SCP y WP-CLI para trasladar el contenido de una instancia a otra.

La práctica permite comprender la diferencia entre desplegar una aplicación desde cero y replicar tanto su configuración como sus datos.

