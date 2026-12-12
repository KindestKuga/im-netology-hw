# Руководство по запуску

[Обзор проекта](../README.ru.md) · [English version](deploy.md) · [Настройка TLS (EN)](tls.md)

## Локальный запуск

Откройте каталог проекта в Bash. Нужны Docker с Compose, OpenSSL, curl и jq. Порт 18080 должен быть свободен. Запускайте в отдельной копии проекта, не в каталоге облачного стенда: локальный стенд использует свой том MySQL и тестовые пароли.

### Подготовить локальные файлы

Выполните один раз в чистой копии проекта:

```bash
umask 077
mkdir runtime
mkdir -m 0755 runtime/acme

openssl rand -hex 32 > runtime/db-password
openssl rand -hex 32 > runtime/mysql-root

chmod 0444 runtime/db-password runtime/mysql-root
chmod 0644 db/init.sql deploy/mission.html
chmod 0755 db/local-init.sh
```

На хосте доступ к тестовым паролям закрыт правами каталога. Сами файлы монтируются в контейнеры и должны быть доступны для чтения их процессам.

### Запустить и проверить стек

Поднимите контейнеры. Smoke-тест отправит запрос, проверит запись в MySQL и убедится, что она сохранилась после пересоздания контейнера приложения.

```bash
opts=(-p netology-062-local --env-file env.local.sample
  -f compose.yaml -f compose.local.yaml)
docker compose "${opts[@]}" up -d --build --wait

SMOKE_RECREATE=1 bash tests/smoke.sh http://127.0.0.1:18080 "${opts[@]}"
```

