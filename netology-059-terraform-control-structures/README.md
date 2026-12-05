# Домашнее задание к занятию «Управляющие конструкции в коде Terraform»

Студент: Игорь Мосийчук

[Условие](source/03/hw-03.md) · [Исходный код](source/03/src/) · [Решение](terraform/) · [Оригинал на GitHub](https://github.com/netology-code/ter-homeworks/blob/90068eba4d48435608fca604f1614f5a991189c3/03/hw-03.md)

## Задание 1

<details>
<summary>Условие</summary>

1. Изучите проект.
2. Инициализируйте проект, выполните код.


Приложите скриншот входящих правил «Группы безопасности» в ЛК Yandex Cloud .

</details>

### Решение

Поднял [сеть и подсеть](terraform/network.tf) в ru-central1-a на Terraform 1.15.9. В [группе безопасности](terraform/security.tf) разрешил SSH только со своего IPv4, а HTTP и HTTPS только из подсети.

![Входящие правила группы безопасности в Yandex Cloud, адрес источника SSH скрыт](docs/screenshots/task-01-security-group.png)

## Задание 2

<details>
<summary>Условие</summary>

1. Создайте файл count-vm.tf. Опишите в нём создание двух **одинаковых** ВМ  web-1 и web-2 (не web-0 и web-1) с минимальными параметрами, используя мета-аргумент **count loop**. Назначьте ВМ созданную в первом задании группу безопасности.(как это сделать узнайте в документации провайдера yandex/compute_instance )
2. Создайте файл for_each-vm.tf. Опишите в нём создание двух ВМ для баз данных с именами "main" и "replica" **разных** по cpu/ram/disk_volume , используя мета-аргумент **for_each loop**. Используйте для обеих ВМ одну общую переменную типа:
```
variable "each_vm" {
  type = list(object({  vm_name=string, cpu=number, ram=number, disk_volume=number }))
}
```
При желании внесите в переменную все возможные параметры.
3. ВМ, описанные в файле count-vm.tf, должны создаваться после ВМ, описанных в файле for_each-vm.tf.
4. Используйте функцию file в local-переменной для считывания ключа ~/.ssh/id_rsa.pub и его последующего использования в блоке metadata, взятому из ДЗ 2.
5. Инициализируйте проект, выполните код.

</details>

### Решение

Создал [web-1 и web-2](terraform/count-vm.tf) через count, [main и replica](terraform/for_each-vm.tf) через for_each. У main больше CPU, памяти и места на диске. Задал зависимость: в журнале обе БД создались раньше web-ВМ.

Назначил [группу безопасности на сетевые интерфейсы](https://registry.terraform.io/providers/yandex-cloud/yandex/0.206.0/docs/resources/compute_instance). [Открытый SSH-ключ](terraform/network.tf) прочитал функцией file.

## Задание 3

<details>
<summary>Условие</summary>

1. Создайте 3 одинаковых виртуальных диска размером 1 Гб с помощью ресурса yandex_compute_disk и мета-аргумента count в файле **disk_vm.tf** .
2. Создайте в том же файле **одиночную**(использовать count или for_each запрещено из-за задания №4) ВМ c именем "storage"  . Используйте блок **dynamic secondary_disk{..}** и мета-аргумент for_each для подключения созданных вами дополнительных дисков.

</details>

### Решение

Создал через count [три диска по 1 ГиБ](terraform/disk_vm.tf). Подключил их к одной ВМ storage динамическим блоком `secondary_disk`.

## Задание 4

<details>
<summary>Условие</summary>

1. В файле ansible.tf создайте inventory-файл для ansible.
Используйте функцию tepmplatefile и файл-шаблон для создания ansible inventory-файла из лекции.
Готовый код возьмите из демонстрации к лекции [**demonstration2**](https://github.com/netology-code/ter-homeworks/tree/main/03/demo).
Передайте в него в качестве переменных группы виртуальных машин из задания 2.1, 2.2 и 3.2, т. е. 5 ВМ.
2. Инвентарь должен содержать 3 группы и быть динамическим, т. е. обработать как группу из 2-х ВМ, так и 999 ВМ.
3. Добавьте в инвентарь переменную  [**fqdn**](https://cloud.yandex.ru/docs/compute/concepts/network#hostname).
```
[webservers]
web-1 ansible_host=<внешний ip-адрес> fqdn=<полное доменное имя виртуальной машины>
web-2 ansible_host=<внешний ip-адрес> fqdn=<полное доменное имя виртуальной машины>

[databases]
main ansible_host=<внешний ip-адрес> fqdn=<полное доменное имя виртуальной машины>
replica ansible_host<внешний ip-адрес> fqdn=<полное доменное имя виртуальной машины>

[storage]
storage ansible_host=<внешний ip-адрес> fqdn=<полное доменное имя виртуальной машины>
```
Пример fqdn: ```web1.ru-central1.internal```(в случае указания переменной hostname(не путать с переменной name)); ```fhm8k1oojmm5lie8i22a.auto.internal```(в случае отсутвия перменной hostname - автоматическая генерация имени,  зона изменяется на auto). нужную вам переменную найдите в документации провайдера или terraform console.
4. Выполните код. Приложите скриншот получившегося файла.

Для общего зачёта создайте в вашем GitHub-репозитории новую ветку terraform-03. Закоммитьте в эту ветку свой финальный код проекта, пришлите ссылку на коммит.
**Удалите все созданные ресурсы**.

</details>

### Решение

Сгенерировал [inventory для Ansible](terraform/ansible.tf) через templatefile. В файле пять ВМ в трёх группах: webservers, databases и storage. Внешние IP и FQDN сверил с данными Terraform.

![Ansible inventory после первого запуска с внешними адресами](docs/screenshots/task-04-inventory-public.png)

## Задание 5* (необязательное)

<details>
<summary>Условие</summary>

1. Напишите output, который отобразит ВМ из ваших ресурсов count и for_each в виде списка словарей :
```
[
 {
  "name" = 'имя ВМ1'
  "id"   = 'идентификатор ВМ1'
  "fqdn" = 'Внутренний FQDN ВМ1'
 },
 {
  "name" = 'имя ВМ2'
  "id"   = 'идентификатор ВМ2'
  "fqdn" = 'Внутренний FQDN ВМ2'
 },
 ....
...итд любое количество ВМ в ресурсе(те требуется итерация по ресурсам, а не хардкод) !!!!!!!!!!!!!!!!!!!!!
]
```
Приложите скриншот вывода команды ```terrafrom output```.

</details>

### Решение

В [vm_info](terraform/outputs.tf) собрал имя, ID и FQDN каждой из четырёх ВМ: web-1, web-2, main и replica. ВМ storage в вывод не включал.

![Вывод terraform output vm_info для четырёх ВМ](docs/screenshots/task-05-terraform-output.png)

## Задание 6* (необязательное)

<details>
<summary>Условие</summary>

1. Используя null_resource и local-exec, примените ansible-playbook к ВМ из ansible inventory-файла.
Готовый код возьмите из демонстрации к лекции [**demonstration2**](https://github.com/netology-code/ter-homeworks/tree/main/03/demo).
3. Модифицируйте файл-шаблон hosts.tftpl. Необходимо отредактировать переменную ```ansible_host="<внешний IP-address или внутренний IP-address если у ВМ отсутвует внешний адрес>```.

Для проверки работы уберите у ВМ внешние адреса(nat=false). Этот вариант используется при работе через bastion-сервер.
Для зачёта предоставьте код вместе с основной частью задания.

</details>

### Решение

Снял внешние IP с пяти ВМ без пересоздания. [Шаблон](terraform/hosts.tftpl) подставил внутренние адреса. Публичный IP остался только у [bastion](terraform/bastion.tf), через который Ansible подключился по ProxyJump.

![Inventory с внутренними IP и подключением через ProxyJump](docs/screenshots/task-06-inventory-private.png)

[Через local-exec](terraform/ansible.tf) запустил [playbook](terraform/check.yml). На всех пяти ВМ прошли обе проверки: ожидание SSH и Ansible ping. В итогах нет ошибок и недоступных хостов.

![Ansible PLAY RECAP после отключения внешних адресов учебных ВМ](docs/screenshots/task-06-ansible-private.png)

После проверки Terraform удалил все 15 ресурсов стенда. State пуст, в каталоге Yandex Cloud не осталось дисков.

## Задание 7* (необязательное)

<details>
<summary>Условие</summary>

Ваш код возвращает вам следущий набор данных:
```
> local.vpc
{
  "network_id" = "enp7i560tb28nageq0cc"
  "subnet_ids" = [
    "e9b0le401619ngf4h68n",
    "e2lbar6u8b2ftd7f5hia",
    "b0ca48coorjjq93u36pl",
    "fl8ner8rjsio6rcpcf0h",
  ]
  "subnet_zones" = [
    "ru-central1-a",
    "ru-central1-b",
    "ru-central1-c",
    "ru-central1-d",
  ]
}
```
Предложите выражение в terraform console, которое удалит из данной переменной 3 элемент из: subnet_ids и subnet_zones.(значения могут быть любыми) Образец конечного результата:
```
> <некое выражение>
{
  "network_id" = "enp7i560tb28nageq0cc"
  "subnet_ids" = [
    "e9b0le401619ngf4h68n",
    "e2lbar6u8b2ftd7f5hia",
    "fl8ner8rjsio6rcpcf0h",
  ]
  "subnet_zones" = [
    "ru-central1-a",
    "ru-central1-b",
    "ru-central1-d",
  ]
}
```

</details>

### Решение

```hcl
merge(local.vpc, { subnet_ids = [for i, id in local.vpc.subnet_ids : id if i != 2], subnet_zones = [for i, zone in local.vpc.subnet_zones : zone if i != 2] })
```

В консоли Terraform проверил, что из [обоих списков](terraform/console/values.tf) исчезли третьи элементы: subnet-c и ru-central1-c. Идентификатор сети остался прежним.

![Результат удаления третьих элементов в Terraform console](docs/screenshots/task-07-console.png)

## Задание 8* (необязательное)

<details>
<summary>Условие</summary>

Идентифицируйте и устраните намеренно допущенную в tpl-шаблоне ошибку. Обратите внимание, что terraform сам сообщит на какой строке и в какой позиции ошибка!
```
[webservers]
%{~ for i in webservers ~}
${i["name"]} ansible_host=${i["network_interface"][0]["nat_ip_address"] platform_id=${i["platform_id "]}}
%{~ endfor ~}
```

</details>

### Решение

[Исходный шаблон](terraform/console/task8-broken.tftpl) вернул «Invalid character» на третьей строке. В [исправленном шаблоне](terraform/console/task8-fixed.tftpl) закрыл подстановку адреса и убрал пробел в ключе `platform_id`. Повторный вызов вывел заголовок группы и строку web-1.

![Ошибка шаблона и результат после исправления](docs/screenshots/task-08-template-before-after.png)

## Задание 9* (необязательное)

<details>
<summary>Условие</summary>

Напишите  terraform выражения, которые сформируют списки:
1. ["rc01","rc02","rc03","rc04",rc05","rc06",rc07","rc08","rc09","rc10....."rc99"] те список от "rc01" до "rc99"
2. ["rc01","rc02","rc03","rc04",rc05","rc06","rc11","rc12","rc13","rc14",rc15","rc16","rc19"....."rc96"] те список от "rc01" до "rc96", пропуская все номера, заканчивающиеся на "0","7", "8", "9", за исключением "rc19"

</details>

### Решение

Во втором списке остаются числа с последней цифрой от 1 до 6 и отдельно 19.

```hcl
[for n in range(1, 100) : format("rc%02d", n)]
[for n in range(1, 97) : format("rc%02d", n) if (n % 10 >= 1 && n % 10 <= 6) || n == 19]
```
