# im-netology-hw

Здесь собираю практические работы по системному администрированию, Linux, инфраструктуре и DevOps из курса Нетологии.

В каждой папке — отдельная работа: краткое описание задачи, решение, конфигурации, скрипты и документация.

## Работы

| Работа | Тема | Что реализовано |
|---|---|---|
| [netology-032-yandex-cloud](netology-032-yandex-cloud/README.md) | Terraform, Yandex Cloud, Ansible | облачная инфраструктура с public/private subnet, NAT Gateway, bastion/ProxyJump, отдельными web- и PostgreSQL-узлами и автоматической настройкой через Ansible |
| [netology-033-gitlab](netology-033-gitlab/README.md) | GitLab CI, GitLab Runner, Docker | локальный GitLab Runner с Docker executor и CI pipeline для Go: тестирование, сборка бинарника и Docker image |
| [netology-036-zabbix](netology-036-zabbix/README.md) | Zabbix, Terraform, Ansible | автоматизированное развёртывание Zabbix Server и Agent 2, пользовательские метрики через UserParameter, discovery и dashboard |
| [netology-039-clustering-load-balancing](netology-039-clustering-load-balancing/README.md) | HAProxy, Nginx, балансировка нагрузки | L4/L7-балансировка через HAProxy, Round Robin и Weighted Round Robin, маршрутизация по Host и связка Nginx → HAProxy → backend-серверы |
| [netology-041-cloud-fault-tolerance](netology-041-cloud-fault-tolerance/README.md) | Yandex Cloud, отказоустойчивость, Network Load Balancer | отказоустойчивый HTTP-сервис за Yandex Network Load Balancer: две VM, Target Group и вариант с Compute Instance Group и автоматическим развёртыванием Nginx |
| [netology-044-elk](netology-044-elk/README.md) | ELK, Filebeat, Elastic Agent | несколько вариантов доставки и разбора логов в Elasticsearch, поиск в Kibana, сбор journald и Prometheus-метрик |
| [netology-045-rabbitmq](netology-045-rabbitmq/README.md) | RabbitMQ, Ansible, отказоустойчивость | кластер RabbitMQ из трёх нод с quorum queue, TLS, автоматической настройкой и проверкой переключения при отказе лидера |
| [netology-048-sql-part-2](netology-048-sql-part-2/README.md) | MySQL, SQL | соединение таблиц через JOIN, агрегатные функции, группировка и фильтрация групп, скалярные и коррелированные подзапросы, условные выражения |
| [netology-051-replication-part-2](netology-051-replication-part-2/README.md) | PostgreSQL, Docker Compose, postgres_fdw, шардинг | вертикальное разделение таблиц и горизонтальный шардинг на три PostgreSQL-узла, маршрутизация INSERT через CREATE RULE |
| [netology-054-docker-compose](netology-054-docker-compose/README.md) | Docker, Docker Compose, Registry, Portainer | сборка и публикация образа, диагностика портов и сигналов, общие bind mounts, Compose include и развёртывание через Portainer |
| [netology-055-docker-practice](netology-055-docker-practice/README.md) | Docker, FastAPI, MySQL, Terraform, Yandex Cloud | приложение с БД за Nginx и HAProxy, облачное развёртывание, registry и сканирование образа, бэкапы по cron и разбор слоёв образа |
| [netology-057-terraform-intro](netology-057-terraform-intro/README.md) | Введение в Terraform | Nginx в Docker, MySQL на удалённой ВМ через Docker context и повторный запуск Nginx в OpenTofu |
| [netology-058-terraform-yandex-cloud](netology-058-terraform-yandex-cloud/README.md) | Основы Terraform. Yandex Cloud | две ВМ, параметры через переменные, вывод адресов и выход в интернет через NAT Gateway без публичных IP на ВМ |
| [netology-059-terraform-control-structures](netology-059-terraform-control-structures/README.md) | Управляющие конструкции в коде Terraform | web и БД через count и for_each, отдельная ВМ с тремя дисками, Ansible inventory и SSH через bastion |
| [netology-060-terraform-modules](netology-060-terraform-modules/README.md) | Продвинутые методы работы с Terraform | модули ВМ и VPC, импорт ресурсов, раздельные state для сети и ВМ, Managed MySQL, Object Storage и Vault |
| [netology-061-terraform-team](netology-061-terraform-team/README.md) | Использование Terraform в команде | перенос state в S3, блокировка, линтеры, валидация переменных и GitLab CI |
| [netology-062-yc-final](netology-062-yc-final/README.md) | Итоговый проект: облачная инфраструктура и Terraform | Docker Compose, Nginx и FastAPI с приватной MySQL в Yandex Cloud; конфигурация для Docker Swarm |


## Как читать

Откройте `README.md` конкретной работы по ссылке из таблицы: там собраны основные шаги, команды проверки и ссылки на дополнительные файлы.
