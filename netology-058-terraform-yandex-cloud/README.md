# Домашнее задание к занятию «Основы Terraform. Yandex Cloud»

Студент: Игорь Мосийчук

[Условие](source/hw-02.md) · [Исходный код](source/src/) · [Решение](terraform/) · [Оригинал на GitHub](https://github.com/netology-code/ter-homeworks/blob/90068eba4d48435608fca604f1614f5a991189c3/02/hw-02.md)

## Задание 0

<details>
<summary>Условие</summary>

1. Ознакомьтесь с [документацией к security-groups в Yandex Cloud](https://cloud.yandex.ru/docs/vpc/concepts/security-groups?from=int-console-help-center-or-nav).
Этот функционал понадобится к следующей лекции.

------
### Внимание!! Обязательно предоставляем на проверку получившийся код в виде ссылки на ваш github-репозиторий!

</details>

Для SSH открыл порт 22 только со своего IPv4. Ответный трафик разрешённых соединений проходит без отдельного правила.

## Задание 1

<details>
<summary>Условие</summary>

В качестве ответа всегда полностью прикладывайте ваш terraform-код в git.
Убедитесь что ваша версия **Terraform** ~>1.12.0

1. Изучите проект. В файле variables.tf объявлены переменные для Yandex provider.
2. Создайте сервисный аккаунт и ключ. [service_account_key_file](https://terraform-provider.yandexcloud.net).
4. Сгенерируйте новый или используйте свой текущий ssh-ключ. Запишите его открытую(public) часть в переменную **vms_ssh_public_root_key**.
5. Инициализируйте проект, выполните код. Исправьте намеренно допущенные синтаксические ошибки. Ищите внимательно, посимвольно. Ответьте, в чём заключается их суть.
6. Подключитесь к консоли ВМ через ssh и выполните команду ``` curl ifconfig.me```.
Примечание: К OS ubuntu "out of a box, те из коробки" необходимо подключаться под пользователем ubuntu: ```"ssh ubuntu@vm_ip_address"```. Предварительно убедитесь, что ваш ключ добавлен в ssh-агент: ```eval $(ssh-agent) && ssh-add``` Вы познакомитесь с тем как при создании ВМ создать своего пользователя в блоке metadata в следующей лекции.;
8. Ответьте, как в процессе обучения могут пригодиться параметры ```preemptible = true``` и ```core_fraction=5``` в параметрах ВМ.

В качестве решения приложите:

- скриншот ЛК Yandex Cloud с созданной ВМ, где видно внешний ip-адрес;
- скриншот консоли, curl должен отобразить тот же внешний ip-адрес;
- ответы на вопросы.

</details>

Поправил параметры web: standard-v2 вместо standart-v4 и 2 vCPU вместо одного, чтобы оставить долю 5%. Взял прерываемую ВМ, чтобы вышло дешевле.

Запускал на Terraform 1.12.2, открытый SSH-ключ передал через vms_ssh_public_root_key.

В карточке ВМ и в выводе curl совпал внешний IPv4.

![Web-ВМ в Yandex Cloud с внешним IPv4](docs/screenshots/task-01-yc-web-public-ip.png)

![Проверка внешнего IPv4 из web-ВМ](docs/screenshots/task-01-ssh-curl-public-ip.png)

## Задание 2

<details>
<summary>Условие</summary>

1. Замените все хардкод-**значения** для ресурсов **yandex_compute_image** и **yandex_compute_instance** на **отдельные** переменные. К названиям переменных ВМ добавьте в начало префикс **vm_web_** .  Пример: **vm_web_name**.
2. Объявите нужные переменные в файле variables.tf, обязательно указывайте тип переменной. Заполните их **default** прежними значениями из main.tf.
3. Проверьте terraform plan. Изменений быть не должно.

</details>

Вынес параметры образа и web в переменные. План без изменений.

![План после выноса параметров web-ВМ](docs/screenshots/task-02-plan-no-changes.png)

## Задание 3

<details>
<summary>Условие</summary>

1. Создайте в корне проекта файл 'vms_platform.tf' . Перенесите в него все переменные первой ВМ.
2. Скопируйте блок ресурса и создайте с его помощью вторую ВМ в файле main.tf: **"netology-develop-platform-db"** ,  ```cores  = 2, memory = 2, core_fraction = 20```. Объявите её переменные с префиксом **vm_db_** в том же файле ('vms_platform.tf').  ВМ должна работать в зоне "ru-central1-b"
3. Примените изменения.

</details>

Поднял DB и её подсеть в ru-central1-d: в ru-central1-b ВМ не создалась. Зону задал через [vm_db_zone](terraform/vms_platform.tf#L21).

## Задание 4

<details>
<summary>Условие</summary>

1. Объявите в файле outputs.tf **один** output , содержащий: instance_name, external_ip, fqdn для каждой из ВМ в удобном лично для вас формате.(без хардкода!!!)
2. Примените изменения.

В качестве решения приложите вывод значений ip-адресов команды ```terraform output```.

</details>

В [outputs.tf](terraform/outputs.tf) один вывод vms: имя, внешний IP и FQDN каждой ВМ. Ресурсы при этом не изменились.

![Имена и адреса обеих ВМ до NAT](docs/screenshots/task-04-terraform-output-public-ips.png)

## Задание 5

<details>
<summary>Условие</summary>

1. В файле locals.tf опишите в **одном** local-блоке имя каждой ВМ, используйте интерполяцию ${..} с НЕСКОЛЬКИМИ переменными по примеру из лекции.
2. Замените переменные внутри ресурса ВМ на созданные вами local-переменные.
3. Примените изменения.

</details>

В [locals.tf](terraform/locals.tf) собрал имена ВМ из названия проекта, окружения, назначения и роли. Имена остались прежними, план не предложил изменений.

## Задание 6

<details>
<summary>Условие</summary>

1. Вместо использования трёх переменных  ".._cores",".._memory",".._core_fraction" в блоке  resources {...}, объедините их в единую map-переменную **vms_resources** и  внутри неё конфиги обеих ВМ в виде вложенного map(object).

   пример из terraform.tfvars:

   ```hcl
   vms_resources = {
     web={
       cores=2
       memory=2
       core_fraction=5
       hdd_size=10
       hdd_type="network-hdd"
       ...
     },
     db= {
       cores=2
       memory=4
       core_fraction=20
       hdd_size=10
       hdd_type="network-ssd"
       ...
     }
   }
   ```
3. Создайте и используйте отдельную map(object) переменную для блока metadata, она должна быть общая для всех ваших ВМ.

   пример из terraform.tfvars:

   ```hcl
   metadata = {
     serial-port-enable = 1
     ssh-keys           = "ubuntu:ssh-ed25519 AAAAC..."
   }
   ```

5. Найдите и закоментируйте все, более не используемые переменные проекта.
6. Проверьте terraform plan. Изменений быть не должно.

</details>

Собрал параметры обеих ВМ в [vms_resources](terraform/variables.tf#L38), метаданные вынес в общую [metadata](terraform/variables.tf#L70). План без изменений.

## Задание 7*

<details>
<summary>Условие</summary>

Изучите содержимое файла console.tf. Откройте terraform console, выполните следующие задания:

1. Напишите, какой командой можно отобразить **второй** элемент списка test_list.
2. Найдите длину списка test_list с помощью функции length(<имя переменной>).
3. Напишите, какой командой можно отобразить значение ключа admin из map test_map.
4. Напишите interpolation-выражение, результатом которого будет: "John is admin for production server based on OS ubuntu-20-04 with X vcpu, Y ram and Z virtual disks", используйте данные из переменных test_list, test_map, servers и функцию length() для подстановки значений.

**Примечание**: если не догадаетесь как вычленить слово "admin", погуглите: "terraform get keys of map"

В качестве решения предоставьте необходимые команды и их вывод.

</details>

Выражения и вывод Terraform Console:

```text
> local.test_list[1]
"staging"
> length(local.test_list)
3
> local.test_map["admin"]
"John"
> "${local.test_map[keys(local.test_map)[0]]} is ${keys(local.test_map)[0]} for ${local.test_list[2]} server based on OS ${local.servers[local.test_list[2]].image} with ${local.servers[local.test_list[2]].cpu} vcpu, ${local.servers[local.test_list[2]].ram} ram and ${length(local.servers[local.test_list[2]].disks)} virtual disks"
"John is admin for production server based on OS ubuntu-20-04 with 10 vcpu, 40 ram and 4 virtual disks"
```

## Задание 8*

<details>
<summary>Условие</summary>

1. Напишите и проверьте переменную test и полное описание ее type в соответствии со значением из terraform.tfvars:
```
test = [
  {
    "dev1" = [
      "ssh -o 'StrictHostKeyChecking=no' ubuntu@62.84.124.117",
      "10.0.1.7",
    ]
  },
  {
    "dev2" = [
      "ssh -o 'StrictHostKeyChecking=no' ubuntu@84.252.140.88",
      "10.0.2.29",
    ]
  },
  {
    "prod1" = [
      "ssh -o 'StrictHostKeyChecking=no' ubuntu@51.250.2.101",
      "10.0.1.30",
    ]
  },
]
```
2. Напишите выражение в terraform console, которое позволит вычленить строку "ssh -o 'StrictHostKeyChecking=no' ubuntu@62.84.124.117" из этой переменной.

</details>

У переменной [test](terraform/console.tf) тип list(map(tuple([string, string]))). Строку достал из [данных задания](terraform/test.tfvars.example):

```text
…/netology-058-terraform-yandex-cloud/terraform dev  ❯ terraform console -var-file=test.tfvars.example
> var.test[0]["dev1"][0]
"ssh -o 'StrictHostKeyChecking=no' ubuntu@62.84.124.117"
```

## Задание 9*

<details>
<summary>Условие</summary>

Используя инструкцию https://cloud.yandex.ru/ru/docs/vpc/operations/create-nat-gateway#tf_1, настройте для ваших ВМ nat_gateway. Для проверки уберите внешний IP адрес (nat=false) у ваших ВМ и проверьте доступ в интернет с ВМ, подключившись к ней через serial console. Для подключения предварительно через ssh измените пароль пользователя: ```sudo passwd ubuntu```

</details>

Подключил обе подсети к таблице маршрутизации с одним [NAT Gateway](terraform/nat.tf). Снял публичные IPv4 без пересоздания ВМ.

![После apply: у обеих ВМ нет публичного IPv4](docs/screenshots/task-09-terraform-output-no-public-ip.png)

Запустил curl из COM1 на обеих ВМ и получил адрес выхода каждой в интернет.

![Web и DB: проверка выхода в интернет через COM1](docs/screenshots/task-09-serial-nat.png)

После проверки удалил восемь ресурсов стенда. State пуст, в каталоге не осталось дисков. Учебный сервисный аккаунт и ключ удалил отдельно.
