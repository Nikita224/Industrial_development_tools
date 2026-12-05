# ДЗ № 1. JFrog Artifactory

Стенд — Artifactory OSS 7.161.15 и PostgreSQL 16 в Docker Compose. [Задания](https://github.com/vladoky/artifactory-lab-students)

| № | Результат | Подтверждение |
|---|---|---|
| 1 | Artifactory и PostgreSQL запущены | [`docker compose ps`](evidence/task01.txt) |
| 2 | Проверка готовности и веб-интерфейс вернули HTTP 200 | [Ответы сервера](evidence/task02.txt) |
| 3 | Пароль `admin` изменён. Вход с новым паролем выполнен | [Главный экран](evidence/task03.png) |
| 4 | Создан локальный Generic-репозиторий `myapp-local` | [Список репозиториев](evidence/task04.png) |
| 5 | `myapp-local` есть в ответе REST API | [JSON](evidence/task05.json) |
| 6 | Собран архив `myapp-1.0.0.tar.gz` с файлами `main.py` и `VERSION` | [`tar -tzf`](evidence/task06.txt) |
| 7 | Архив `1.0.0` загружен в `myapp-local` | [Ответ API](evidence/task07.json) |
| 8 | SHA-256 в интерфейсе совпала с суммой из ответа загрузки | [Панель файла](evidence/task08.png) |
| 9 | Архив `1.0.0` скачан. Размер — 187 байт | [`ls -la`](evidence/task09.txt) |
| 10 | SHA-256 скачанного архива совпала с SHA-256 из API. После изменения копии сумма изменилась | [Контрольные суммы](evidence/task10.txt) |
| 11 | Опубликована версия `1.0.1`. В дереве есть обе версии с разными SHA-256 | [Дерево](evidence/task11.png), [ответ загрузки](evidence/task11.json) |
| 12 | Получены метаданные файла и список версий | [Метаданные](evidence/task12.json), [каталог версий](evidence/task12-versions.json) |
| 13 | Из JSON извлечено одно значение SHA-256 | [Вывод](evidence/task13.txt) |
| 14 | Верная SHA-256 — HTTP 201, неверная — HTTP 409. SHA-256 сохранённого файла совпала с верной | [Коды и сумма](evidence/task14.txt) |
| 15 | AQL вернул три архива. Запрос по версии `1.0.0` вернул один файл | [Все архивы](evidence/task15-all.json), [запрос](evidence/task15-query.txt), [ответ](evidence/task15-version.json) |

## Конвейер из задания 13

```bash
curl -fsS --netrc-file "$ARTIFACTORY_NETRC" \
  http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz \
  | grep '"sha256"' | cut -d'"' -f4 | sort -u
```
