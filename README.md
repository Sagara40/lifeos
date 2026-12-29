# LifeOS

> **Your entire life. One intelligent space.**

LifeOS is a full-stack, AI-powered personal life management ecosystem built with **Flutter + Dart**, **Java 21 + Spring Boot 3.4**, and **PostgreSQL 16**.

## Features

- **Personal Dashboard**: Daily momentum, interactive category progress charts (`fl_chart`), daily streaks, XP, achievements, and AI suggestions.
- **Life-Event Management**: Career, Finance, Education, Travel, Vehicle, Home, Personal, and Health milestones with nested checklists and automatic progress calculation.
- **Secure Document Vault**: Multipart upload to local or S3-compatible object storage, expiry tracking with automatic reminders, and AI document summarization.
- **Smart Reminders**: Recurring (`DAILY`, `WEEKLY`, `MONTHLY`, `YEARLY`) reminders with snooze and Firebase Cloud Messaging (FCM) push dispatch.
- **AI Personal Assistant**: Configurable LLM API (OpenAI-compatible / Gemini + offline fallback) for natural language commands and tailored checklists, with **mandatory human confirmation** before executing mutations.
- **Family Sharing**: Household groups, email invitations, and granular permissions (`canViewDocuments`, `canEditTasks`, `OWNER`/`ADMIN`/`EDITOR`/`VIEWER`).

## Local Development

```bash
# 1. Start PostgreSQL 16
docker compose -f infra/docker-compose.yml up -d

# 2. Run Spring Boot backend
cd backend && mvn spring-boot:run

# 3. Run Flutter app
cd mobile && flutter pub get && flutter run
```
