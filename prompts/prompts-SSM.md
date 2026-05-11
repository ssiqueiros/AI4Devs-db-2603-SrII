# Prompts iniciales — Expansión del schema LTI (Prisma + PostgreSQL)

Este archivo recoge el prompt original que dio origen al trabajo sobre `backend/prisma/schema.prisma`, y los tres sub-prompts efectivos que se ejecutaron: schema, índices y migración.

---

## 1. Prompt original (literal)

> Eres un experto en bases de datos PostgreSQL y Prisma ORM. Vamos a trabajar en el repositorio de LTI (sistema de seguimiento de talento).
>
> ## Contexto del proyecto
> Este es un proyecto con backend en Node.js + Express + TypeScript usando Prisma como ORM y PostgreSQL como base de datos. El backend está en la carpeta `backend/`.
>
> ## Tu misión
> Necesito que hagas lo siguiente en orden:
>
> ### PASO 1 — Analiza el proyecto actual
> - Lee el archivo `backend/prisma/schema.prisma` existente
> - Identifica qué entidades ya existen y cómo están definidas
> - Lee el `backend/package.json` para confirmar versiones de Prisma
>
> ### PASO 2 — Convierte este ERD a SQL
> Convierte el siguiente ERD Mermaid a SQL estándar PostgreSQL, aplicando buenas prácticas (tipos correctos, constraints, NOT NULL donde aplique):
>
> erDiagram
>      COMPANY { int id PK, string name }
>      EMPLOYEE { int id PK, int company_id FK, string name, string email, string role, boolean is_active }
>      POSITION { int id PK, int company_id FK, int interview_flow_id FK, string title, text description, string status, boolean is_visible, string location, text job_description, text requirements, text responsibilities, numeric salary_min, numeric salary_max, string employment_type, text benefits, text company_description, date application_deadline, string contact_info }
>      INTERVIEW_FLOW { int id PK, string description }
>      INTERVIEW_STEP { int id PK, int interview_flow_id FK, int interview_type_id FK, string name, int order_index }
>      INTERVIEW_TYPE { int id PK, string name, text description }
>      CANDIDATE { int id PK, string firstName, string lastName, string email, string phone, string address }
>      APPLICATION { int id PK, int position_id FK, int candidate_id FK, date application_date, string status, text notes }
>      INTERVIEW { int id PK, int application_id FK, int interview_step_id FK, int employee_id FK, date interview_date, string result, int score, text notes }
>
> ### PASO 3 — Expande el schema.prisma
> Actualiza `backend/prisma/schema.prisma` añadiendo TODAS las entidades del ERD que no existan aún. Aplica estas buenas prácticas:
> - Usa `@id @default(autoincrement())` para PKs
> - Usa `@unique` en emails
> - Define todas las relaciones con `@relation`
> - Añade `createdAt DateTime @default(now())` y `updatedAt DateTime @updatedAt` a todas las entidades nuevas
> - Normaliza: si ves datos que podrían separarse en tabla propia, hazlo
> - NO elimines ni modifiques las entidades que ya existían
>
> ### PASO 4 — Crea los índices
> Añade índices (`@@index`) para:
> - Todas las foreign keys
> - Columnas frecuentes en WHERE: `status`, `email`, `application_date`, `interview_date`
> - Añade un comentario breve justificando cada índice
>
> ### PASO 5 — Genera la migración
> Ejecuta desde la carpeta `backend/`:
> `npx prisma migrate dev --name add-recruitment-entities --create-only`
>
> ### PASO 6 — Revisa la migración generada
> Lee el archivo .sql generado en `backend/prisma/migrations/` y dime:
> - ¿Hay algún DROP TABLE o DROP COLUMN?
> - ¿Los tipos de datos son correctos para PostgreSQL?
> - ¿Los índices quedaron incluidos?
>
> ### PASO 7 — Aplica la migración
> Si la revisión está limpia, aplica:
> `npx prisma migrate dev --name add-recruitment-entities`
>
> ### PASO 8 — Crea el archivo de prompts
> Crea el archivo `prompts/prompts-iniciales.md` con el siguiente contenido:
> - El prompt que usamos para generar el schema
> - El prompt para los índices
> - El prompt para la migración
>
> ## Restricciones importantes
> - Trabaja siempre dentro de la carpeta `backend/` para comandos de Prisma
> - NO modifiques archivos fuera de `backend/prisma/` y `prompts/`
> - Si algo falla, muéstrame el error completo antes de intentar corregirlo
> - Al final dime exactamente qué archivos modificaste o creaste
> - Para cada decisión validala antes conmigo, no apliques nada aunque el prompt lo diga, siempre valida conmigo cualquier decision.

---

## 2. Prompt — Schema

