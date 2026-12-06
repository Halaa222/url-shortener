# Protokoll: URL-Shortener mit Docker

## Dateien

| Aufgabe | Datei |
|---|---|
| Ineffizientes Dockerfile | `Dockerfile.inefficient` |
| Optimiertes Dockerfile | `Dockerfile` |
| Docker Compose (URL-Shortener + Postgres) | `docker-compose.yml` |
| GitHub Action (Image bauen + auf GitHub veröffentlichen) | `.github/workflows/docker-publish.yml` |

## 1. Ineffizientes Dockerfile

Das Image enthält das komplette .NET SDK und unnötige Tools. Der ganze Code wird auf einmal kopiert, deshalb wird bei jeder Änderung alles neu gebaut. Die App läuft als root und wird erst beim Start kompiliert.

## 2. Optimiertes Dockerfile

- **Multi-Stage:** Gebaut wird mit dem SDK, ins fertige Image kommt nur die kleine ASP.NET-Runtime (Alpine).
- **Layer-Caching:** Zuerst wird nur die `.csproj` kopiert und `restore` ausgeführt. Ändert sich nur der Code, kommt dieser Schritt aus dem Cache.
- **Sicherheit:** Die App läuft nicht als root.
- **Healthcheck:** prüft `/healthz`.
- **.dockerignore:** `bin/`, `obj/`, `.git` und `.env` kommen nicht ins Image.

## 3. Docker Compose

Startet zwei Container: `app` (URL-Shortener, Port 8080) und `db` (PostgreSQL 17). Die App startet erst, wenn die Datenbank bereit ist. Die Daten liegen in einem Volume und bleiben erhalten.

Start: `docker compose up -d --build`, danach ist die App unter http://localhost:8080 erreichbar.

## 4. GitHub Action

Bei jedem Push auf `main` wird das Image gebaut, kurz mit Postgres getestet und dann in die GitHub Container Registry (`ghcr.io`) hochgeladen. Dafür reicht der automatische `GITHUB_TOKEN`.

## Ergebnis (Größenvergleich)

| | ineffizient | optimiert |
|---|---|---|
| Image-Größe | ca. 2 GB | ca. 190 MB |
| Benutzer | root | app (kein root) |
