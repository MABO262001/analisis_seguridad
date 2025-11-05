#!/bin/bash
# Script seguro para configuración inicial

yum update -y
yum install -y httpd

# Contraseña en archivo protegido
echo "DB_PASSWORD=${db_password}" > /etc/app.conf
chmod 600 /etc/app.conf
chown root:root /etc/app.conf

echo "<h1>Servidor Seguro</h1>" > /var/www/html/index.html
echo "<p>Configurado de forma segura</p>" >> /var/www/html/index.html

systemctl enable httpd
systemctl start httpd