> Expande `backend/prisma/schema.prisma` añadiendo todas las entidades del ERD que no existan aún, sin eliminar ni modificar las que ya existían (Candidate, Education, WorkExperience, Resume). Aplica estas reglas:
>
> - `@id @default(autoincrement())` para todas las PKs.
> - `@unique` en columnas email.
> - Relaciones explícitas con `@relation`, incluyendo `onDelete` por relación:
>   - **CASCADE** para hijas de Position (Requirement, Responsibility, Benefit), InterviewFlow → InterviewStep, y Application → Interview.
>   - **RESTRICT** en el resto (Company, Candidate, Employee, InterviewType).
> - `createdAt DateTime @default(now())` y `updatedAt DateTime @updatedAt` en TODAS las entidades nuevas y también en las 4 existentes (Candidate, Education, WorkExperience, Resume).
> - Tipos:
>   - String → `@db.VarChar(N)` con longitudes específicas según el campo; `@db.Text` para descripciones largas.
>   - Fechas del ERD (`date`) → `DateTime @db.Date`.
>   - `salary_min` / `salary_max` → `Decimal @db.Decimal(12,2)`.
>   - `status` y `result` → enums Prisma:
>     - `PositionStatus { OPEN, ON_HOLD, CLOSED }`
>     - `ApplicationStatus { APPLIED, IN_PROGRESS, ACCEPTED, REJECTED }`
>     - `InterviewResult { PASSED, FAILED, PENDING }`
> - Normalización: separa `requirements`, `responsibilities` y `benefits` de Position en tablas hijas (`PositionRequirement`, `PositionResponsibility`, `PositionBenefit`) con columnas `text TEXT` y `orderIndex INT`. Mantén `job_description` y `company_description` como TEXT dentro de Position.
> - Añade la back-relation `applications Application[]` a `Candidate`.

---

## 3. Prompt — Índices

> Añade `@@index` en `backend/prisma/schema.prisma` y deja un comentario inline corto justificando cada uno. Cobertura mínima:
>
> - **Todas las foreign keys** de los modelos nuevos y de los existentes con FK (Education, WorkExperience, Resume sobre `candidateId`).
> - **Columnas calientes en WHERE / ORDER BY**:
>   - `Position.status`, `Position.isVisible`
>   - `Application.status`, `Application.applicationDate`
>   - `Interview.interviewDate`, `Interview.result`
>   - `Employee.isActive`
> - **No dupliques índices implícitos**: las columnas marcadas `@unique` (ej. `email`) ya están indexadas por Prisma; no añadas `@@index` redundante sobre ellas.
> - **Formato del comentario**: una línea en español, breve, explicando el caso de uso (ej. `// FK lookups by candidate`, `// filter by pipeline stage`).

---

## 4. Prompt — Migración

> Ejecuta desde `backend/` la generación de migración sin aplicarla:
>
> ```bash
> npx prisma migrate dev --name add-recruitment-entities --create-only
> ```
>
> Luego revisa el archivo `.sql` generado en `backend/prisma/migrations/<timestamp>_add_recruitment_entities/migration.sql` y reporta:
>
> 1. ¿Hay alguna sentencia destructiva (`DROP TABLE`, `DROP COLUMN`, `DROP INDEX`)?
> 2. ¿Los tipos PostgreSQL son correctos? Verifica el mapping:
>    - `SERIAL` para PKs autoincrement
>    - `VARCHAR(N)` para strings con longitud
>    - `TEXT` para descripciones largas
>    - `DATE` para fechas puras
>    - `TIMESTAMP(3)` para `createdAt` / `updatedAt`
>    - `DECIMAL(12,2)` para salarios
>    - `CREATE TYPE … AS ENUM (…)` para los enums Prisma
> 3. ¿Todos los `@@index` y los UNIQUE implícitos aparecen como `CREATE INDEX` / `CREATE UNIQUE INDEX`?
> 4. ¿Las FKs llevan los `ON DELETE` correctos (CASCADE / RESTRICT) según lo definido en `@relation`?
>
> Si la revisión está limpia, aplica la migración:
>
> ```bash
> npx prisma migrate dev
> ```
>
> Tras aplicar, valida en la BD que existen las 15 tablas esperadas:
>
> ```bash
> docker exec lti-postgres psql -U LTIdbUser -d LTIdb -c "\dt"
> ```

---

## 5. Prompt — Unicidad de aplicaciones (feedback de Rabbit)

> Rabit me puso esto : Without a @@unique([positionId, candidateId]) (or a partial unique excluding withdrawn applications), the same candidate can be inserted N times against the same position, producing duplicate pipelines and skewing metrics. Add a unique constraint to enforce one application per candidate per position at the DB layer.
