# Домашнее задание к занятию «Продвинутые методы работы с Terraform»

Студент: Игорь Мосийчук

[Условие](source/04/hw-04.md) · [Исходный код](source/04/src/) · [Решение](terraform/) · [Оригинал на GitHub](https://github.com/netology-code/ter-homeworks/blob/90068eba4d48435608fca604f1614f5a991189c3/04/hw-04.md)

## Задание 1

<details>
<summary>Условие</summary>

1. Возьмите из [демонстрации к лекции готовый код](https://github.com/netology-code/ter-homeworks/tree/main/04/demonstration1) для создания с помощью двух вызовов remote-модуля -> двух ВМ, относящихся к разным проектам(marketing и analytics) используйте labels для обозначения принадлежности.  В файле cloud-init.yml необходимо использовать переменную для ssh-ключа вместо хардкода. Передайте ssh-ключ в функцию template_file в блоке vars ={} .
Воспользуйтесь [**примером**](https://oneuptime.com/blog/post/2026-03-02-how-to-use-cloud-init-with-terraform-for-ubuntu-provisioning/view). Обратите внимание, что ssh-authorized-keys принимает в себя список, а не строку.
3. Добавьте в файл cloud-init.yml установку nginx.
4. Предоставьте скриншот подключения к консоли и вывод команды ```sudo nginx -t```, скриншот консоли ВМ yandex cloud с их метками. Откройте terraform console и предоставьте скриншот содержимого модуля. Пример: > module.marketing_vm
------
В случае использования MacOS вы получите ошибку "Incompatible provider version" . В этом случае скачайте remote модуль локально и поправьте в нем версию template провайдера на более старую.

</details>

Вызвал [один модуль](terraform/compute.tf) дважды. По метке project видно, где marketing, а где analytics.

![Применение плана Terraform](docs/screenshots/task-01-apply.png)<br>
![Обе ВМ и их метки в Compute Cloud](docs/screenshots/task-01-vm-labels.png)

Открытый SSH-ключ подставил в [cloud-init](terraform/cloud-init.yml) через templatefile. На marketing дождался cloud-init и прогнал nginx -t.

![Успешная проверка конфигурации nginx](docs/screenshots/task-01-nginx.png)<br>
![Выходы модуля marketing в Terraform Console](docs/screenshots/task-01-vm-module.png)

## Задание 2

<details>
<summary>Условие</summary>

1. Напишите локальный модуль vpc, который будет создавать 2 ресурса: **одну** сеть и **одну** подсеть в зоне, объявленной при вызове модуля, например: ```ru-central1-a```.
2. Вы должны передать в модуль переменные с названием сети, zone и v4_cidr_blocks.
3. Модуль должен возвращать в root module с помощью output информацию о yandex_vpc_subnet. Пришлите скриншот информации из terraform console о своем модуле. Пример: > module.vpc_dev
4. Замените ресурсы yandex_vpc_network и yandex_vpc_subnet созданным модулем. Не забудьте передать необходимые параметры сети из модуля vpc в модуль с виртуальной машиной.
5. Сгенерируйте документацию к модулю с помощью terraform-docs.

Пример вызова

```
module "vpc_dev" {
  source       = "./vpc"
  env_name     = "develop"
  zone = "ru-central1-a"
  cidr = "10.0.1.0/24"
}
```

</details>

Вынес сеть и подсеть в [модуль VPC](terraform/modules/vpc/). Обе ВМ берут ID подсети из его выхода. [Таблицы входов и выходов](terraform/modules/vpc/README.md) собрал через terraform-docs.

![Выходы модуля VPC в Terraform Console](docs/screenshots/task-02-vpc-module.png)

## Задание 3

<details>
<summary>Условие</summary>

1. Выведите список ресурсов в стейте.
2. Полностью удалите из стейта модуль vpc.
3. Полностью удалите из стейта модуль vm.
4. Импортируйте всё обратно. Проверьте terraform plan. Значимых(!!) изменений быть не должно.
Приложите список выполненных команд и скриншоты процессы.

</details>

Сделал копию state. После state rm осталась только SSH-группа. Сеть, подсеть и обе ВМ вернул по ID, без apply между rm и import.

```bash
terraform state list
terraform state rm -dry-run module.vpc_dev module.marketing_vm module.analytics_vm
terraform state rm module.vpc_dev module.marketing_vm module.analytics_vm
terraform state list
terraform import module.vpc_dev.yandex_vpc_network.this "$net_id"
terraform import 'module.vpc_dev.yandex_vpc_subnet.this["ru-central1-a"]' "$sub_id"
terraform import 'module.marketing_vm.yandex_compute_instance.vm[0]' "$marketing_id"
terraform import 'module.analytics_vm.yandex_compute_instance.vm[0]' "$analytics_id"
terraform state list
terraform plan -detailed-exitcode
```

![Состояние до и после отвязки модулей](docs/screenshots/task-03-state-removed.png)<br>
![Состояние после обратного импорта](docs/screenshots/task-03-state-imported.png)

После импорта в плане остался только allow_stopping_for_update у обеих ВМ. Провайдер не восстанавливает этот флаг при импорте, пересоздания не было.

![План после импорта: только флаг провайдера у двух ВМ](docs/screenshots/task-03-state-plan.png)

## Задание 4*

<details>
<summary>Условие</summary>

1. Измените модуль vpc так, чтобы он мог создать подсети во всех зонах доступности, переданных в переменной типа list(object) при вызове модуля.

Пример вызова
```
module "vpc_prod" {
  source       = "./vpc"
  env_name     = "production"
  subnets = [
    { zone = "ru-central1-a", cidr = "10.0.1.0/24" },
    { zone = "ru-central1-b", cidr = "10.0.2.0/24" },
    { zone = "ru-central1-c", cidr = "10.0.3.0/24" },
  ]
}

module "vpc_dev" {
  source       = "./vpc"
  env_name     = "develop"
  subnets = [
    { zone = "ru-central1-a", cidr = "10.0.1.0/24" },
  ]
}
```

Предоставьте код, план выполнения, результат из консоли YC.

</details>

[Передал модулю три зоны](terraform/multi-zone.tfvars.example). Подсети привязаны к зоне через for_each: добавились B и D, подсеть A и обе ВМ остались на месте. Два изменения в плане относятся к флагу из задания 3.

```text
Plan: 2 to add, 2 to change, 0 to destroy.
```

![Результат применения плана для трёх зон](docs/screenshots/task-04-zones-apply.png)<br>
![Подсети в трёх зонах в Yandex Cloud](docs/screenshots/task-04-zones-yc.png)

## Задание 5*

<details>
<summary>Условие</summary>

1. Напишите модуль для создания кластера managed БД Mysql в Yandex Cloud с одним или несколькими(2 по умолчанию) хостами в зависимости от переменной HA=true или HA=false. Используйте ресурс yandex_mdb_mysql_cluster: передайте имя кластера и id сети.
2. Напишите модуль для создания базы данных и пользователя в уже существующем кластере managed БД Mysql. Используйте ресурсы yandex_mdb_mysql_database и yandex_mdb_mysql_user: передайте имя базы данных, имя пользователя и id кластера при вызове модуля.
3. Используя оба модуля, создайте кластер example из одного хоста, а затем добавьте в него БД test и пользователя app. Затем измените переменную и превратите сингл хост в кластер из 2-х серверов.
4. Предоставьте план выполнения и по возможности результат. Сразу же удаляйте созданные ресурсы, так как кластер может стоить очень дорого. Используйте минимальную конфигурацию.

</details>

Поднял кластер example с одним хостом в A. Затем [передал его ID во второй модуль](labs/managed-mysql/main.tf#L19-L27), чтобы добавить базу test и пользователя app.

![Первый план MySQL с одним хостом](docs/screenshots/task-05-mysql-single-plan.png)<br>
![Первый хост MySQL в Yandex Cloud](docs/screenshots/task-05-mysql-single-host.png)

s2.micro в B не поднялся. Перенёс [вторую подсеть](labs/managed-mysql/variables.tf) в D и упёрся в квоту Managed Databases: для реплики не хватало 2 vCPU.

![Первый план расширения: второй хост в зоне B](docs/screenshots/task-05-mysql-ha-zone-b-plan.png)

После повышения квоты с 2 до 4 vCPU повторил опыт. С HA появился второй хост в D без пересоздания кластера.

![План расширения до двух хостов](docs/screenshots/task-05-mysql-ha-plan.png)<br>
![Результат расширения кластера](docs/screenshots/task-05-mysql-ha-apply.png)<br>
![Основной хост и реплика в Yandex Cloud](docs/screenshots/task-05-mysql-two-hosts.png)

## Задание 6*

<details>
<summary>Условие</summary>

1. Используя готовый yandex cloud terraform module и пример его вызова(examples/simple-bucket): https://github.com/terraform-yc-modules/terraform-yc-s3 .
Создайте и не удаляйте для себя s3 бакет размером 1 ГБ(это бесплатно), он пригодится вам в ДЗ к 5 лекции.

</details>

Поднял [приватный бакет на 1 ГиБ](labs/state-bucket/main.tf) через готовый модуль. Перечитал документацию и разобрался, зачем тут два провайдера: Yandex создаёт бакет, а AWS нужен модулю для сборки политик доступа в JSON. Для настройки AWS-провайдера выпустил [временный S3-ключ в Yandex Cloud](https://yandex.cloud/ru/docs/iam/operations/authentication/manage-ephemeral-keys).

![Параметры приватного бакета в Yandex Cloud](docs/screenshots/task-06-bucket.png)

## Задание 7*

<details>
<summary>Условие</summary>

1. Разверните у себя локально vault, используя docker-compose.yml в проекте.
2. Для входа в web-интерфейс и авторизации terraform в vault используйте токен "education".
3. Создайте новый секрет по пути http://127.0.0.1:8200/ui/vault/secrets/secret/create
Path: example
secret data key: test
secret data value: congrats!
4. Считайте этот секрет с помощью terraform и выведите его в output по примеру:
```
provider "vault" {
 address = "http://<IP_ADDRESS>:<PORT_NUMBER>"
 skip_tls_verify = true
 token = "education"
}
data "vault_generic_secret" "vault_example"{
 path = "secret/example"
}

output "vault_example" {
 value = "${nonsensitive(data.vault_generic_secret.vault_example.data)}"
}

Можно обратиться не к словарю, а конкретному ключу:
terraform console: >nonsensitive(data.vault_generic_secret.vault_example.data.<имя ключа в секрете>)
```
5. Попробуйте самостоятельно разобраться в документации и записать новый секрет в vault с помощью terraform.

</details>

До этого пользовался Ansible Vault, в том числе для переменных Terraform. Здесь поднял [Vault в Docker Compose](labs/vault/docker-compose.yml) и попробовал другой вариант: [Terraform](labs/vault/main.tf) прочитал секрет из secret/example и записал новый в secret/terraform-example.

![Terraform прочитал учебное значение из Vault](docs/screenshots/task-07-vault-read.png)<br>
![Vault CLI прочитал значение, записанное Terraform](docs/screenshots/task-07-vault-write.png)

## Задание 8*

<details>
<summary>Условие</summary>

Попробуйте самостоятельно разобраться в документаци и с помощью terraform remote state разделить root модуль на два отдельных root-модуля: создание VPC , создание ВМ .

</details>

[Сеть](labs/split-state/vpc/) и [ВМ](labs/split-state/vms/) теперь в двух каталогах со своим state. Сначала применил сеть: без её state план ВМ падает. Через terraform_remote_state ВМ читают ID подсети и SSH-группы, но сами сеть не меняют.

![Сеть, подсеть и SSH-группа в state VPC](docs/screenshots/task-08-vpc-state.png)<br>
![Две ВМ и источник данных VPC в state ВМ](docs/screenshots/task-08-vms-state.png)
