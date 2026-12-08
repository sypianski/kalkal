---
id: TASK-21
title: Wybór i kolejność kalendarzy w „Inne współczesne kalendarze”
status: Done
assignee: []
created_date: '2026-12-08 16:37'
updated_date: '2026-12-08 16:44'
labels: []
dependencies: []
ordinal: 21000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Ustawienie: które kalendarze pokazywać pod wynikiem i w jakiej kolejności (web: CONTEXTUAL_PRIORITY w js/app.js; Flutter: odpowiednik). Gotowe, gdy wybór jest zapamiętany lokalnie i da się wrócić do domyślnego. Wybrane przez usera przy TASK-20.
<!-- SECTION:DESCRIPTION:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Ustawienia > Inne współczesne kalendarze: pola wyboru + strzałki kolejności, „Przywróć domyślną listę”. Klucz kalkal-context-cals. Filtr „w użyciu w danym czasie” bez zmian. Commit 4abd814 (niewypchnięty). Sprawdzone: web headless (desktop, telefon, e-ink); Flutter na MacBooku 44/44, bez oględzin na urządzeniu.
<!-- SECTION:NOTES:END -->
