-- 1. Потребители на платформата
CREATE TABLE users (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    -- SMTP или OAuth настройки, за да се праща от името на потребителя (не от общ спам домейн)
    smtp_credentials JSON NULL, 
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- 2. Базови CV шаблони и данни на потребителя (използва се от WriteCVService)
CREATE TABLE cv_templates (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    title VARCHAR(100) NOT NULL, -- напр. "Senior PHP / DevOps"
    raw_content TEXT NOT NULL, -- Markdown или LaTeX шаблон с плейсхолдъри
    skills_pool JSON NOT NULL, -- Списък с реални умения, за да не халюцинира AI-ът
    target_keywords JSON NULL, -- Филтър кои обяви да хваща бота (напр. ["PHP", "Laravel", "Docker"])
    is_default BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- 3. Извлечени и парснати обяви (използва се от GetJobService, ParseJobService, GetJobContactService)
CREATE TABLE jobs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    external_hash CHAR(64) NOT NULL UNIQUE, -- SHA-256 от URL-а или заглавието+фирмата против дублиране
    source VARCHAR(50) NOT NULL, -- напр. "dev.bg", "jobs.bg", "linkedin"
    source_url VARCHAR(500) NOT NULL,
    company_name VARCHAR(150) NULL,
    title VARCHAR(200) NOT NULL,
    raw_description TEXT NOT NULL,
    -- Резултатът от ParseJobService::parse()
    parsed_requirements JSON NULL, -- {"stack": ["PHP 8.3", "MySQL"], "seniority": "Mid/Senior", "remote": true}
    -- Резултатът от GetJobContactService::getEmail()
    contact_email VARCHAR(255) NULL, 
    status ENUM('new', 'parsed', 'no_contact', 'expired') DEFAULT 'new',
    scraped_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_status (status),
    INDEX idx_contact_email (contact_email)
);

-- 4. Генерирани CV-та и статус на изпращане (използва се от WriteCVService и SendCVService)
CREATE TABLE applications (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    job_id BIGINT UNSIGNED NOT NULL,
    cv_template_id BIGINT UNSIGNED NOT NULL,
    -- Резултатът от WriteCVService::writeCv()
    tailored_cv_content TEXT NOT NULL, 
    generated_pdf_path VARCHAR(500) NULL,
    cover_letter TEXT NULL,
    -- Статус на SendCVService::send()
    status ENUM('draft', 'queued', 'sent', 'failed', 'replied') DEFAULT 'draft',
    error_log TEXT NULL,
    sent_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- Гарантира, че един потребител няма да прати 2 пъти CV за една и съща обява
    UNIQUE KEY unique_user_job (user_id, job_id), 
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (job_id) REFERENCES jobs(id) ON DELETE RESTRICT,
    FOREIGN KEY (cv_template_id) REFERENCES cv_templates(id) ON DELETE RESTRICT
);
