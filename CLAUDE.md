# KGV Oedenberger

## Branches und Deployment

- **`main-legacy`** gehört zur Legacy-Infrastruktur (klassisches Webhosting). Jeder Push löst den GitHub-Workflow `.github/workflows/deploy.yml` aus und deployt per `rsync --delete` **direkt auf Produktion**.
- **`main`** wird umgebaut und künftig in die neue Infrastruktur deployt: **Coolify**, ausgeliefert als **Docker-Image**. Der Legacy-Workflow lauscht bewusst nicht auf `main`. Achtung: Jeder Push auf `main` startet per Webhook ein Deployment in Coolify (Projekt „KGV Development“).

Beim Mergen von `main` nach `main-legacy` beachten: Umbauten für Coolify/Docker gehören nicht auf die Legacy-Infrastruktur.

## Arbeitsweise

- Neue Aufgaben zuerst mit den Superpowers-Skills planen, bevor Code geändert wird: `superpowers:brainstorming` für Anforderungen und Design, danach `superpowers:writing-plans` für den Umsetzungsplan. Das Plugin ist in diesem Repo über `.claude/settings.json` aktiviert.
