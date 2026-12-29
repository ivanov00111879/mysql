#!/bin/bash
set -e

ROOT_PASS="OtusLinux#2026"
REPL_PASS="Slave#2026"
MASTER_IP="192.168.56.10"

# Установка репозитория Percona и Percona Server 8.4 LTS
dnf install -y https://percona.com
percona-release setup ps-84-lts
dnf install -y percona-server-server

# Конфигурация Replica с фильтрацией таблиц
cat <<EOF > /etc/my.cnf.d/replication.cnf
[mysqld]
server-id = 2
log-bin = mysql-bin
relay-log = mysql-relay-bin
read-only = ON
gtid-mode = ON
enforce-gtid-consistency = ON
log-replica-updates = ON
replicate-ignore-table = bet.events_on_demand
replicate-ignore-table = bet.v_same_event
EOF

systemctl enable --now mysqld

# Смена пароля root и создание пустой БД bet
TEMP_PASS=$(grep 'temporary password' /var/log/mysqld.log | awk '{print $NF}')
mysql --connect-expired-password -uroot -p"${TEMP_PASS}" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${ROOT_PASS}';
CREATE DATABASE bet;
EOF

# Загрузка дампа с мастера (устанавливает GTID_PURGED)
mysql -uroot -p"${ROOT_PASS}" bet < /vagrant/bet_for_replica.sql

# Подключение и запуск GTID-репликации
mysql -uroot -p"${ROOT_PASS}" <<EOF
CHANGE REPLICATION SOURCE TO
  SOURCE_HOST='${MASTER_IP}',
  SOURCE_PORT=3306,
  SOURCE_USER='repl',
  SOURCE_PASSWORD='${REPL_PASS}',
  SOURCE_AUTO_POSITION=1,
  GET_SOURCE_PUBLIC_KEY=1;
START REPLICA;
EOF
