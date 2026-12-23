DROP TABLE IF EXISTS
    application_notes,
    applications,
    module_skills,
    learning_modules,
    vacancy_skills,
    vacancies,
    user_skills,
    skills,
    resume_templates,
    attachments,
    user_profiles,
    users
CASCADE;

-- 1. Пользователи (сохранена структура референса)
CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    password VARCHAR(255) NOT NULL,
    status VARCHAR(50) NOT NULL CHECK (status IN ('active', 'banned', 'deleted')),
    mail VARCHAR(100) NOT NULL UNIQUE
);

-- 2. Профиль кандидата (опыт, локация, готовность к занятости, резюме)
CREATE TABLE user_profiles (
    profile_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL UNIQUE,
    full_name VARCHAR(150),
    experience_level VARCHAR(50) CHECK (experience_level IN ('no_experience', 'intern', 'junior', 'switcher')),
    experience_months INTEGER DEFAULT 0 CHECK (experience_months >= 0),
    city VARCHAR(100),
    work_format VARCHAR(50) CHECK (work_format IN ('office', 'hybrid', 'remote', 'any')),
    employment_type VARCHAR(50) CHECK (employment_type IN ('internship', 'part_time', 'gph', 'full_time')),
    resume_summary TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_profiles_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- 3. Навыки (аналог category из референса)
CREATE TABLE skills (
    skill_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    skill_type VARCHAR(50) DEFAULT 'hard' CHECK (skill_type IN ('hard', 'soft', 'tool'))
);

-- 4. Связь пользователь <-> навыки (M:N)
CREATE TABLE user_skills (
    user_skills_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    skill_id INTEGER NOT NULL,
    proficiency_level VARCHAR(50) DEFAULT 'basic' CHECK (proficiency_level IN ('basic', 'intermediate', 'confident')),
    CONSTRAINT fk_us_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_us_skill FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE CASCADE,
    CONSTRAINT uq_user_skill UNIQUE (user_id, skill_id)
);

-- 5. Вакансии (аналог routes/places)
CREATE TABLE vacancies (
    vacancy_id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    company_name VARCHAR(150) NOT NULL,
    description TEXT,
    grade VARCHAR(50) NOT NULL CHECK (grade IN ('intern', 'junior')),
    city VARCHAR(100),
    work_format VARCHAR(50) CHECK (work_format IN ('office', 'hybrid', 'remote')),
    employment_type VARCHAR(50) CHECK (employment_type IN ('internship', 'part_time', 'gph', 'full_time')),
    salary_from INTEGER,
    salary_to INTEGER,
    source_type VARCHAR(50) DEFAULT 'direct' CHECK (source_type IN ('direct', 'partner', 'aggregator')),
    external_url VARCHAR(255),
    is_paid_placement BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. Связь вакансия <-> навыки (M:N)
CREATE TABLE vacancy_skills (
    vacancy_skills_id SERIAL PRIMARY KEY,
    vacancy_id INTEGER NOT NULL,
    skill_id INTEGER NOT NULL,
    is_required BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_vs_vacancy FOREIGN KEY (vacancy_id) REFERENCES vacancies(vacancy_id) ON DELETE CASCADE,
    CONSTRAINT fk_vs_skill FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE CASCADE,
    CONSTRAINT uq_vacancy_skill UNIQUE (vacancy_id, skill_id)
);

-- 7. Образовательные модули (гайды, чек-листы, мини-курсы)
CREATE TABLE learning_modules (
    module_id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    category VARCHAR(100),
    summary TEXT,
    content_markdown TEXT,
    duration_minutes INTEGER,
    external_course_url VARCHAR(255),
    is_verified_by_hr BOOLEAN DEFAULT TRUE
);

-- 8. Связь модуль <-> навыки (какие пробелы закрывает модуль)
CREATE TABLE module_skills (
    module_skills_id SERIAL PRIMARY KEY,
    module_id INTEGER NOT NULL,
    skill_id INTEGER NOT NULL,
    CONSTRAINT fk_ms_module FOREIGN KEY (module_id) REFERENCES learning_modules(module_id) ON DELETE CASCADE,
    CONSTRAINT fk_ms_skill FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE CASCADE,
    CONSTRAINT uq_module_skill UNIQUE (module_id, skill_id)
);

-- 9. Шаблоны сопроводительных писем и резюме
CREATE TABLE resume_templates (
    template_id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    template_type VARCHAR(50) NOT NULL CHECK (template_type IN ('cover_letter', 'resume_section', 'checklist')),
    target_grade VARCHAR(50) CHECK (target_grade IN ('intern', 'junior', 'all')),
    body_text TEXT NOT NULL
);

-- 10. Отклики (трекер откликов кандидата)
CREATE TABLE applications (
    application_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    vacancy_id INTEGER NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'sent' CHECK (status IN ('sent', 'in_progress', 'rejected', 'offer')),
    cover_letter TEXT,
    next_step_instruction TEXT,
    applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_app_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_app_vacancy FOREIGN KEY (vacancy_id) REFERENCES vacancies(vacancy_id) ON DELETE CASCADE,
    CONSTRAINT uq_user_vacancy UNIQUE (user_id, vacancy_id)
);

-- 11. Заметки и история шагов по отклику
CREATE TABLE application_notes (
    note_id SERIAL PRIMARY KEY,
    application_id INTEGER NOT NULL,
    note_text TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_notes_application FOREIGN KEY (application_id) REFERENCES applications(application_id) ON DELETE CASCADE
);

-- 12. Вложения (резюме в PDF, портфолио, скриншоты тестовых)
CREATE TABLE attachments (
    attachment_id SERIAL PRIMARY KEY,
    user_id INTEGER,
    application_id INTEGER,
    module_id INTEGER,
    mime_type VARCHAR(50),
    file_path VARCHAR(255) NOT NULL,
    CONSTRAINT fk_att_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_att_application FOREIGN KEY (application_id) REFERENCES applications(application_id) ON DELETE CASCADE,
    CONSTRAINT fk_att_module FOREIGN KEY (module_id) REFERENCES learning_modules(module_id) ON DELETE CASCADE
);

-- Индексы для фильтрации вакансий (цель: подбор <= 2 сек)
CREATE INDEX idx_vacancies_filter ON vacancies (grade, city, work_format);
CREATE INDEX idx_applications_user_status ON applications (user_id, status);

-- Тестовые данные
INSERT INTO users (password, status, mail) VALUES
('hashed_pass_101', 'active', 'anna.student@example.ru'),
('hashed_pass_102', 'active', 'max.switcher@example.ru'),
('hashed_pass_103', 'banned', 'spam_recruiter@example.ru'),
('hashed_pass_104', 'active', 'sofia.spo@example.ru'),
('hashed_pass_105', 'deleted', 'old.candidate@example.ru');

INSERT INTO user_profiles (user_id, full_name, experience_level, experience_months, city, work_format, employment_type, resume_summary) VALUES
(1, 'Анна Морозова', 'intern', 3, 'Москва', 'hybrid', 'internship', 'Студентка 3 курса, делала учебные проекты на Python и SQL.'),
(2, 'Максим Громов', 'switcher', 0, 'Санкт-Петербург', 'remote', 'full_time', 'Переход из продаж в продуктовый анализ, прошёл курс по SQL и BI.'),
(4, 'София Лебедева', 'junior', 9, 'Казань', 'any', 'part_time', 'Выпускница колледжа, опыт вёрстки и поддержки пользователей.');

INSERT INTO skills (name, skill_type) VALUES
('SQL', 'hard'),
('Python', 'hard'),
('Git', 'tool'),
('Figma', 'tool'),
('Коммуникация', 'soft'),
('Английский B1', 'hard');

INSERT INTO user_skills (user_id, skill_id, proficiency_level) VALUES
(1, 1, 'basic'),
(1, 2, 'intermediate'),
(1, 3, 'basic'),
(2, 1, 'confident'),
(2, 5, 'confident'),
(4, 4, 'intermediate'),
(4, 3, 'basic');

INSERT INTO vacancies (title, company_name, description, grade, city, work_format, employment_type, salary_from, salary_to, source_type, is_paid_placement) VALUES
('Стажёр-аналитик данных', 'StartLab', 'Помощь в выгрузках, написании простых SQL-запросов и оформлении отчётов.', 'intern', 'Москва', 'hybrid', 'internship', 45000, 60000, 'direct', FALSE),
('Junior Python-разработчик', 'CloudWay', 'Доработка внутренних сервисов, работа с API и Git под руководством ментора.', 'junior', 'Санкт-Петербург', 'remote', 'full_time', 80000, 110000, 'partner', TRUE),
('Стажёр UX/UI-дизайнер', 'DesignHub', 'Сборка UI-китов в Figma, участие в разборе пользовательских сценариев.', 'intern', 'Казань', 'remote', 'part_time', 35000, 50000, 'aggregator', FALSE);

INSERT INTO vacancy_skills (vacancy_id, skill_id, is_required) VALUES
(1, 1, TRUE),
(1, 2, FALSE),
(2, 2, TRUE),
(2, 3, TRUE),
(2, 6, FALSE),
(3, 4, TRUE),
(3, 5, TRUE);

INSERT INTO learning_modules (title, category, summary, content_markdown, duration_minutes, external_course_url, is_verified_by_hr) VALUES
('Как описать учебный проект в резюме', 'Резюме', 'Чек-лист: задача, стек, метрика результата без воды.', '## Структура\n1. Цель\n2. Инструменты\n3. Итог', 15, NULL, TRUE),
('Базовый SQL для первых собеседований', 'Хард-скиллы', 'JOIN, GROUP BY, фильтрация и частые задачи стажёров.', 'Повторите агрегации и NULL.', 40, 'https://example.org/sql-start', TRUE),
('Сопроводительное письмо без опыта', 'Отклики', 'Как показать мотивацию и релевантную практику.', 'Фокус на задаче команды.', 10, NULL, TRUE);

INSERT INTO module_skills (module_id, skill_id) VALUES
(1, 5),
(2, 1),
(3, 5);

INSERT INTO resume_templates (title, template_type, target_grade, body_text) VALUES
('Отклик на стажировку (шаблон)', 'cover_letter', 'intern', 'Здравствуйте! Ищу стажировку по направлению {{role}}, имею опыт в {{skills}} на учебных задачах.'),
('Блок «Учебные проекты»', 'resume_section', 'all', 'Название проекта — стек, роль, что получилось измерить.');

INSERT INTO applications (user_id, vacancy_id, status, cover_letter, next_step_instruction) VALUES
(1, 1, 'in_progress', 'Готова к тестовому заданию по SQL.', 'Подготовьте примеры запросов с JOIN и напишите рекрутеру через 2 рабочих дня.'),
(2, 1, 'sent', 'Опыт работы с BI и SQL.', 'Дождитесь обратной связи по скринингу резюме.'),
(4, 3, 'offer', 'Приложила портфолио в Figma.', 'Сверьте условия договора и график до подтверждения оффера.');

INSERT INTO application_notes (application_id, note_text) VALUES
(1, 'Созвон с HR прошёл спокойно, попросили прислать репозиторий на GitHub.'),
(3, 'Предложили гибридный формат на первые 3 месяца.');

INSERT INTO attachments (user_id, application_id, module_id, mime_type, file_path) VALUES
(1, 1, NULL, 'application/pdf', '/uploads/resumes/anna_morozova_cv.pdf'),
(4, 3, NULL, 'application/pdf', '/uploads/resumes/sofia_lebedeva_portfolio.pdf'),
(NULL, NULL, 1, 'application/pdf', '/uploads/guides/resume_checklist.pdf');
