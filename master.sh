#!/bin/bash
set -e

ROOT_PASS="OtusLinux#2026"
REPL_PASS="Slave#2026"

# Установка репозитория Percona и Percona Server 8.4 LTS
dnf install -y https://percona.com
percona-release setup ps-84-lts
dnf install -y percona-server-server

# Конфигурация Master
cat <<EOF > /etc/my.cnf.d/replication.cnf
[mysqld]
server-id = 1
log-bin = mysql-bin
binlog_format = ROW
gtid-mode = ON
enforce-gtid-consistency = ON
log-replica-updates = ON
EOF

systemctl enable --now mysqld

# Получение временного пароля root и установка постоянного
TEMP_PASS=$(grep 'temporary password' /var/log/mysqld.log | awk '{print $NF}')
mysql --connect-expired-password -uroot -p"${TEMP_PASS}" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${ROOT_PASS}';
CREATE USER 'betscraper'@'%' IDENTIFIED BY 'BetScraper#2026';
CREATE USER 'repl'@'%' IDENTIFIED BY '${REPL_PASS}';
GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';
FLUSH PRIVILEGES;
CREATE DATABASE bet;
EOF

# Загрузка исходного дампа на Master
mysql -uroot -p"${ROOT_PASS}" bet < /vagrant/bet.dmp

# Снятие дампа для Replica (исключаем лишние таблицы и сохраняем GTID)
mysqldump -uroot -p"${ROOT_PASS}" \
  --single-transaction \
  --set-gtid-purged=ON \
  --routines --triggers --events \
  --ignore-table=bet.events_on_demand \
  --ignore-table=bet.v_same_event \
  bet > /vagrant/bet_for_replica.sql
