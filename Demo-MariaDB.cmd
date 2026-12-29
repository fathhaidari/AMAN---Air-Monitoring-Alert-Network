@echo off
docker exec -it aman-db sh -c "exec mariadb -uaman -p$MARIADB_PASSWORD db_aman"
