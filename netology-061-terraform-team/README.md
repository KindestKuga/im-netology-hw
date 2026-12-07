# Домашнее задание к занятию «Использование Terraform в команде»

Студент: Игорь Мосийчук

[Условие](source/hw-05.md) · [Исходники](source/) · [Решение](terraform/) · [Оригинал на GitHub](https://github.com/netology-code/ter-homeworks/blob/90068eba4d48435608fca604f1614f5a991189c3/05/hw-05.md)

## Задание 0

<details>
<summary>Условие</summary>

1. Прочтите статью: https://neprivet.com/
2. Пожалуйста, распространите данную идею в своем коллективе.

</details>

У нас в команде эту практику знают, но не делают из неё правило. Нам нормально начать с приветствия, поэтому отдельно статью не рассылал.

## Задание 1

<details>
<summary>Условие</summary>

1. Возьмите код:
- из [ДЗ к лекции 4](https://github.com/netology-code/ter-homeworks/tree/main/04/src),
- из [демо к лекции 4](https://github.com/netology-code/ter-homeworks/tree/main/04/demonstration1).
2. Проверьте код с помощью tflint и checkov. Вам не нужно инициализировать этот проект.
3. Перечислите, какие **типы** ошибок обнаружены в проекте (без дублей).

</details>

Прогнал TFLint и Checkov по [исходникам ДЗ 060](https://github.com/netology-code/ter-homeworks/tree/90068eba4d48435608fca604f1614f5a991189c3/04/src) и [демо](https://github.com/netology-code/ter-homeworks/tree/90068eba4d48435608fca604f1614f5a991189c3/04/demonstration1) без инициализации. Нашёл три типа замечаний:

- Нет ограничения на версию провайдера.
- Есть неиспользуемые переменные.
- Два Git-модуля тянутся из ветки main, а не по коммиту.

У TFLint 10 предупреждений. У Checkov четыре срабатывания на модулях ВМ: по два правила на одну и ту же плавающую ссылку. К остальным исходникам Checkov правил не нашёл.

## Задание 2

<details>
<summary>Условие</summary>

1. Возьмите ваш GitHub-репозиторий с **выполненным ДЗ 4** в ветке 'terraform-04' и сделайте из него ветку 'terraform-05'.
2. Настройте remote state с встроенными блокировками:
   - Создайте S3 bucket в Yandex Cloud для хранения state (если еще не создан)
   - Создайте service account с правами на чтение/запись в bucket
   - Настройте backend в providers.tf с использованием нового механизма блокировок:
     ```hcl
     terraform {
       required_version = "~>1.12.0"

       backend "s3" {
         bucket  = "ваш-bucket-name"
         key     = "terraform.tfstate"
         region  = "ru-central1"

         # Встроенный механизм блокировок (Terraform >= 1.6)
         # Не требует отдельной базы данных!
         use_lockfile = true

         endpoints = {
           s3 = "https://storage.yandexcloud.net"
         }

         skip_region_validation      = true
         skip_credentials_validation = true
         skip_requesting_account_id  = true
         skip_s3_checksum            = true
       }
     }
     ```
   - Выполните `terraform init -migrate-state` для миграции state в S3
   - Предоставьте скриншоты процесса настройки и миграции
3. Закоммитьте в ветку 'terraform-05' все изменения.
4. Откройте в проекте terraform console, а в другом окне из этой же директории попробуйте запустить terraform apply.
5. Пришлите ответ об ошибке доступа к state (блокировка должна сработать автоматически).
6. Принудительно разблокируйте state командой `terraform force-unlock <LOCK_ID>`. Пришлите команду и вывод.

**Примечание:** В Terraform >= 1.6 появился встроенный механизм блокировок через `use_lockfile = true`.
Это упрощает настройку - больше не нужно создавать отдельную базу данных (YDB в режиме DynamoDB) для хранения блокировок.
Lock-файл создается автоматически в том же S3 bucket рядом с state-файлом с именем `<key>.lock.info`.

</details>

Взял [две ВМ и модуль VPC из ДЗ 060](https://github.com/KindestKuga/im-netology-hw/tree/19a4845d015191b1534fb96e7f42b2c9c3de30d3/netology-060-terraform-modules/terraform). ВМ и сеть оставил как были, добавил [S3 backend](terraform/providers.tf) и перенёс в него state пяти ресурсов. Адреса и ID совпали, план без изменений.

![Настройки S3 backend](docs/screenshots/task-02-backend.png)<br>
![Миграция state из local в S3](docs/screenshots/task-02-migrate-state.png)

Пока была открыта Terraform Console, второй apply получил от S3 ошибку 412. Закрыл консоль, она сняла lock, и план прошёл. Принудительная разблокировка тут не нужна: она на случай, когда процесс уже завершился, а lock остался.

![Второй apply не получил блокировку](docs/screenshots/task-02-lock-conflict.png)<br>
![План после штатного снятия блокировки](docs/screenshots/task-02-lock-released.png)

Блокировка лежит рядом со state в S3, в объекте с суффиксом .tflock. Файл .terraform.lock.hcl в Git к ней не относится: он фиксирует версии и хеши провайдеров.

## Задание 3

<details>
<summary>Условие</summary>

1. Сделайте в GitHub из ветки 'terraform-05' новую ветку 'terraform-hotfix'.
2. Проверье код с помощью tflint и checkov, исправьте все предупреждения и ошибки в 'terraform-hotfix', сделайте коммит.
3. Откройте новый pull request 'terraform-hotfix' --> 'terraform-05'.
4. Вставьте в комментарий PR результат анализа tflint и checkov, план изменений инфраструктуры из вывода команды terraform plan.
5. Пришлите ссылку на PR для ревью. Вливать код в 'terraform-05' не нужно.

</details>

В [модуле VPC](terraform/modules/vpc/versions.tf) добавил ограничения на версии Terraform и провайдера. TFLint больше не ругается, Checkov прошёл пять проверок без замечаний.

Отдельный PR не заводил: домашки лежат в одном репозитории, правка уже в решении. Если нужен именно открытый PR для проверки, могу вынести её отдельно.

## Задание 4

<details>
<summary>Условие</summary>

1. Напишите переменные с валидацией и протестируйте их, заполнив default верными и неверными значениями. Предоставьте скриншоты проверок из terraform console.

- type=string, description="ip-адрес" — проверка, что значение переменной содержит верный IP-адрес с помощью функций cidrhost() или regex(). Тесты:  "192.168.0.1" и "1920.1680.0.1";
- type=list(string), description="список ip-адресов" — проверка, что все адреса верны. Тесты:  ["192.168.0.1", "1.1.1.1", "127.0.0.1"] и ["192.168.0.1", "1.1.1.1", "1270.0.0.1"].

</details>

В [валидации](terraform/validation/main.tf#L5) проверяю IPv4 через cidrhost. В консоли корректные примеры прошли, неверный адрес и список с одним неверным адресом получили ошибку.

![Корректный IPv4 и список](docs/screenshots/task-04-valid-defaults.png)<br>
![Неверный IPv4](docs/screenshots/task-04-invalid-ip.png)<br>
![Неверный адрес в списке](docs/screenshots/task-04-invalid-ip-list.png)

## Задание 5*

<details>
<summary>Условие</summary>

1. Напишите переменные с валидацией:
- type=string, description="любая строка" — проверка, что строка не содержит символов верхнего регистра;
- type=object — проверка, что одно из значений равно true, а второе false, т. е. не допускается false false и true true:
```
variable "in_the_end_there_can_be_only_one" {
    description="Who is better Connor or Duncan?"
    type = object({
        Dunkan = optional(bool)
        Connor = optional(bool)
    })

    default = {
        Dunkan = true
        Connor = false
    }

    validation {
        error_message = "There can be only one MacLeod"
        condition = <проверка>
    }
}
```

</details>

[Строку](terraform/validation/main.tf#L29) сравниваю с её версией в нижнем регистре. У [объекта](terraform/validation/main.tf#L40) оба флага должны быть заданы и различаться. Прошли все [8 тестов](terraform/validation/tests/inputs.tftest.hcl), в том числе на неверные значения.

## Задание 6*

<details>
<summary>Условие</summary>

1. Настройте любую известную вам CI/CD-систему. Если вы ещё не знакомы с CI/CD-системами, настоятельно рекомендуем вернуться к этому заданию после изучения Jenkins/Teamcity/Gitlab.
2. Скачайте с её помощью ваш репозиторий с кодом и инициализируйте инфраструктуру.
3. Уничтожьте инфраструктуру тем же способом.

</details>

В [GitLab CI](ci/gitlab-ci.yml) прогнал план на своём runner. Затем вручную запустил job, который через Terraform создал и удалил [тестовый файл](ci/local/main.tf).

![GitLab CI: Terraform создал и удалил файл, проверка очистки прошла](docs/screenshots/task-06-ci-lifecycle.png)

## Задание 7*

<details>
<summary>Условие</summary>

1. Настройте отдельный terraform root модуль, который будет создавать инфраструктуру для remote state:
   - S3 bucket для tfstate с версионированием
   - Сервисный аккаунт с необходимыми правами (storage.editor)
   - Static access key для сервисного аккаунта
2. Output должен содержать:
   - Имя bucket
   - Access key ID и Secret key (sensitive)
   - Пример конфигурации backend для использования
3. После создания инфраструктуры используйте outputs для настройки backend в основном проекте.

**Примечание:** Так как используется `use_lockfile = true`, создавать YDB/DynamoDB больше не требуется.
Блокировки реализованы встроенным механизмом Terraform и хранятся в том же S3 bucket.

</details>

Бакет из [ДЗ 060](https://github.com/KindestKuga/im-netology-hw/tree/19a4845d015191b1534fb96e7f42b2c9c3de30d3/netology-060-terraform-modules/labs/state-bucket) уже удалил, поэтому поднял новый через [bootstrap](bootstrap/main.tf): приватный бакет с версионированием, сервисный аккаунт, роль storage.editor и S3-ключ. Имя бакета из вывода Terraform передал в S3 backend для миграции из задания 2.
