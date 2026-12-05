# Домашнее задание к занятию «Введение в Terraform»

Студент: Игорь Мосийчук

[Условие](source/hw-01.md) · [Исходный код](source/src/) · [Оригинал на GitHub](https://github.com/netology-code/ter-homeworks/blob/90068eba4d48435608fca604f1614f5a991189c3/01/hw-01.md)

## Задание 1

<details>
<summary>Условие</summary>

1. Перейдите в каталог [**src**](https://github.com/netology-code/ter-homeworks/tree/main/01/src). Скачайте все необходимые зависимости, использованные в проекте.
2. Изучите файл **.gitignore**. В каком terraform-файле, согласно этому .gitignore, допустимо сохранить личную, секретную информацию?(логины,пароли,ключи,токены итд)
3. Выполните код проекта. Найдите  в state-файле секретное содержимое созданного ресурса **random_password**, пришлите в качестве ответа конкретный ключ и его значение.
4. Раскомментируйте блок кода, примерно расположенный на строчках 29–42 файла **main.tf**.
Выполните команду ```terraform validate```. Объясните, в чём заключаются намеренно допущенные ошибки. Исправьте их.
5. Выполните код. В качестве ответа приложите: исправленный фрагмент кода и вывод команды ```docker ps```.
6. Замените имя docker-контейнера в блоке кода на ```hello_world```. Не перепутайте имя контейнера и имя образа. Мы всё ещё продолжаем использовать name = "nginx:latest". Выполните команду ```terraform apply -auto-approve```.
Объясните своими словами, в чём может быть опасность применения ключа  ```-auto-approve```. Догадайтесь или нагуглите зачем может пригодиться данный ключ? В качестве ответа дополнительно приложите вывод команды ```docker ps```.
8. Уничтожьте созданные ресурсы с помощью **terraform**. Убедитесь, что все ресурсы удалены. Приложите содержимое файла **terraform.tfstate**.
9. Объясните, почему при этом не был удалён docker-образ **nginx:latest**. Ответ **ОБЯЗАТЕЛЬНО НАЙДИТЕ В ПРЕДОСТАВЛЕННОМ КОДЕ**, а затем **ОБЯЗАТЕЛЬНО ПОДКРЕПИТЕ** строчкой из документации [**terraform провайдера docker**](https://library.tf/providers/kreuzwerker/docker/latest).  (ищите в классификаторе resource docker_image )

</details>

### Решение

#### 1. Запуск исходника

Исходник рассчитан на Terraform 1.12.x. Чтобы запустить его на своей версии 1.15.9, изменил ограничение в рабочей копии.

![Установленная версия Terraform 1.15.9](docs/screenshots/task-01-terraform-version.png)

#### 2. Файл для локальных переменных

Исходный [.gitignore](source/src/.gitignore) исключает `personal.auto.tfvars`. В [рабочей копии](.gitignore) переменные, state и планы остаются локально, а lock-файлы храню в Git, чтобы повторный запуск брал те же версии провайдеров.

#### 3. Пароль в state

Ключ — `result`. Значение получил через консоль Terraform:

```text
> nonsensitive(random_password.random_string.result)
"jQJxNxwU4NFTzepU"
```

#### 4. Ошибки в конфигурации

После снятия комментария `terraform validate` показал две ошибки: у ресурса образа не было имени, а имя ресурса контейнера начиналось с цифры. Исправил обе метки, а в ссылке на пароль поправил имя ресурса и регистр поля. Повторная проверка прошла.

![Ошибки terraform validate до исправления](docs/screenshots/task-01-validate-error.png)

#### 5. Первый запуск Nginx

Исправленный фрагмент перед сменой имени:

```hcl
resource "docker_image" "nginx" {
  name         = "nginx:latest"
  keep_locally = true
}

resource "docker_container" "nginx" {
  image = docker_image.nginx.image_id
  name  = "example_nginx"

  ports {
    internal = 80
    external = 9090
    ip       = "127.0.0.1"
  }
}
```

![Docker: запущен example_nginx](docs/screenshots/task-01-nginx-before.png)

#### 6. Смена имени контейнера

Сменил имя на hello_world. В сохранённом плане Terraform показал замену контейнера, а после применения у контейнера сменился ID. Образ остался прежним. [Итоговый код](terraform/main.tf).

![Docker: запущен hello_world с новым ID](docs/screenshots/task-01-nginx-after.png)

#### 8. Удаление

Terraform удалил три ресурса. State пуст, Docker больше не показывает контейнер.

![После destroy: state и список контейнеров пусты, образ остался](docs/screenshots/task-01-after-destroy.png)

#### 9. Почему остался образ

В [исходнике](source/src/main.tf#L23-L26) задано `keep_locally = true`. Из [документации Docker-провайдера в Terraform Registry](https://registry.terraform.io/providers/kreuzwerker/docker/4.7.0/docs/resources/image#optional):

> `keep_locally` (Boolean) If true, then the Docker image won't be deleted on destroy operation. If this is false, it will delete the image from the docker local storage on destroy operation.

## Задание 2*

<details>
<summary>Условие</summary>

1. Создайте в облаке ВМ. Сделайте это через web-консоль, чтобы не слить по незнанию токен от облака в github(это тема следующей лекции). Если хотите - попробуйте сделать это через terraform, прочитав документацию yandex cloud. Используйте файл ```personal.auto.tfvars``` и гитигнор или иной, безопасный способ передачи токена!
2. Подключитесь к ВМ по ssh и установите стек docker.
3. Найдите в документации docker provider способ настроить подключение terraform на вашей рабочей станции к remote docker context вашей ВМ через ssh.
4. Используя terraform и  remote docker context, скачайте и запустите на вашей ВМ контейнер ```mysql:8``` на порту ```127.0.0.1:3306```, передайте ENV-переменные. Сгенерируйте разные пароли через random_password и передайте их в контейнер, используя интерполяцию из примера с nginx.(```name  = "example_${random_password.random_string.result}"```  , двойные кавычки и фигурные скобки обязательны!)
```
    environment:
      - "MYSQL_ROOT_PASSWORD=${...}"
      - MYSQL_DATABASE=wordpress
      - MYSQL_USER=wordpress
      - "MYSQL_PASSWORD=${...}"
      - MYSQL_ROOT_HOST="%"
```

6. Зайдите на вашу ВМ , подключитесь к контейнеру и проверьте наличие секретных env-переменных с помощью команды ```env```. Запишите ваш финальный код в репозиторий.

</details>

### Решение

Через Terraform поднял [прерываемую ВМ](labs/remote-mysql/yc/main.tf) в Yandex Cloud. Для неё создал [сеть и подсеть](labs/remote-mysql/yc/network.tf), а в [группе безопасности](labs/remote-mysql/yc/security.tf) разрешил входящий SSH только со своего адреса. Docker установил через cloud-init.

[MySQL 8](labs/remote-mysql/main.tf) запустил через [Docker context по SSH](https://registry.terraform.io/providers/kreuzwerker/docker/4.7.0/docs#remote-hosts). Для root и wordpress сгенерировал разные пароли. MySQL слушал на 127.0.0.1:3306 самой ВМ, поэтому порт базы наружу не открывал.

Документация Yandex Cloud в Terraform Registry: [сеть](https://registry.terraform.io/providers/yandex-cloud/yandex/0.260.0/docs/resources/vpc_network), [подсеть](https://registry.terraform.io/providers/yandex-cloud/yandex/0.260.0/docs/resources/vpc_subnet) и [группа безопасности](https://registry.terraform.io/providers/yandex-cloud/yandex/0.260.0/docs/resources/vpc_security_group).

### Проверка

Docker показал статус healthy. Для скриншота отфильтровал вывод env: оставил имена переменных MySQL, без значений.

![MySQL на ВМ: healthy, порт 127.0.0.1:3306 и имена переменных](docs/screenshots/task-02-mysql-checks.png)

После проверки стенд удалил.

## Задание 3*

<details>
<summary>Условие</summary>

1. Установите [opentofu](https://opentofu.org/)(fork terraform с лицензией Mozilla Public License, version 2.0) любой версии
2. Попробуйте выполнить тот же код с помощью ```tofu apply```, а не terraform apply.

</details>

### Проверка

Запустил [ту же конфигурацию](labs/opentofu/main.tf) через OpenTofu 1.13.10 в отдельном каталоге со своим state. Nginx поднялся на 127.0.0.1:9090.

![OpenTofu: добавлены три ресурса, контейнер hello_world запущен](docs/screenshots/task-03-opentofu.png)

После проверки удалил все три ресурса. State пуст.
