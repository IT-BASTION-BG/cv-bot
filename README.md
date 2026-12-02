# CVBot — Автоматизирана платформа за адаптиране на CV и кандидатстване

Уеб приложение за разработчици, което автоматично анализира обяви за работа, адаптира базовото CV на потребителя спрямо конкретните технически изисквания в обявата и изпраща кандидатурата по имейл.

## Основна архитектура

Системата е разделена на независими сървиси, управлявани от конзолен worker (`CVBot`):

1. **`GetJobService`** — Събира нови обяви от конфигурирани източници и ги записва в базата с уникален хеш (`external_hash`).
2. **`ParseJobService`** — Извлича структурирани изисквания (технологичен стек, ниво, модел на работа) от суровия текст на обявата чрез LLM.
3. **`GetJobContactService`** — Намира и валидира имейл адрес за контакт от текста на обявата или фирмения профил.
4. **`WriteCVService`** — Съпоставя изискванията на обявата с базовия шаблон и реалните умения на потребителя (`skills_pool`), генерирайки персонализирано CV (Markdown -> PDF).
5. **`SendCVService`** — Изпраща генерираното CV и придружително писмо през личния SMTP/OAuth акаунт на потребителя и логва резултата.

## Технологичен стек и примерен код на бота

* **Backend:** PHP 8.3+ (Laravel / Symfony или Vanilla PHP с PSR-4 autoloading)
* **База данни:** MySQL 8.0+ / MariaDB 10.11+
* **Опашки и кеш:** Redis (за асинхронно генериране и изпращане)
* **PDF генератор:** WeasyPrint / Dompdf / Gotenberg (Docker)
* **AI интеграция:** OpenAI / Anthropic / локален Ollama API

```php
namespace App/Console/Commands;

class CVBot extends Command {
  
  public function __construct__(
    private readonly GetJobService $jobService,
    private readonly ParseJobService $jobParseService,
    private readonly GetJobContactService $jobContactService,
    private readonly WriteCVService $cvWriteService,
    private readonly SendCVService $cvSendService

  ) {
    self::parrent();
  }

  public function handle() {
    $job = $this->jobService->get();
    $jobRequirements = $this->jobParseService->parse($job);
    $jobEmail = $this->jobContactService->getEmail($job);
    $cvContent = $this->cvWriteService->writeCv($template, $jobRequirements);
    
    $this->cvSendService->send($jobEmail, $cvContent); // Тука тва е wrapper на Mail фасадата примерно ако е на laravel писано, или нещо друго ако е на vanilla php
  }
}
```

## Инсталация и локално стартиране

### 1. Клониране и зависимости
```bash
git clone [https://github.com/username/cvbot.git](https://github.com/username/cvbot.git)
cd cvbot
composer install

```

### 2. Конфигурация

Копирайте примерния конфигурационен файл и попълнете достъпите до базата данни, Redis и LLM API ключа:

```bash
cp .env.example .env

```

### 3. База данни

Импортирайте схемата от `database/schema.sql` (или стартирайте миграциите):

```bash
mysql -u root -p cvbot_db < database/schema.sql

```

### 4. Стартиране на бота

За еднократно изпълнение на цикъла:

```bash
php artisan app:cv-bot
# или при Vanilla PHP:
php bin/console cv:bot

```

За автоматично изпълнение на всеки 30 минути добавете в `crontab`:

```cron
*/30 * * * * cd /path/to/cvbot && php artisan app:cv-bot >> /var/log/cvbot.log 2>&1

```

## Поток на данните (Workflow)

`[Нова обява]` -> `jobs (status: new)` -> **`ParseJobService`** -> `jobs (status: parsed)` -> Съвпадение с `cv_templates` -> **`WriteCVService`** -> `applications (status: queued)` -> **`SendCVService`** -> `applications (status: sent)`

## Сигурност и ограничения

* **Rate Limiting:** Изпращането на имейли е ограничено до X писма на час на потребител с произволно закъснение (jitter), за да се избегнат спам филтри.
* **Ръчно одобрение (Optional):** Потребителите могат да настроят статус `draft` по подразбиране, за да преглеждат генерираното CV преди изпращане.
* **Криптиране:** Всички `smtp_credentials` се съхраняват криптирани (AES-256) на ниво приложение.

## Лиценз

MIT
