FROM php:8.3-apache
RUN docker-php-ext-install pdo_mysql
WORKDIR /opt/aman
COPY server server
COPY docs/erd/01_skema.sql docs/erd/
COPY amanProject amanProject
RUN sed -i 's|/var/www/html|/opt/aman/amanProject|g' /etc/apache2/sites-available/000-default.conf && printf '<Directory /opt/aman/amanProject>\nOptions -Indexes\nRequire all granted\n</Directory>\n' >> /etc/apache2/apache2.conf
