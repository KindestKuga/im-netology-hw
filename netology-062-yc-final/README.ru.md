# Развёртывание Docker-приложения в Yandex Cloud

[Основной README (EN)](README.md) · [Руководство по запуску](docs/deploy.ru.md)

Это заготовка для небольшого веб-приложения в Yandex Cloud. Docker Compose поднимает Nginx и FastAPI на одной ВМ, а данные хранит приватная Managed MySQL. Terraform создаёт сеть, ВМ, базу и реестр.

Начните со Standalone, если простой при отказе ВМ допустим. Cluster — вариант для трёх зон; в Yandex Cloud он не развёрнут.

## Архитектура

### Standalone · развёрнут в облаке

```mermaid
%%{init: {"flowchart": {"curve": "stepBefore", "rankSpacing": 22, "nodeSpacing": 16}}}%%
flowchart LR
    Client[Клиент] --> Ingress
    subgraph VM[ВМ Ubuntu · Docker Compose]
        Ingress[Nginx] --> App[FastAPI]
    end
    App --> DB[(Приватный MySQL)]
```

Только Nginx публикует порты 80 и 443. Он передаёт запросы FastAPI по сети Compose. FastAPI подключается к MySQL по TLS в приватной подсети. Если ВМ недоступна, оба контейнера недоступны. ВМ загружает образ из Cloud Registry по точному digest и читает выбранную версию пароля из Lockbox.

![Контейнеры на ВМ: Nginx публикует 80 и 443, порт FastAPI на хосте не открыт](docs/screenshots/compose-ingress.png)

### Cluster · вариант на Swarm

```mermaid
%%{init: {"flowchart": {"curve": "stepBefore", "rankSpacing": 20, "nodeSpacing": 16}}}%%
flowchart LR
    NLB[Публичный TCP NLB] --> A
    NLB --> B
    NLB --> C
    subgraph Swarm[Приватный Swarm · кворум 2 из 3]
        A[Зона 1 · Nginx] --> Web
        B[Зона 2 · Nginx] --> Web
        C[Зона 3 · Nginx] --> Web
        Web[Сервис FastAPI<br/>по реплике на manager]
    end
    Web --> DB[(Приватный MySQL<br/>адрес для записи)]
```

В каждой зоне своя ВМ с ролью manager. NLB опрашивает `/readyz` по HTTP и направляет трафик на узлы, которые проходят проверку. TLS завершает Nginx. Через overlay-сеть он может передать запрос реплике FastAPI на другом узле. Для кворума Swarm нужны два менеджера. MySQL выбирает узел для записи независимо от Swarm: приложение подключается по TLS к адресу чтения и записи. Перед использованием проверьте переключение при отказе и восстановление из резервной копии в облаке.

## С чего начать

Начните с локального запуска. Откройте каталог проекта, [подготовьте файлы с тестовыми паролями](docs/deploy.ru.md#подготовить-локальные-файлы), затем выполните:

```bash
docker compose -p netology-062-local --env-file env.local.sample \
  -f compose.yaml -f compose.local.yaml up -d --build --wait
curl -fsS http://127.0.0.1:18080/readyz
```

По адресу [localhost:18080/demo](http://127.0.0.1:18080/demo) откроется страница Nginx. `/readyz` проверяет, что приложение может читать из MySQL. В облаке при этом ничего не создаётся. В инструкции есть [smoke-тест и команда очистки](docs/deploy.ru.md#запустить-и-проверить-стек).

Для облачной ВМ используйте [инструкцию Standalone](docs/deploy.ru.md#развернуть-standalone). Отправьте образ в Cloud Registry и укажите ВМ, какую именно сборку брать. Для этого нужен digest: отпечаток образа вида `sha256:…`, который, в отличие от тега, не переедет на другую сборку. Если нужен CI/CD, перенесите в пайплайн сборку и smoke-тест, а на развёртывание передавайте этот же digest.

Если нужен именно Swarm, начните с [заметок по Cluster](docs/deploy.ru.md#cluster). Подготовьте отдельный каталог в облаке, backend и бюджет.

## Что менять под своё приложение

| Задача | Где менять |
| --- | --- |
| Зоны, размеры, окно резервного копирования | Параметры [Standalone](terraform/environments/standalone/lab.tfvars.example) или [Cluster](terraform/environments/cluster/lab.tfvars.example) |
| Образ, health check контейнера, схема базы | [Dockerfile](Dockerfile), [Compose](compose.yaml) и [схема](db/init.sql) |
| Выбрать бакет для этого Terraform root | [Шаблон backend](terraform/backend.local.hcl.example) и [когда его использовать](docs/deploy.ru.md#2-создать-ресурсы-стенда) |
| Переиспользование части инфраструктуры | [Как подключить модули Terraform к своему проекту](docs/deploy.ru.md#переиспользовать-модули-terraform) |
| Обновление, ротация или остановка стенда | [Эксплуатация](docs/deploy.ru.md#эксплуатация) и [руководство по TLS (EN)](docs/tls.md) |

В Standalone зоны приложения и базы меняются независимо. Логические ключи Terraform при этом сохраняются, но перенос в другую зону всё равно может привести к замене ресурса. На рабочем стенде сначала посмотрите план.

## Работа в команде

Bootstrap выполняют один раз для каждого окружения. Остальные участники используют существующий backend и выбранную версию Lockbox, а не создают новый бакет ради плана. Изменения ресурсов обсуждайте в Git, запись в общий state оставляйте под блокировкой. Не коммитьте сырой план и state. Для отката релиза сохраните предыдущий digest образа. Откат образа не возвращает старую схему базы или пароль.

[Исходный пример с курса и его лицензия MIT](source/) отделены от [адаптированного приложения](app/), модулей Terraform и скриптов развёртывания.