Откройте [демо Nginx](http://127.0.0.1:18080/demo). После проверки удалите локальный стек вместе с тестовым томом MySQL. Файлы с паролями останутся в копии проекта.

```bash
docker compose "${opts[@]}" down -v
```

## Развернуть Standalone

| На рабочей станции | В Yandex Cloud |
| --- | --- |
| Bash, Terraform 1.15.9, YC CLI, jq, Docker и AWS CLI для проверки S3 | Каталог, достаточные квоты, разрешённый CIDR для SSH и публичный SSH-ключ |
| Закрытый каталог вне Git для state, входных параметров и сохранённых планов | Права на создание ресурсов и отправку образов в Cloud Registry |

Запускайте команды из каталога проекта, если не указано «На ВМ». Перед apply проверьте облачный каталог, квоты и бюджет. Размеры и зоны ВМ и базы задаются в [параметрах Standalone](../terraform/environments/standalone/lab.tfvars.example). Если в семействе образов Ubuntu выйдет новый образ, следующий план может предложить замену ВМ.

### 1. Подготовить backend и Lockbox

На рабочей станции. Проверьте каталог, прежде чем указывать его ID в обоих файлах параметров Terraform:

```bash
FOLDER_ID=$(yc config get folder-id)
yc resource-manager folder get --id "$FOLDER_ID"
```

Создайте закрытый каталог для state, параметров и планов:

```bash
set +x
umask 077
LAB="$HOME/.local/state/netology-062/standalone"
install -d -m 0700 "$LAB"
```

Скопируйте [параметры bootstrap](../bootstrap/standalone.tfvars.example) в `bootstrap.tfvars` в этом каталоге. Скопируйте [пример локального backend](../bootstrap/standalone.local.hcl.example) в `bootstrap.local.hcl` и укажите в нём путь к `bootstrap.tfstate` в том же каталоге.

Выполняйте `boot` и следующие команды Terraform в той же сессии Bash. В первом плане должны появиться новый бакет, учётные данные для backend и первая версия секрета в Lockbox.

```bash
TF_BIN=$(command -v terraform)
YC_TOKEN=$(yc iam create-token)
export TF_BIN YC_TOKEN
boot() { TF_DATA_DIR="$LAB/bootstrap-data" "$TF_BIN" -chdir=bootstrap "$@"; }

boot init -lockfile=readonly -backend-config="$LAB/bootstrap.local.hcl"
boot plan -input=false -var-file="$LAB/bootstrap.tfvars" -out="$LAB/bootstrap.tfplan"
```

Проверьте план. Для нового окружения остановитесь, если Terraform предлагает изменить или удалить уже существующий ресурс. Применяйте сохранённый план только после проверки:

```bash
boot apply -input=false "$LAB/bootstrap.tfplan"
```

Сохраните выходные значения в переменные той же сессии, не выводя учётные данные на экран. До удаления стенда держите рабочий bootstrap state вне Git с правами 0600: в нём лежит ключ S3.

```bash
BUCKET=$(boot output -raw bucket_name)
LOCKBOX_ID=$(boot output -raw db_secret_id)
LOCKBOX_VERSION=$(boot output -raw db_secret_version_id)

AWS_ACCESS_KEY_ID=$(boot output -raw access_key_id)
AWS_SECRET_ACCESS_KEY=$(boot output -raw secret_key)
unset AWS_PROFILE AWS_DEFAULT_PROFILE AWS_SESSION_TOKEN
export LOCKBOX_ID LOCKBOX_VERSION AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
```

Для нового окружения убедитесь, что версионирование бакета включено, а анонимный доступ отключён. Под префиксом state не должно быть ни версий, ни маркеров удаления. Ответ 403 или неполный список не означают, что префикс пуст.

```bash
yc storage bucket get --name "$BUCKET"

aws s3api list-object-versions --region ru-central1 \
  --endpoint-url https://storage.yandexcloud.net --bucket "$BUCKET" \
  --prefix standalone/terraform.tfstate
```

### 2. Создать ресурсы стенда

На рабочей станции. Скопируйте [шаблон S3 backend](../terraform/backend.local.hcl.example) в `$LAB/backend.local.hcl`. В `bucket` подставьте `bucket_name` из bootstrap. Ключ state и способ блокировки уже заданы в корневой конфигурации Terraform. Скопируйте [параметры Standalone](../terraform/environments/standalone/lab.tfvars.example) в `lab.tfvars` для настроек ресурсов. Пароли в эти файлы не записывайте.

Для временного пользователя, который создаёт схему MySQL, сгенерируйте отдельный пароль длиной не меньше 12 символов. Используйте один и тот же пароль для plan, apply и при входе в MySQL. Сохраните пароль до удаления пользователя.

```bash
ROOT=terraform/environments/standalone
export TF_DATA_DIR="$LAB/standalone-data"

read -rsp 'Schema setup password: ' TF_VAR_schema_password; printf '\n'
export TF_VAR_schema_password

terraform -chdir="$ROOT" init -lockfile=readonly \
  -backend-config="$LAB/backend.local.hcl"
terraform -chdir="$ROOT" validate

./scripts/terraform-lockbox standalone plan -input=false \
  -var-file="$LAB/lab.tfvars" -var=enable_schema_user=true \
  -out="$LAB/standalone.tfplan"
```

[Скрипт запуска Terraform](../scripts/terraform-lockbox) берёт пароль из заданной версии Lockbox и передаёт его как эфемерную переменную. Перед применением сохранённого плана он сверяет версию секрета и окружение. Проверьте состав ресурсов, подсеть или IP для SSH, открытые порты и то, что у MySQL нет публичного доступа:

```bash
./scripts/terraform-lockbox standalone apply "$LAB/standalone.tfplan"
```

### 3. Собрать образ и подготовить MySQL

#### Рабочая станция: получить параметры и отправить образ

Посмотрите публичный IP, параметры подключения к базе и версию секрета Lockbox: они понадобятся на ВМ. У вашей учётной записи должны быть права на отправку образов в [Cloud Registry](https://yandex.cloud/en/docs/cloud-registry/operations/docker/push).

```bash
terraform -chdir="$ROOT" output

REGISTRY_ID=$(terraform -chdir="$ROOT" output -raw registry_id)
IMAGE="registry.yandexcloud.net/$REGISTRY_ID/web:$(git rev-parse --short HEAD)"

(
  set -euo pipefail
  export DOCKER_CONFIG=$(mktemp -d)
  trap 'rm -rf -- "$DOCKER_CONFIG"' EXIT
  printf '%s\n' '{"auths":{"registry.yandexcloud.net":{}}}' > "$DOCKER_CONFIG/config.json"
  yc iam create-token | docker login --username iam --password-stdin registry.yandexcloud.net

  docker build --platform linux/amd64 -t "$IMAGE" .
  docker push "$IMAGE"
)
```

Сохраните полный digest, который выведет Docker после отправки образа, вместе с префиксом `sha256:`. На шаге 4 он подставляется после знака @. Локальный ID образа не подходит.

Скопируйте файлы Compose, каталоги deploy и tests, db/init.sql и [шаблон переменных для облака](../env.cloud.sample) на ВМ в /opt/netology-final. Владельцем каталога должен быть root. Terraform state, планы и учётные данные оставьте на рабочей станции.

#### ВМ: создать схему базы

В этой SSH-сессии задайте `DB_HOST` и `DB_NAME` по выходным значениям Terraform. На Ubuntu 24.04 используйте клиент MySQL 8.0, чтобы можно было проверить имя сервера.

```bash
sudo -v
sudo cloud-init status --wait
sudo docker compose version
sudo apt-get install mysql-client-8.0

cd /opt/netology-final
sudo chmod 0644 db/init.sql deploy/mission.html

sudo install -d -m 0700 runtime
sudo curl -fsS https://storage.yandexcloud.net/cloud-certs/CA.pem \
  -o runtime/mysql-ca.pem
sudo chmod 0644 runtime/mysql-ca.pem

sudo mysql --host="$DB_HOST" --user=schema_init --ssl-mode=VERIFY_IDENTITY \
  --ssl-ca=runtime/mysql-ca.pem -p "$DB_NAME" < db/init.sql
```

Когда MySQL запросит пароль, введите тот же пароль, что использовали на шаге 2.

#### Рабочая станция: удалить временного пользователя

Вернитесь в сессию Bash, где запускали Terraform, и сохраните новый план:

```bash
./scripts/terraform-lockbox standalone plan -input=false \
  -var-file="$LAB/lab.tfvars" -var=enable_schema_user=false \
  -out="$LAB/remove-schema-user.tfplan"
```

Применяйте его, только если единственное изменение — удаление `schema_init`. Если план предлагает что-то ещё, остановитесь и разберитесь с причиной.

```bash
./scripts/terraform-lockbox standalone apply "$LAB/remove-schema-user.tfplan"
```

У приложения останутся права SELECT и INSERT. Когда убедитесь, что временный пользователь удалён, его пароль больше не нужен.

#### Где найти базу

В консоли Yandex Cloud откройте Managed Service for MySQL и найдите имя окружения с суффиксом `-mysql`. Для подключения берите `db_host` из выходных значений Terraform: в Standalone это приватное имя хоста, в Cluster — адрес для чтения и записи.

В Standalone также можно создать [алиас хоста](https://yandex.cloud/en/docs/managed-mysql/operations/hosts-aliases) в консоли, в разделе «Хосты». Используйте полное DNS-имя только после проверки TLS и пробного запроса из VPC. Зафиксированная версия провайдера Terraform алиасом не управляет. Для Cluster оставьте адрес для чтения и записи. Не отключайте проверку имени хоста, чтобы заработал алиас.

### 4. Запустить Compose и включить HTTPS

#### ВМ: запустить без доступа извне

В /opt/netology-final создайте .env.cloud по [шаблону](../env.cloud.sample). Владелец файла — root, права — 0600. Заполните параметры базы, подставьте ID реестра и digest из шага 3. Для первой проверки оставьте прокси доступным только с самой ВМ:

```ini
APP_IMAGE=registry.yandexcloud.net/<registry-id>/web@<digest>
WEB_BIND=127.0.0.1
```

В сессии на ВМ задайте `LOCKBOX_ID` из bootstrap и `LOCKBOX_VERSION` из выходных значений Terraform. Скрипт скачает образ и подготовит файл с паролем, не передавая пароль в командной строке. До конца шага 4 не закрывайте эту SSH-сессию.

```bash
sudo install -d -m 0755 runtime/acme
dc=(docker compose -p netology-062 --env-file .env.cloud
  -f compose.yaml -f compose.cloud.yaml)

APP_IMAGE=$(sudo "${dc[@]}" config --images web)
sudo bash deploy/prepare-vm.sh "$LOCKBOX_ID" "$LOCKBOX_VERSION" "$APP_IMAGE"

sudo "${dc[@]}" pull proxy
sudo "${dc[@]}" up -d --pull never --wait

curl -fsS http://127.0.0.1/readyz
```

#### ВМ: открыть HTTP

Сначала проверьте группы безопасности: для выпуска сертификата HTTP должен быть доступен снаружи, а MySQL должен остаться приватным. Измените адрес в .env.cloud:

```ini
WEB_BIND=0.0.0.0
```

Обновите прокси с новым адресом и положите тестовый файл в каталог проверки HTTP-01:

```bash
sudo "${dc[@]}" up -d --no-deps --pull never --wait proxy

sudo install -d -m 0755 runtime/acme/.well-known/acme-challenge
printf '%s\n' ok | sudo tee runtime/acme/.well-known/acme-challenge/preflight >/dev/null
sudo chmod 0644 runtime/acme/.well-known/acme-challenge/preflight
```

#### Рабочая станция: проверить DNS и HTTP

Направьте A-запись на статический IPv4. Для временного стенда можно взять имя от sslip.io на основе IP. В обеих сессиях задайте `NAME` равным этому имени, без схемы и порта. С рабочей станции проверьте приложение и путь для HTTP-01. Второй запрос должен вывести `ok`.

```bash
curl -fsS "http://$NAME/readyz"
curl -fsS "http://$NAME/.well-known/acme-challenge/preflight"
```

#### ВМ: выпустить сертификат

Когда обе проверки пройдут, установите Certbot и выполните пробный выпуск. Если указываете почту, используйте командный адрес.

```bash
sudo apt-get install certbot

sudo certbot certonly --webroot -w "$PWD/runtime/acme" \
  --cert-name netology-final --no-eff-email -d "$NAME" --dry-run
```

Если пробный выпуск прошёл, получите сертификат:

```bash
sudo certbot certonly --webroot -w "$PWD/runtime/acme" \
  --cert-name netology-final --no-eff-email -d "$NAME"
```

#### ВМ: включить HTTPS

Подключите TLS-конфигурацию Compose и проверьте конфигурацию Nginx:

```bash
dc+=(-f compose.tls.yaml)
sudo "${dc[@]}" run --rm --no-deps --pull never proxy nginx -t
```

Если ошибок нет, обновите прокси:

```bash
sudo "${dc[@]}" up -d --no-deps --pull never --wait proxy
```

#### Рабочая станция: проверить HTTPS

Проверьте приложение и демо-страницу, не отключая проверку сертификата:

```bash
curl -fsS "https://$NAME/readyz"
curl -fsS -o /dev/null "https://$NAME/demo"
```

/readyz проверяет приложение и базу. /demo — статическая страница Nginx; с TLS-конфигурацией открывайте её по HTTPS. В [руководстве по TLS](tls.md) описано, как настроить перезагрузку Nginx при обновлении сертификата, проверить продление или подключить свой сертификат.

## Cluster

Локально прогнали mock-тесты Terraform и проверили конфиг Swarm. Развёртывание, переключение при отказе и восстановление в облаке не проверяли.

Используйте отдельный каталог в облаке и отдельный бакет. Запускайте bootstrap из каталога проекта, но задайте для Cluster отдельный `LAB` со своим bootstrap.tfstate. Возьмите [параметры bootstrap](../bootstrap/cluster.tfvars.example), [локальный backend](../bootstrap/cluster.local.hcl.example) и [параметры стенда](../terraform/environments/cluster/lab.tfvars.example) для Cluster.

При проверке S3 используйте префикс `cluster/terraform.tfstate` вместо ключа Standalone. Корневая конфигурация Terraform — terraform/environments/cluster; скрипту запуска передавайте cluster.

### Куда смотреть, если запрос не проходит

| Симптом | Что проверить первым |
| --- | --- |
| TCP-соединение снаружи не открывается | Listener NLB, статусы целей и группу безопасности менеджеров. NLB проверяет /readyz на порту 80. При сбое базы цели тоже могут перестать проходить проверку. |
| TCP работает, HTTPS — нет | Nginx и секреты с сертификатом на менеджерах. NLB не завершает TLS. |
| Nginx отвечает 502 | Задачи сервиса FastAPI и доступность через overlay-сеть. Прокси не привязан к реплике на своём узле. |
| /readyz отвечает 503 | С одного из менеджеров проверьте адрес MySQL для чтения и записи, CA, учётные данные и схему. |
| Команды Swarm не могут обновить кластер | Проверьте, видят ли друг друга хотя бы два менеджера. Потеря кворума Swarm не означает переключение MySQL. |

### Развернуть стек

#### Рабочая станция: создать Cluster и подготовить релиз

Возьмите [планирование и применение Standalone](#2-создать-ресурсы-стенда) за основу, но не копируйте команды как есть. Подставьте backend, файл параметров и каталог данных Terraform для Cluster, а также корневой каталог и аргумент скрипта, указанные выше. В первом плане включите временного пользователя для создания схемы. Адреса bastion, менеджеров и базы возьмите из [выходных значений Cluster](../terraform/environments/cluster/outputs.tf).

Выполните [сборку и отправку образа](#рабочая-станция-получить-параметры-и-отправить-образ) с корневой конфигурацией Terraform для Cluster. Отправляйте образ в реестр Cluster, а не Standalone: у менеджеров есть доступ на скачивание только из своего реестра. Сохраните ссылку на образ с digest.

Задайте `BASTION_IP` по выходным значениям Terraform, затем по очереди подставьте в `MANAGER_IP` приватный адрес каждого менеджера. Выполните из каталога проекта для каждого узла:

```bash
ssh -J "lab@$BASTION_IP" "lab@$MANAGER_IP" 'mkdir -p ~/netology-062'
scp -J "lab@$BASTION_IP" -r stack.yaml deploy db/init.sql env.cluster.sample \
  "lab@$MANAGER_IP:netology-062/"
```

#### Менеджеры: собрать Swarm и скачать образы

Подключитесь к приватным менеджерам через bastion. На первом задайте `MANAGER_IP` равным приватному IP этого узла и инициализируйте Swarm:

```bash
sudo docker swarm init --advertise-addr "$MANAGER_IP"
```

Присоедините ещё два узла в роли менеджеров и проверьте список. Не сохраняйте join-токены в логах и Git.

```bash
sudo docker node ls
```

На каждом менеджере откройте ~/netology-062 и задайте `APP_IMAGE` ссылкой на образ из реестра Cluster. Скачайте приложение и образ Nginx из [stack.yaml](../stack.yaml):

```bash
cd ~/netology-062
sudo bash deploy/prepare-swarm.sh pull "$APP_IMAGE"
sudo docker pull nginx:1.28-alpine
```

#### Создать схему базы и удалить временного пользователя

На одном менеджере, в ~/netology-062, задайте `DB_HOST` как адрес Cluster для чтения и записи, а `DB_NAME` — как имя базы из выходных значений Cluster. Когда MySQL запросит пароль, введите пароль для создания схемы из первого плана Cluster:

```bash
sudo apt-get install mysql-client-8.0
curl -fsS https://storage.yandexcloud.net/cloud-certs/CA.pem -o mysql-ca.pem

mysql --host="$DB_HOST" --user=schema_init --ssl-mode=VERIFY_IDENTITY \
  --ssl-ca=mysql-ca.pem -p "$DB_NAME" < init.sql
```

Когда схема создана, вернитесь в сессию Terraform для Cluster на рабочей станции и сохраните новый план:

```bash
./scripts/terraform-lockbox cluster plan -input=false \
  -var-file="$LAB/lab.tfvars" -var=enable_schema_user=false \
  -out="$LAB/remove-schema-user.tfplan"
```

Применяйте план, только если единственное изменение — удаление `schema_init`. Если есть другие изменения, остановитесь.

```bash
./scripts/terraform-lockbox cluster apply "$LAB/remove-schema-user.tfplan"
```

#### Менеджер: создать секреты и запустить стек

На одном менеджере задайте `LOCKBOX_ID` и `LOCKBOX_VERSION` для этого стенда и создайте секрет базы:

```bash
sudo bash deploy/prepare-swarm.sh db-secret "$LOCKBOX_ID" "$LOCKBOX_VERSION"
```

Создайте внешний Swarm config с CA MySQL и секреты с сертификатом и ключом TLS. Имена возьмите из [env.cluster.sample](../env.cluster.sample). Экспортируйте переменные из этого шаблона в той же сессии Bash. Через sudo передавайте только их.

Проверьте итоговую конфигурацию стека:

```bash
stack_env=APP_IMAGE,DB_HOST,DB_NAME,DB_USER,DB_PASSWORD_SECRET
stack_env+=,MYSQL_CA_CONFIG,TLS_CERT_SECRET,TLS_KEY_SECRET

sudo --preserve-env="$stack_env" docker stack config -c stack.yaml
```

Если конфигурация верная, запустите стек и проверьте состояние сервисов:

```bash
sudo --preserve-env="$stack_env" docker stack deploy --resolve-image never -c stack.yaml netology-062
sudo docker stack services netology-062
```

Проверьте HTTPS через NLB. Для сертификатов используйте DNS-01 и обновляйте оба TLS-секрета вместе. Прежде чем новый узел сможет запустить релиз, скачайте на него образ.

## Эксплуатация

| Задача | Что делать |
| --- | --- |
| Обновление или откат | Сохраните предыдущий digest, скачайте нужный образ до изменения Compose и проверьте /readyz и запись в базу. Откат контейнеров не откатывает схему и учётные данные. |
| Смена пароля базы | Сформируйте план с новой версией Lockbox. Остановитесь, если `password_wo_version` пользователя приложения не меняется. После apply обновите стенд, взяв точную версию из выходных значений Terraform. |
| Восстановление данных | По умолчанию бэкапы MySQL хранятся семь дней, окно — 03:00 UTC. Убедитесь, что бэкап существует, восстановите его в новый приватный кластер и проверьте TLS и данные до переключения. Для восстановления Terraform state остановите запись, сохраните текущую версию и сравните lineage и serial перед восстановлением старой версии. |
| Удаление стенда | При необходимости удалите DNS-записи и артефакты реестра этого проекта. Проверьте и примените сохранённый план удаления Terraform для этой конфигурации, затем убедитесь, что ресурсы удалены. Перед удалением bootstrap очистите версии и маркеры удаления только у state и lock этого стенда. State второго варианта не трогайте. |

Для отката приложения в Swarm выполните на менеджере:

```bash
sudo docker service rollback netology-062_web
```

Для смены пароля в Standalone воспользуйтесь тем же массивом параметров Compose на ВМ, включая TLS-конфигурацию, если она подключена. Укажите `LOCKBOX_VERSION` из применённой конфигурации и подготовьте файл с паролем до пересоздания контейнера приложения:

```bash
APP_IMAGE=$(sudo "${dc[@]}" config --images web)
sudo bash deploy/prepare-vm.sh "$LOCKBOX_ID" "$LOCKBOX_VERSION" "$APP_IMAGE"

sudo "${dc[@]}" up -d --no-deps --pull never --force-recreate --wait web
```

С рабочей станции проверьте /readyz. В Cluster создайте Swarm secret с новым именем и обновите стек. Запланируйте короткое окно: после смены пароля в MySQL клиенты со старым паролем могут не подключаться, пока не обновится приложение.

Не добавляйте пользовательские данные, приватные ключи, контактные адреса, полные планы и state в скриншоты, issues и комментарии к ревью.

## Переиспользовать модули Terraform

[Корневая конфигурация Standalone](../terraform/environments/standalone/main.tf) показывает, какие входы и выходы связаны. Берите схему подключения, не state и учётные данные.

- [Network](../terraform/modules/network/): передайте зоны, CIDR и диапазон IP для SSH. Если подходящая VPC уже есть, модуль можно пропустить.
- [Compute](../terraform/modules/compute/): передайте подсеть, группу безопасности и публичный SSH-ключ. Посмотрите cloud-init: он создаёт пользователя стенда для SSH и при необходимости ставит Docker.
- [Managed MySQL](../terraform/modules/mysql/): передайте сеть, группу безопасности клиентов, размещение хостов и соответствующую версию пароля. Для приложения используйте `db_host`.
- [Registry и IAM](../terraform/modules/registry/): передайте каталог облака и ID секрета Lockbox. Привяжите возвращаемый сервисный аккаунт к ВМ.

Переносите каталог модуля целиком и сверяйте требования к версиям Terraform и провайдера. Если фиксируете Git-ревизию, выбирайте проверенную. Лицензия MIT относится к [исходному примеру приложения](../source/), а не к модулям Terraform. Если нужен универсальный модуль для ВМ, посмотрите [Compute Instance из Yandex Cloud Terraform Modules][1].

[1]: https://github.com/terraform-yc-modules/terraform-yc-compute-instance
